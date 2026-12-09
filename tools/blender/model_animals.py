# model_animals.py : KIT DES ANIMAUX DE DECOR (planche 163 ; DEC-097 point 9, accord du createur du 2026-12-09)
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main, rien telecharge, rien d'importe.
# Usage : blender --background --factory-startup --python tools/blender/model_animals.py -- <racine> [--no-render] [--only chamois,fox]
#
# 6 animaux, reellement a l'echelle (1 stud = 0,28 m ; avatar de 5 studs = 1,40 m) et proportions vraies (planche 163 =
# style seulement : pas de gros yeux de dessin anime) : chamois, bouquetin, renard, marmotte, oiseaux sur une branche
# (2 mesanges charbonnieres et 1 rouge-gorge), chouette (type harfang : blanche mouchetee, yeux jaunes).
# Par animal : UN maillage skinne (une MeshPart, une image de couleur 512 x 512 peinte par le script) + un socle fixe
# facultatif (roche, souche, branche : cles de la palette met_kit), un squelette simple (7 a 17 os) et 3 animations
# courtes en boucle (MET_Anim_<Animal>_<Action>), faites ici par images cles.
# Construction : chaque piece (tronc, cou, tete, pattes, oreilles, cornes, queue, yeux...) est un « loft » d'anneaux
# elliptiques le long d'une ligne ; ses UV sont un rectangle de l'atlas, et la couleur de chaque texel est calculee sur le
# point 3D correspondant (motifs du pelage, bruit de poil) : aucune ressource exterieure.
# Sorties : assets/blender/animals/animals.blend ; assets/models/animals/<animal>.fbx (maillage + squelette, pose de repos)
#   et anim_<animal>_<action>.fbx (une animation par fichier) ; assets/textures/animals/MET_Animal_<Nom>_Color.png ;
#   planches animals_sheet.png et animals_poses.png ; tools/blender/finish_animals_studio.luau ;
#   docs/reports/import-animaux-<date>.md
import bpy, bmesh, sys, os, math, json, datetime
import numpy as np
from mathutils import Vector, Matrix, Quaternion

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
import village_kit as V
import kit_sheet as S
import tex_tools as T
import chalet_kit as C

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
ONLY = None
if "--only" in argv:
    ONLY = set(argv[argv.index("--only") + 1].split(","))
U = V.U                      # 0,28 m par stud
TEX = 512
FPS = 30
TODAY = datetime.date.today().isoformat()
MDIR = os.path.join(root, "assets", "models", "animals")
TDIR = os.path.join(root, "assets", "textures", "animals")
BDIR = os.path.join(root, "assets", "blender", "animals")
for d in (MDIR, TDIR, BDIR):
    os.makedirs(d, exist_ok=True)
R = math.radians


def hexf(h):
    return T.hexf(h)


# =========================================================================================================
# Lofts
class Part:
    """rings : [(centre, ra, rb_haut, rb_bas)] ; ra le long de L' (lateral), rb le long de U (« haut » de la piece).
    a = -90 deg (s = 0) en bas, a = 0 (s = 0,25) a droite (+L'), a = 90 deg (s = 0,5) en haut."""

    def __init__(self, name, rings, n=10, ref=(1, 0, 0), cap0=True, cap1=True, bones=None, rigid=None, kind=None):
        self.name, self.n, self.ref, self.cap0, self.cap1 = name, n, Vector(ref), cap0, cap1
        self.rings = [(Vector(c), ra, rt, rbt) for c, ra, rt, rbt in rings]
        self.bones, self.rigid, self.kind = bones or [], rigid, kind or name
        self.frames()

    def frames(self):
        cs = [r[0] for r in self.rings]
        m = len(cs)
        self.F = []
        for i in range(m):
            t = (cs[min(i + 1, m - 1)] - cs[max(i - 1, 0)]).normalized()
            L = self.ref.copy()
            if abs(L.dot(t)) > 0.97:
                L = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((0, 1, 0))
            u = L.cross(t).normalized()
            lp = t.cross(u).normalized()
            self.F.append((t, lp, u))

    def point(self, i, a):
        c, ra, rt, rbt = self.rings[i]
        t, lp, u = self.F[i]
        rb = rt if math.sin(a) >= 0 else rbt
        return c + lp * (ra * math.cos(a)) + u * (rb * math.sin(a))

    def length(self):
        cs = [r[0] for r in self.rings]
        return sum((b - a).length for a, b in zip(cs, cs[1:])) + 1e-4

    def circ(self):
        return max(2 * math.pi * max(r[1], (r[2] + r[3]) / 2) for r in self.rings) * 0.75 + 1e-3

    def sample(self, s, t):
        """Points et normales pour des tableaux s (autour, periodique) et t (le long, 0..1) : peinture de l'atlas."""
        m = len(self.rings)
        fi = np.clip(t, 0, 1) * (m - 1)
        i0 = np.clip(np.floor(fi).astype(int), 0, m - 2)
        w = (fi - i0)[..., None]
        arr = lambda k: np.array([[*r[0]] if k == 0 else [r[k]] * 3 for r in self.rings], np.float32)
        Cc, RA, RT, RB = arr(0), arr(1)[:, 0], arr(2)[:, 0], arr(3)[:, 0]
        Lp = np.array([[*f[1]] for f in self.F], np.float32)
        Uu = np.array([[*f[2]] for f in self.F], np.float32)
        lerp = lambda A: A[i0] * (1 - w) + A[i0 + 1] * w if A.ndim == 2 else A[i0] * (1 - w[..., 0]) + A[i0 + 1] * w[..., 0]
        c, ra, rt, rbt, lp, u = lerp(Cc), lerp(RA), lerp(RT), lerp(RB), lerp(Lp), lerp(Uu)
        a = -math.pi / 2 + 2 * math.pi * s
        ca, sa = np.cos(a), np.sin(a)
        rb = np.where(sa >= 0, rt, rbt)
        P = c + lp * (ra * ca)[..., None] + u * (rb * sa)[..., None]
        Nn = lp * (ca / np.maximum(ra, 1e-4))[..., None] + u * (sa / np.maximum(rb, 1e-4))[..., None]
        Nn /= np.linalg.norm(Nn, axis=-1, keepdims=True) + 1e-9
        return P, Nn


def loft_rings(pts, radii, ra=None, rt=None, rb=None):
    """Raccourci : anneaux circulaires (ou elliptiques) sur une polyligne."""
    out = []
    for k, (p, r) in enumerate(zip(pts, radii)):
        out.append((p, ra[k] if ra else r, rt[k] if rt else r, rb[k] if rb else r))
    return out


def bezier_pts(ctrl, n):
    """Courbe de Catmull-Rom passant par les points de controle, n points."""
    P = [Vector(p) for p in ctrl]
    P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    out = []
    segs = len(P) - 3
    for k in range(n):
        u = k / (n - 1) * segs
        i = min(int(u), segs - 1)
        t = u - i
        p0, p1, p2, p3 = P[i:i + 4]
        out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    return out


def interp(vals, n):
    xs = np.linspace(0, 1, len(vals))
    return list(np.interp(np.linspace(0, 1, n), xs, vals))


def tube(name, ctrl, radii, n=8, count=None, **kw):
    pts = bezier_pts(ctrl, count or max(len(ctrl), 4))
    rr = interp(radii, len(pts))
    return Part(name, loft_rings(pts, rr), n=n, **kw)


def eye_part(name, c, axis, r, bone, kind="eye", n=8):
    ax = Vector(axis).normalized()
    c = Vector(c)
    pts = [c - ax * r * 0.9, c - ax * r * 0.4, c + ax * r * 0.25, c + ax * r * 0.7, c + ax * r * 0.95]
    rr = [r * 0.3, r * 0.92, r * 0.97, r * 0.7, r * 0.25]
    ref = (0, 0, 1) if abs(ax.z) < 0.8 else (1, 0, 0)
    return Part(name, loft_rings(pts, rr), n=n, ref=ref, rigid=bone, kind=kind)


# =========================================================================================================
# Atlas, peinture, maillage
def pack(parts, size=TEX, pad=3):
    area = sum(p.circ() * p.length() for p in parts)
    dens = math.sqrt(0.62 * size * size / area)
    for _ in range(40):
        rects, x, y, rowh, ok = {}, pad, pad, 0, True
        for p in sorted(parts, key=lambda q: -q.length()):
            w = max(6, int(p.circ() * dens * p.wmul if hasattr(p, "wmul") else p.circ() * dens))
            h = max(6, int(p.length() * dens))
            if x + w + pad > size:
                x, y, rowh = pad, y + rowh + 2 * pad, 0
            if y + h + pad > size or w + 2 * pad > size:
                ok = False
                break
            rects[p.name] = (x, y, w, h)
            x += w + 2 * pad
            rowh = max(rowh, h)
        if ok:
            return rects, dens
        dens *= 0.93
    raise RuntimeError("atlas trop petit")


def fbm3(P, scale, seed=0, octaves=3):
    """Bruit lisse 3D par sommes de sinus (pas de dependance) : -1..1 environ."""
    rng = np.random.default_rng(seed)
    out = np.zeros(P.shape[:-1], np.float32)
    amp, tot = 1.0, 0.0
    f = scale
    for _ in range(octaves):
        for _k in range(3):
            d = rng.normal(size=3)
            d /= np.linalg.norm(d)
            ph = rng.uniform(0, 2 * math.pi)
            out += amp * np.sin((P @ d) * f + ph)
            tot += amp
        amp *= 0.5
        f *= 2.1
    return out / tot * 1.6


def hash3(Pq, seed):
    v = np.sin(Pq[..., 0] * 127.1 + Pq[..., 1] * 311.7 + Pq[..., 2] * 74.7 + seed * 19.19) * 43758.5453
    return v - np.floor(v)


def spots(P, cell, dens, rad, seed):
    """Mouchetures : une tache au plus par cellule 3D."""
    q = np.floor(P / cell)
    h0, h1, h2, h3 = (hash3(q, seed + k) for k in range(4))
    cen = (q + 0.25 + 0.5 * np.stack([h1, h2, h3], -1)) * cell
    d = np.linalg.norm(P - cen, axis=-1)
    return ((h0 < dens) & (d < rad * cell)).astype(np.float32) * np.clip(1.4 - d / (rad * cell), 0, 1)


def mix(c, mask, hexc):
    m = np.clip(mask, 0, 1)[..., None]
    return c * (1 - m) + hexf(hexc) * m


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0 + 1e-9), 0, 1)
    return t * t * (3 - 2 * t)


def paint(parts, rects, painter, path):
    img = np.zeros((TEX, TEX, 3), np.float32)
    img[:] = hexf("808080")
    for p in parts:
        x0, y0, w, h = rects[p.name]
        m = 3
        xs = np.arange(x0 - m, x0 + w + m) + 0.5
        ys = np.arange(y0 - m, y0 + h + m) + 0.5
        X, Y = np.meshgrid(xs, ys)
        s = (X - x0) / w
        t = np.clip((Y - y0) / h, 0, 1)
        P, Nn = p.sample(s, t)
        col = painter(p, P, Nn, s % 1.0, t)
        img[y0 - m:y0 + h + m, x0 - m:x0 + w + m] = np.clip(col, 0, 1)
    T.save_png(img, path)
    print(f"TEX {os.path.relpath(path, root)} {TEX}x{TEX}", flush=True)
    return path


def build_mesh(name, parts, rects, shift):
    verts, faces, uvs, owner = [], [], [], []
    for pi, p in enumerate(parts):
        x0, y0, w, h = rects[p.name]
        m, n = len(p.rings), p.n
        base = len(verts)
        for i in range(m):
            for j in range(n):
                verts.append(p.point(i, -math.pi / 2 + 2 * math.pi * j / n) + shift)
                owner.append(pi)
        uv = lambda i, j: ((x0 + w * j / n) / TEX, (y0 + h * i / (m - 1)) / TEX)
        # sens des faces : normale vers l'exterieur (test sur une face du milieu)
        i_t, j_t = m // 2 - (1 if m > 2 else 0), 0
        a, b = verts[base + i_t * n + j_t], verts[base + i_t * n + 1]
        c = verts[base + (i_t + 1) * n + 1]
        nrm = (b - a).cross(c - a)
        cen = p.rings[i_t][0] + shift
        flip = nrm.dot((a + b + c) / 3 - cen) < 0
        for i in range(m - 1):
            for j in range(n):
                q = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
                if flip:
                    q = q[::-1]
                faces.append([base + ii * n + (jj % n) for ii, jj in q])
                uvs.append([uv(ii, jj) for ii, jj in q])
        for capi, on in ((0, p.cap0), (m - 1, p.cap1)):
            if not on:
                continue
            ci = len(verts)
            verts.append(p.rings[capi][0] + shift)
            owner.append(pi)
            for j in range(n):
                tri = [(capi, j), (capi, j + 1), None]
                vv = [base + capi * n + j, base + capi * n + (j + 1) % n, ci]
                uu = [uv(capi, j), uv(capi, j + 1), ((x0 + w * (j + 0.5) / n) / TEX, (y0 + h * capi / (m - 1)) / TEX)]
                a, b, c = (verts[k] for k in vv)
                inward = (b - a).cross(c - a).dot(p.rings[capi][0] - (p.rings[1 if capi == 0 else m - 2][0])) < 0
                if inward:
                    vv, uu = vv[::-1], uu[::-1]
                faces.append(vv)
                uvs.append(uu)
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    uvl = me.uv_layers.new(name="UVMap")
    for poly, fu in zip(me.polygons, uvs):
        for li, u in zip(poly.loop_indices, fu):
            uvl.data[li].uv = u
    for poly in me.polygons:
        poly.use_smooth = True
    me.validate()
    me.update()
    return me, owner


def seg_dist(P, a, b):
    ab = b - a
    t = np.clip(((P - a) @ ab) / max(ab @ ab, 1e-9), 0, 1)
    return np.linalg.norm(P - (a + t[:, None] * ab), axis=1)


def skin(ob, parts, owner, bones, shift):
    """Poids : piece rigide -> 1 os ; sinon os candidats ponderes par 1/d^4 (3 influences au plus)."""
    P = np.array([v.co[:] for v in ob.data.vertices], np.float32)
    owner = np.array(owner)
    bd = {b[0]: (np.array(b[1], np.float32) + np.array(shift), np.array(b[2], np.float32) + np.array(shift)) for b in bones}
    groups = {b[0]: ob.vertex_groups.new(name=b[0]) for b in bones}
    for pi, p in enumerate(parts):
        idx = np.nonzero(owner == pi)[0]
        if p.rigid:
            groups[p.rigid].add([int(i) for i in idx], 1.0, "REPLACE")
            continue
        cand = p.bones
        D = np.stack([seg_dist(P[idx], *bd[b]) for b in cand], 1)
        W = 1.0 / (D + 0.012) ** 4
        order = np.argsort(-W, axis=1)[:, :3]
        for row, vi in enumerate(idx):
            ws = W[row, order[row]]
            ws = ws / ws.sum()
            for k, wv in zip(order[row], ws):
                if wv > 0.04:
                    groups[cand[k]].add([int(vi)], float(wv), "REPLACE")
    # normalisation finale (somme = 1)
    for v in ob.data.vertices:
        tot = sum(g.weight for g in v.groups)
        for g in v.groups:
            g.weight /= tot


def make_armature(name, bones, shift, coll):
    arm = bpy.data.armatures.new(name + "_Rig")
    ao = bpy.data.objects.new(name + "_Rig", arm)
    coll.objects.link(ao)
    bpy.context.view_layer.objects.active = ao
    bpy.ops.object.mode_set(mode="EDIT")
    for nm, h, t, par in bones:
        eb = arm.edit_bones.new(nm)
        eb.head, eb.tail = Vector(h) + shift, Vector(t) + shift
        eb.use_deform = True
    for nm, h, t, par in bones:
        if par:
            arm.edit_bones[nm].parent = arm.edit_bones[par]
            arm.edit_bones[nm].use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in ao.pose.bones:
        pb.rotation_mode = "QUATERNION"
    return ao


# =========================================================================================================
# Animations : rotations donnees dans le repere de l'armature (axe 'X' lateral, 'Y' avant, 'Z' haut), converties en
# rotations locales des os ; translations en metres dans le repere de l'armature.
def make_action(ao, name, length, tracks):
    """tracks : {os: [(image, (axe, degres) ou [(axe, deg), ...], decalage (x, y, z) ou None), ...]}"""
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    ao.animation_data_create()
    ao.animation_data.action = act
    for pb in ao.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    for bname, keys in tracks.items():
        pb = ao.pose.bones[bname]
        Mr = pb.bone.matrix_local.to_3x3()
        Mi = Mr.inverted()
        for f, rots, off in keys:
            Ra = Matrix.Identity(3)
            if rots:
                for ax, deg in ([rots] if isinstance(rots[0], str) else rots):
                    Ra = Matrix.Rotation(R(deg), 3, ax) @ Ra
            pb.rotation_quaternion = (Mi @ Ra @ Mr).to_quaternion()
            pb.keyframe_insert("rotation_quaternion", frame=f)
            if off is not None:
                pb.location = Mi @ Vector(off)
                pb.keyframe_insert("location", frame=f)
    for pb in ao.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    act["met_length"] = length
    return act


def wave(n_keys, length, amp, phase=0.0, axis="X", cycles=1):
    """Oscillation douce en boucle : liste de cles (image, (axe, deg), None)."""
    out = []
    for k in range(n_keys + 1):
        f = 1 + length * k / n_keys
        out.append((round(f), (axis, amp * math.sin(2 * math.pi * cycles * k / n_keys + phase)), None))
    return out


def seq(keys):
    """keys : [(image, rot, off)] deja ecrits."""
    return keys


# =========================================================================================================
# Socles (MeshParts fixes, cles de la palette)
def bm_obj(name, bm, coll):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(K.material(name.rsplit("_", 1)[-1]))
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    return ob


def rock_socle(model, coll, sx, sy, h, seed, snow=True):
    rng = np.random.default_rng(seed)
    pts = []
    for k in range(26):
        a = 2 * math.pi * k / 26 + rng.uniform(-0.1, 0.1)
        rr = 1 + rng.uniform(-0.12, 0.1)
        pts.append((sx * rr * math.cos(a), sy * rr * math.sin(a), 0.0))
        pts.append((sx * 0.85 * rr * math.cos(a), sy * 0.85 * rr * math.sin(a), h * rng.uniform(0.55, 0.85)))
    for k in range(10):
        a = rng.uniform(0, 2 * math.pi)
        pts.append((sx * 0.55 * math.cos(a), sy * 0.55 * math.sin(a), h * rng.uniform(0.95, 1.0)))
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in pts]
    bmesh.ops.convex_hull(bm, input=vs)
    for v in bm.verts:
        v.co.z = max(0.0, v.co.z)
    rock = bm_obj(f"{model}_Socle_Rock", bm, coll)
    out = [rock]
    if snow:
        top = [Vector(p) * 0.92 for p in pts if p[2] > h * 0.9]
        bm = bmesh.new()
        sv = []
        for p in top:
            q = Vector((p.x * 1.04, p.y * 1.04, h * 0.92 + (p.z - h * 0.92) + 0.03))
            sv.append(bm.verts.new(q))
            sv.append(bm.verts.new((p.x * 0.98, p.y * 0.98, p.z - 0.03)))
        bmesh.ops.convex_hull(bm, input=sv)
        out.append(bm_obj(f"{model}_Socle_Snow", bm, coll))
    for o in out:
        for poly in o.data.polygons:
            poly.use_smooth = False
    return out


def stump_socle(model, coll, r, h):
    bm = bmesh.new()
    n = 12
    rng = np.random.default_rng(7)
    rings = []
    for z, rr in ((0.0, r * 1.35), (0.06, r * 1.12), (0.2, r * 1.0), (h - 0.02, r * 0.97)):
        rings.append([bm.verts.new((rr * (1 + rng.uniform(-0.05, 0.05)) * math.cos(2 * math.pi * k / n),
                                    rr * (1 + rng.uniform(-0.05, 0.05)) * math.sin(2 * math.pi * k / n), z)) for k in range(n)])
    for A, B in zip(rings, rings[1:]):
        for k in range(n):
            bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
    bark = bm_obj(f"{model}_Socle_Bark", bm, coll)
    bm = bmesh.new()
    top = [bm.verts.new((0.95 * r * math.cos(2 * math.pi * k / n), 0.95 * r * math.sin(2 * math.pi * k / n), h - 0.015))
           for k in range(n)]
    bm.faces.new(top)
    cut = bm_obj(f"{model}_Socle_WoodLight", bm, coll)
    bm = bmesh.new()
    sv = []
    for k in range(n):
        a = 2 * math.pi * k / n
        rr = r * (0.75 + 0.3 * (k % 3 == 0))
        sv.append(bm.verts.new((rr * math.cos(a), rr * math.sin(a), h + 0.035)))
        sv.append(bm.verts.new((rr * 1.02 * math.cos(a), rr * 1.02 * math.sin(a), h - 0.03)))
    bmesh.ops.convex_hull(bm, input=sv)
    snow = bm_obj(f"{model}_Socle_Snow", bm, coll)
    # neige au pied
    bm = bmesh.new()
    sv = []
    for k in range(14):
        a = 2 * math.pi * k / 14
        sv.append(bm.verts.new((r * 1.9 * math.cos(a), r * 1.6 * math.sin(a), 0.0)))
        sv.append(bm.verts.new((r * 1.3 * math.cos(a), r * 1.15 * math.sin(a), 0.06 + 0.03 * (k % 2))))
    bmesh.ops.convex_hull(bm, input=sv)
    foot = bm_obj(f"{model}_Socle_SnowShade", bm, coll)
    return [bark, cut, snow, foot]


def branch_socle(model, coll):
    """Branche coupee (bout de bois a gauche), rameau, 2 touffes d'aiguilles, neige sur le dessus."""
    parts = [tube("main", [(-0.48, 0, 0.03), (-0.2, 0.0, 0.07), (0.1, 0.01, 0.12), (0.42, 0.02, 0.19)], [0.045, 0.038, 0.03, 0.016],
                  n=8, count=7),
             tube("twig", [(0.05, 0.0, 0.11), (0.2, -0.08, 0.2), (0.3, -0.13, 0.27)], [0.014, 0.011, 0.006], n=6, count=4)]
    bm = bmesh.new()
    for p in parts:
        m, n = len(p.rings), p.n
        rv = [[bm.verts.new(p.point(i, 2 * math.pi * j / n)) for j in range(n)] for i in range(m)]
        for i in range(m - 1):
            for j in range(n):
                bm.faces.new((rv[i][j], rv[i][(j + 1) % n], rv[i + 1][(j + 1) % n], rv[i + 1][j]))
        bm.faces.new(rv[-1][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bark = bm_obj(f"{model}_Socle_Bark", bm, coll)
    bm = bmesh.new()
    c0 = parts[0].rings[0][0]
    bm.faces.new([bm.verts.new(parts[0].point(0, 2 * math.pi * j / 8) + Vector((-0.002, 0, 0))) for j in range(8)][::-1])
    cut = bm_obj(f"{model}_Socle_WoodLight", bm, coll)
    # touffes d'aiguilles : eventails de lames fines (2 touffes, 10 lames)
    bm = bmesh.new()
    for cx, cy, cz, yaw in ((0.18, 0.05, 0.11, 30), (0.33, -0.12, 0.25, -40), (-0.1, 0.05, 0.06, 150)):
        for k in range(5):
            a = R(yaw - 50 + 25 * k)
            d = Vector((math.cos(a) * 0.16, math.sin(a) * 0.16, -0.06 - 0.02 * (k % 2)))
            b = Vector((cx, cy, cz))
            side = Vector((-math.sin(a), math.cos(a), 0)) * 0.022
            vs = [bm.verts.new(b + side * 0.3), bm.verts.new(b + d + side), bm.verts.new(b + d * 1.05),
                  bm.verts.new(b + d - side), bm.verts.new(b - side * 0.3)]
            bm.faces.new(vs)
    fir = bm_obj(f"{model}_Socle_Fir", bm, coll)
    # neige posee sur le dessus de la branche (bande aplatie)
    bm = bmesh.new()
    pts = bezier_pts([(-0.44, 0, 0.075), (-0.2, 0.0, 0.105), (0.05, 0.01, 0.15), (0.3, 0.015, 0.2)], 8)
    rows = []
    for k, p in enumerate(pts):
        wv = 0.035 * (1 - abs(k - 3.5) / 5)
        rows.append([bm.verts.new(p + Vector((0, -wv, -0.01))), bm.verts.new(p + Vector((0, 0, 0.018))),
                     bm.verts.new(p + Vector((0, wv, -0.01)))])
    for A, B in zip(rows, rows[1:]):
        bm.faces.new((A[0], B[0], B[1], A[1]))
        bm.faces.new((A[1], B[1], B[2], A[2]))
    snow = bm_obj(f"{model}_Socle_Snow", bm, coll)
    for o in (fir, snow, cut):
        for poly in o.data.polygons:
            poly.use_smooth = True
    return [bark, cut, fir, snow]


# =========================================================================================================
# Les animaux. Chaque fonction renvoie dict(parts, bones, painter, anims, socle, markers, real, note).
# Reperes : metres, avant = +Y (Roblox -Z), droite de l'animal = +X ; pattes au sol (z = 0) avant le decalage du socle.
def fur(P, base_hex, amt=0.07, seed=1, scale=60.0):
    """Couleur de base avec bruit de poil (meches allongees + grain fin)."""
    c = np.broadcast_to(hexf(base_hex), P.shape).astype(np.float32).copy()
    n1 = fbm3(P, scale, seed, 2)
    n2 = fbm3(P, scale * 6, seed + 5, 1)
    return c * (1 + amt * n1[..., None] + amt * 0.6 * n2[..., None])


def side_elev(s):
    a = -math.pi / 2 + 2 * math.pi * s
    return np.degrees(np.arctan2(np.sin(a), np.abs(np.cos(a)))), np.sin(a)


def quadruped(spec):
    """Chamois et bouquetin : meme gabarit, proportions et cornes propres."""
    q = spec
    sh = q["scale"]
    S_ = lambda p: (p[0] * sh, p[1] * sh, p[2] * sh)
    parts = []
    tor = [(S_((0, y, z)), ra * sh * q["girth"], rt * sh * q["girth"], rb * sh * q["girth"]) for (y, z, ra, rt, rb) in q["torso"]]
    parts.append(Part("torso", tor, n=14, bones=["Hips", "Spine", "Neck"]))
    parts.append(tube("neck", [S_(p) for p in q["neck"]], [r * sh * q["girth"] for r in q["neck_r"]], n=10, count=6,
                      cap0=False, bones=["Spine", "Neck", "Head"]))
    hd = [(S_(p), ra * sh, rt * sh, rb * sh) for p, ra, rt, rb in q["head"]]
    parts.append(Part("head", hd, n=12, cap0=True, rigid="Head"))
    for sx, side in ((-1, "L"), (1, "R")):
        e = q["ear"]
        parts.append(tube(f"ear{side}", [S_((sx * p[0], p[1], p[2])) for p in e], [r * sh for r in q["ear_w"]], n=6, count=5,
                          ref=(0, 1, 0), rigid=f"Ear.{side}", kind="ear"))
        parts[-1].rings = [(c, ra * q["ear_thin"], rt, rb) for c, ra, rt, rb in parts[-1].rings]
        parts[-1].frames()
        hp = q["horn"](sx)
        parts.append(tube(f"horn{side}", [S_(p) for p in hp["pts"]], [r * sh for r in hp["r"]], n=hp.get("n", 6),
                          count=hp["count"], cap0=False, rigid="Head", kind="horn"))
        if hp.get("ridges"):
            p = parts[-1]
            p.rings = [(c, ra * (1.0 + (0.14 if (k % 2 and 2 < k < len(p.rings) - 3) else 0)), rt * (1.0 + (0.14 if (k % 2 and 2 < k < len(p.rings) - 3) else 0)),
                        rb, ) for k, (c, ra, rt, rb) in enumerate(p.rings)]
        ec, ea = q["eye"]
        parts.append(eye_part(f"eye{side}", S_((sx * ec[0], ec[1], ec[2])), (sx * ea[0], ea[1], ea[2]), q["eye_r"] * sh, "Head"))
        for fb, legk in (("F", "legF"), ("B", "legB")):
            lp = q[legk]
            parts.append(tube(f"leg{fb}{side}", [S_((sx * p[0], p[1], p[2])) for p in lp["pts"]], [r * sh for r in lp["r"]],
                              n=8, count=lp["count"], cap0=False,
                              bones=(["Spine", f"Leg{fb}1.{side}", f"Leg{fb}2.{side}"] if fb == "F"
                                     else ["Hips", f"Leg{fb}1.{side}", f"Leg{fb}2.{side}"]), kind=f"leg{fb}"))
            parts[-1].rings[-1] = (Vector((parts[-1].rings[-1][0].x, parts[-1].rings[-1][0].y, 0.004)),) + parts[-1].rings[-1][1:]
            parts[-1].frames()
    parts.append(tube("tail", [S_(p) for p in q["tail"]], [r * sh for r in q["tail_r"]], n=6, count=4, cap0=False,
                      bones=["Hips", "Tail"]))
    if q.get("beard"):
        parts.append(tube("beard", [S_(p) for p in q["beard"]], [r * sh for r in q["beard_r"]], n=6, count=4, ref=(1, 0, 0),
                          rigid="Head", kind="beard"))
    B = q["bones"]
    bones = [(n, S_(h), S_(t), p) for n, h, t, p in B]
    return parts, bones


def legs(xf, yf, xb, yb, h_body, knee=0.24):
    F = dict(pts=[(xf, yf, h_body), (xf, yf - 0.01, h_body - 0.2), (xf, yf + 0.01, knee), (xf, yf + 0.02, 0.08),
                  (xf, yf + 0.035, 0.0)], r=[0.072, 0.058, 0.032, 0.024, 0.027], count=8)
    Bk = dict(pts=[(xb, yb, h_body + 0.02), (xb, yb + 0.07, h_body - 0.2), (xb, yb - 0.06, knee + 0.04),
                   (xb, yb - 0.02, 0.08), (xb, yb - 0.005, 0.0)], r=[0.1, 0.078, 0.034, 0.024, 0.027], count=9)
    return F, Bk


def quad_bones(yf, yb, xf, xb, hb, neck_top, head_tail, ear_base, ear_tip, tail):
    return [("Root", (0, 0, 0), (0, 0.1, 0), None),
            ("Hips", (0, yb - 0.02, hb + 0.02), (0, -0.05, hb + 0.02), "Root"),
            ("Spine", (0, -0.05, hb + 0.02), (0, yf + 0.03, hb + 0.06), "Hips"),
            ("Neck", (0, yf + 0.03, hb + 0.08), neck_top, "Spine"),
            ("Head", neck_top, head_tail, "Neck"),
            ("Ear.L", (-ear_base[0], ear_base[1], ear_base[2]), (-ear_tip[0], ear_tip[1], ear_tip[2]), "Head"),
            ("Ear.R", ear_base, ear_tip, "Head"),
            ("Tail", tail[0], tail[1], "Hips"),
            ("LegF1.L", (-xf, yf, hb - 0.02), (-xf, yf + 0.01, 0.26), "Spine"),
            ("LegF2.L", (-xf, yf + 0.01, 0.26), (-xf, yf + 0.03, 0.02), "LegF1.L"),
            ("LegF1.R", (xf, yf, hb - 0.02), (xf, yf + 0.01, 0.26), "Spine"),
            ("LegF2.R", (xf, yf + 0.01, 0.26), (xf, yf + 0.03, 0.02), "LegF1.R"),
            ("LegB1.L", (-xb, yb, hb), (-xb, yb - 0.06, 0.28), "Hips"),
            ("LegB2.L", (-xb, yb - 0.06, 0.28), (-xb, yb - 0.01, 0.02), "LegB1.L"),
            ("LegB1.R", (xb, yb, hb), (xb, yb - 0.06, 0.28), "Hips"),
            ("LegB2.R", (xb, yb - 0.06, 0.28), (xb, yb - 0.01, 0.02), "LegB1.R")]


def quad_anims(name, L1=120, L2=180, L3=60, earamp=28, look=35):
    idle = {"Spine": wave(8, L1, 1.2, 0, "X"), "Hips": wave(8, L1, -0.6, 0, "X"),
            "Neck": wave(8, L1, 2.0, 0.6, "X"), "Head": wave(8, L1, -1.5, 1.2, "X"),
            "Ear.L": wave(4, L1, 4, 0.3, "Y"), "Ear.R": wave(4, L1, -4, 1.0, "Y"), "Tail": wave(4, L1, 5, 0, "X")}
    k = lambda f, deg, ax="Z": (f, [(ax, deg)], None)
    lookk = {"Neck": [k(1, 0), k(30, look * 0.55), k(75, look * 0.55), k(100, 0), k(125, -look * 0.45), k(160, -look * 0.45),
                      k(181, 0)],
             "Head": [(1, [("Z", 0)], None), (30, [("Z", look * 0.45), ("X", -6)], None), (75, [("Z", look * 0.45), ("X", -4)], None),
                      (100, [("Z", 0)], None), (125, [("Z", -look * 0.55), ("X", 5)], None),
                      (160, [("Z", -look * 0.55), ("X", 3)], None), (181, [("Z", 0)], None)],
             "Ear.L": [k(1, 0, "Y"), k(40, 18, "Y"), k(130, -10, "Y"), k(181, 0, "Y")],
             "Ear.R": [k(1, 0, "Y"), k(40, 10, "Y"), k(130, -18, "Y"), k(181, 0, "Y")]}
    ears = {"Ear.L": [k(1, 0, "Y"), k(6, -earamp, "Y"), k(11, 4, "Y"), k(16, 0, "Y"), k(36, 0, "Y"), k(41, -earamp * 0.8, "Y"),
                      k(46, 0, "Y"), k(L3 + 1, 0, "Y")],
            "Ear.R": [k(1, 0, "Y"), k(20, 0, "Y"), k(25, earamp, "Y"), k(30, -4, "Y"), k(35, 0, "Y"), k(L3 + 1, 0, "Y")],
            "Tail": [k(1, 0, "X"), k(8, 22, "X"), k(14, -6, "X"), k(20, 18, "X"), k(27, 0, "X"), k(L3 + 1, 0, "X")],
            "Head": [k(1, 0, "Y"), k(10, 3, "Y"), k(30, -3, "Y"), k(L3 + 1, 0, "Y")]}
    return [(f"MET_Anim_{name}_Idle", L1, idle), (f"MET_Anim_{name}_Look", L2, lookk), (f"MET_Anim_{name}_Ears", L3, ears)]


# ---- Chamois ---------------------------------------------------------------------------------------------
def chamois():
    hb = 0.62
    torso = [(-0.47, 0.645, 0.05, 0.05, 0.05), (-0.43, 0.65, 0.11, 0.10, 0.11), (-0.33, 0.65, 0.145, 0.125, 0.155),
             (-0.17, 0.64, 0.155, 0.13, 0.185), (0.0, 0.64, 0.16, 0.135, 0.195), (0.15, 0.655, 0.155, 0.145, 0.195),
             (0.27, 0.675, 0.13, 0.14, 0.17), (0.35, 0.71, 0.09, 0.10, 0.12)]
    F, Bk = legs(0.075, 0.21, 0.085, -0.32, hb)

    def horn(sx):
        return dict(pts=[(sx * 0.032, 0.405, 1.07), (sx * 0.036, 0.405, 1.16), (sx * 0.04, 0.39, 1.235), (sx * 0.044, 0.35, 1.27),
                         (sx * 0.046, 0.31, 1.255), (sx * 0.047, 0.29, 1.215)], r=[0.017, 0.015, 0.012, 0.009, 0.006, 0.0025],
                    count=9)
    q = dict(scale=1.0, girth=1.08, torso=torso,
             neck=[(0, 0.22, 0.70), (0, 0.31, 0.82), (0, 0.37, 0.94), (0, 0.39, 1.0)], neck_r=[0.1, 0.088, 0.072, 0.064],
             head=[((0, 0.345, 1.04), 0.035, 0.035, 0.035), ((0, 0.37, 1.04), 0.058, 0.06, 0.06), ((0, 0.42, 1.015), 0.062, 0.062, 0.068),
                   ((0, 0.475, 0.98), 0.05, 0.048, 0.055), ((0, 0.53, 0.945), 0.038, 0.036, 0.042), ((0, 0.57, 0.92), 0.03, 0.028, 0.032),
                   ((0, 0.59, 0.905), 0.018, 0.018, 0.02)],
             ear=[(0.04, 0.385, 1.07), (0.07, 0.38, 1.12), (0.095, 0.372, 1.165), (0.11, 0.368, 1.19)], ear_w=[0.016, 0.024, 0.016, 0.003],
             ear_thin=0.35, horn=horn, eye=((0.052, 0.455, 1.005), (0.85, 0.45, 0.25)), eye_r=0.011,
             legF=F, legB=Bk, tail=[(0, -0.45, 0.70), (0, -0.5, 0.66), (0, -0.52, 0.61)], tail_r=[0.03, 0.025, 0.012],
             bones=quad_bones(0.21, -0.32, 0.075, 0.085, hb, (0, 0.385, 1.0), (0, 0.585, 0.91), (0.04, 0.385, 1.07),
                              (0.11, 0.368, 1.19), ((0, -0.45, 0.70), (0, -0.52, 0.61))))
    parts, bones = quadruped(q)

    def painter(p, P, Nn, s, t):
        k = p.kind
        z = P[..., 2]
        if k == "torso" or k == "neck" or k == "tail":
            c = fur(P, "6A4C35", 0.09, 3)
            c = mix(c, smooth(0.2, 0.75, Nn[..., 2]) * 0.55, "3E2C1F")                     # dos plus sombre
            c = mix(c, smooth(-0.35, -0.8, Nn[..., 2]), "B49A78")                           # ventre clair
            band = smooth(-0.15, -0.3, Nn[..., 2]) * (1 - smooth(-0.45, -0.6, Nn[..., 2]))  # bande sombre du flanc
            c = mix(c, band * (k == "torso") * 0.85, "2E221A")
            if k == "neck":
                c = mix(c, smooth(-0.3, -0.75, Nn[..., 2]), "D8C7A6")                       # gorge creme
            if k == "tail":
                c = mix(c, np.ones_like(z), "2A2019")
            return c
        if k.startswith("leg"):
            c = fur(P, "5E4430", 0.08, 4)
            c = mix(c, smooth(0.45, 0.32, z), "2B211A")
            c = mix(c, smooth(0.035, 0.02, z), "151210")
            return c
        if k == "head":
            c = fur(P, "D9CAA9", 0.06, 6, 90)
            e, sa = side_elev(s)
            ac = 52 - 85 * t
            stripe = (1 - smooth(10, 20, np.abs(e - ac))) * smooth(0.12, 0.25, t) * (1 - smooth(0.9, 0.98, t))
            c = mix(c, stripe, "1F1813")
            c = mix(c, smooth(0.15, 0.0, t) * 0.8, "6A4C35")                                # nuque brune
            c = mix(c, smooth(0.9, 0.97, t), "1C1714")                                       # truffe
            return c
        if k == "ear":
            c = fur(P, "6A4C35", 0.06, 8)
            c = mix(c, smooth(0.2, 0.7, np.cos(-math.pi / 2 + 2 * math.pi * s)) * 0.0 + (np.abs(np.cos(2 * math.pi * s)) < 0.5) * 0.6, "D8C7A6")
            return mix(c, smooth(0.8, 0.95, t), "1F1813")
        if k == "horn":
            c = np.broadcast_to(hexf("1D1916"), P.shape).copy()
            return c * (1 + 0.12 * np.sin(t * 60)[..., None])
        if k == "eye":
            return mix(mix(np.broadcast_to(hexf("2B1A0E"), P.shape).copy(), smooth(0.55, 0.75, t), "4A2E14"), smooth(0.8, 0.9, t), "060504")
        return np.broadcast_to(hexf("6A4C35"), P.shape).copy()
    return dict(parts=parts, bones=bones, painter=painter, anims=quad_anims("Chamois"), socle=("rock", 0.42, 0.3, 0.22, 11),
                real="chamois adulte : 0,75 m au garrot, 1,15 m du nez à la queue, cornes en crochet de 0,2 m",
                markers={"HeadPoint": (0, 0.45, 1.0)})


# ---- Bouquetin -------------------------------------------------------------------------------------------
def ibex():
    hb = 0.7
    torso = [(-0.58, 0.725, 0.06, 0.06, 0.06), (-0.53, 0.73, 0.14, 0.13, 0.14), (-0.42, 0.73, 0.185, 0.16, 0.2),
             (-0.22, 0.72, 0.2, 0.165, 0.235), (0.0, 0.72, 0.205, 0.17, 0.245), (0.18, 0.74, 0.2, 0.19, 0.245),
             (0.31, 0.765, 0.17, 0.18, 0.21), (0.4, 0.8, 0.12, 0.13, 0.15)]
    F, Bk = legs(0.1, 0.25, 0.11, -0.4, hb, knee=0.27)
    F["r"] = [0.09, 0.07, 0.04, 0.03, 0.034]
    Bk["r"] = [0.115, 0.09, 0.04, 0.03, 0.034]

    def horn(sx):
        pts = []
        for k in range(8):
            th = R(5 + 160 * k / 7)
            pts.append((sx * (0.04 + 0.12 * k / 7), 0.24 + 0.27 * math.cos(th), 1.2 + 0.32 * math.sin(th)))
        return dict(pts=pts, r=[0.05, 0.047, 0.042, 0.036, 0.03, 0.023, 0.015, 0.006], count=20, n=8, ridges=True)
    q = dict(scale=1.0, girth=1.1, torso=torso,
             neck=[(0, 0.26, 0.8), (0, 0.36, 0.93), (0, 0.42, 1.05), (0, 0.44, 1.1)], neck_r=[0.13, 0.11, 0.09, 0.08],
             head=[((0, 0.40, 1.15), 0.045, 0.045, 0.045), ((0, 0.43, 1.15), 0.072, 0.075, 0.075), ((0, 0.49, 1.12), 0.076, 0.072, 0.085),
                   ((0, 0.55, 1.08), 0.062, 0.056, 0.07), ((0, 0.61, 1.04), 0.048, 0.042, 0.054), ((0, 0.655, 1.015), 0.036, 0.032, 0.04),
                   ((0, 0.68, 1.0), 0.02, 0.02, 0.022)],
             ear=[(0.065, 0.45, 1.17), (0.1, 0.44, 1.19), (0.13, 0.425, 1.2), (0.15, 0.415, 1.2)], ear_w=[0.016, 0.022, 0.014, 0.003],
             ear_thin=0.35, horn=horn, eye=((0.066, 0.525, 1.115), (0.85, 0.4, 0.3)), eye_r=0.013,
             legF=F, legB=Bk, tail=[(0, -0.56, 0.78), (0, -0.61, 0.74), (0, -0.63, 0.69)], tail_r=[0.035, 0.03, 0.014],
             beard=[(0, 0.6, 0.98), (0, 0.6, 0.94), (0, 0.595, 0.9)], beard_r=[0.022, 0.018, 0.006],
             bones=quad_bones(0.25, -0.4, 0.1, 0.11, hb, (0, 0.44, 1.12), (0, 0.675, 1.0), (0.065, 0.45, 1.17),
                              (0.15, 0.415, 1.2), ((0, -0.56, 0.78), (0, -0.63, 0.69))))
    parts, bones = quadruped(q)

    def painter(p, P, Nn, s, t):
        k = p.kind
        z = P[..., 2]
        if k in ("torso", "neck", "tail"):
            c = fur(P, "7A6247", 0.1, 13)
            c = mix(c, smooth(0.3, 0.8, Nn[..., 2]) * 0.35, "5E4A36")
            c = mix(c, smooth(-0.4, -0.85, Nn[..., 2]), "C2B08E")
            if k == "torso":
                c = mix(c, (P[..., 1] < -0.5) * smooth(-0.2, -0.6, Nn[..., 1]) * 0.6, "C8B796")  # miroir clair
            if k == "tail":
                c = mix(c, np.ones_like(z), "3A2C20")
            return c
        if k.startswith("leg"):
            c = fur(P, "6E5840", 0.08, 14)
            c = mix(c, smooth(0.5, 0.3, z) * smooth(-0.2, 0.4, Nn[..., 1]), "33281E")       # devant des pattes sombre
            return mix(c, smooth(0.04, 0.02, z), "1A1613")
        if k == "head":
            c = fur(P, "7E6649", 0.07, 15, 90)
            c = mix(c, smooth(0.75, 0.95, t) * smooth(-0.1, -0.6, Nn[..., 2]), "BCA986")
            return mix(c, smooth(0.93, 0.99, t), "201B17")
        if k == "beard":
            return fur(P, "3B2F24", 0.1, 16, 120)
        if k == "ear":
            c = fur(P, "7A6247", 0.06, 17)
            return mix(c, (np.abs(np.cos(2 * math.pi * s)) < 0.5) * 0.5, "CDBB98")
        if k == "horn":
            c = np.broadcast_to(hexf("5B4E3F"), P.shape).copy()
            c = mix(c, (np.sin(t * 2 * math.pi * 9) > 0.7) * smooth(-0.2, 0.6, Nn[..., 1]), "8A7C68")  # bourrelets clairs
            return mix(c, smooth(0.85, 1.0, t) * 0.6, "2E2721")
        if k == "eye":
            return mix(mix(np.broadcast_to(hexf("6B4A1E"), P.shape).copy(), smooth(0.55, 0.7, t), "8E6A2A"), smooth(0.82, 0.9, t), "060504")
        return np.broadcast_to(hexf("7A6247"), P.shape).copy()
    return dict(parts=parts, bones=bones, painter=painter, anims=quad_anims("Ibex", look=30), socle=("rock", 0.55, 0.36, 0.26, 23),
                real="bouquetin mâle : 0,9 m au garrot, 1,4 m de long, cornes en arc de 0,85 m à bourrelets",
                markers={"HeadPoint": (0, 0.5, 1.12)})


# ---- Renard (assis) --------------------------------------------------------------------------------------
def fox():
    parts = []
    tor = [((0, -0.13, 0.08), 0.06, 0.05, 0.05), ((0, -0.12, 0.13), 0.115, 0.1, 0.09), ((0, -0.09, 0.21), 0.11, 0.095, 0.095),
           ((0, -0.05, 0.29), 0.095, 0.085, 0.095), ((0, -0.01, 0.36), 0.08, 0.07, 0.085), ((0, 0.015, 0.41), 0.06, 0.055, 0.06)]
    parts.append(Part("torso", tor, n=14, bones=["Body", "Chest"]))
    parts.append(tube("neck", [(0, 0.0, 0.38), (0, 0.03, 0.44), (0, 0.05, 0.47)], [0.065, 0.055, 0.05], n=10, count=4,
                      cap0=False, bones=["Chest", "Head"]))
    hd = [((0, 0.005, 0.5), 0.03, 0.03, 0.03), ((0, 0.03, 0.505), 0.06, 0.055, 0.05), ((0, 0.07, 0.495), 0.058, 0.05, 0.05),
          ((0, 0.11, 0.475), 0.034, 0.03, 0.032), ((0, 0.15, 0.46), 0.02, 0.018, 0.02), ((0, 0.172, 0.455), 0.01, 0.01, 0.01)]
    parts.append(Part("head", hd, n=12, rigid="Head"))
    for sx, side in ((-1, "L"), (1, "R")):
        e = tube(f"ear{side}", [(sx * 0.03, 0.045, 0.535), (sx * 0.045, 0.04, 0.58), (sx * 0.057, 0.035, 0.62)], [0.03, 0.022, 0.002],
                 n=6, count=4, ref=(0, 1, 0), rigid=f"Ear.{side}", kind="ear")
        e.rings = [(c, ra * 0.3, rt, rb) for c, ra, rt, rb in e.rings]
        e.frames()
        parts.append(e)
        parts.append(eye_part(f"eye{side}", (sx * 0.036, 0.09, 0.505), (sx * 0.8, 0.55, 0.15), 0.009, "Head"))
        parts.append(tube(f"legF{side}", [(sx * 0.05, 0.03, 0.34), (sx * 0.052, 0.06, 0.2), (sx * 0.054, 0.075, 0.05),
                                         (sx * 0.055, 0.085, 0.0)], [0.035, 0.022, 0.017, 0.016], n=8, count=6, cap0=False,
                          bones=["Chest", f"Leg.{side}"], kind="legF"))
        parts[-1].rings[-1] = (Vector((sx * 0.055, 0.085, 0.004)),) + parts[-1].rings[-1][1:]
        parts.append(Part(f"paw{side}", loft_rings([Vector((sx * 0.055, 0.075, 0.022)), Vector((sx * 0.055, 0.1, 0.021)),
                                                    Vector((sx * 0.055, 0.115, 0.014))], [0.02, 0.019, 0.01]),
                          n=8, bones=[f"Leg.{side}"], kind="paw"))
        parts.append(Part(f"thigh{side}", loft_rings([Vector((sx * 0.085, -0.17, 0.08)), Vector((sx * 0.095, -0.11, 0.09)),
                                                      Vector((sx * 0.092, -0.04, 0.075)), Vector((sx * 0.085, 0.0, 0.05))],
                                                     [0.04, 0.065, 0.055, 0.03]), n=10, bones=["Body"], kind="thigh"))
        parts.append(Part(f"hfoot{side}", loft_rings([Vector((sx * 0.08, -0.03, 0.019)), Vector((sx * 0.08, 0.03, 0.018)),
                                                      Vector((sx * 0.08, 0.055, 0.012))], [0.017, 0.016, 0.008]),
                          n=6, bones=["Body"], kind="paw"))
    tail = [(0, -0.17, 0.07), (0.07, -0.215, 0.07), (0.16, -0.14, 0.075), (0.19, -0.03, 0.062), (0.16, 0.06, 0.03)]
    parts.append(tube("tail", tail, [0.035, 0.065, 0.07, 0.055, 0.02], n=10, count=9, cap0=False,
                      bones=["Body", "Tail1", "Tail2", "Tail3"]))
    bones = [("Root", (0, 0, 0), (0, 0.1, 0), None),
             ("Body", (0, -0.12, 0.1), (0, -0.04, 0.3), "Root"),
             ("Chest", (0, -0.04, 0.3), (0, 0.03, 0.44), "Body"),
             ("Head", (0, 0.03, 0.48), (0, 0.17, 0.455), "Chest"),
             ("Ear.L", (-0.03, 0.045, 0.535), (-0.057, 0.035, 0.62), "Head"),
             ("Ear.R", (0.03, 0.045, 0.535), (0.057, 0.035, 0.62), "Head"),
             ("Leg.L", (-0.05, 0.03, 0.34), (-0.055, 0.085, 0.01), "Chest"),
             ("Leg.R", (0.05, 0.03, 0.34), (0.055, 0.085, 0.01), "Chest"),
             ("Tail1", (0, -0.17, 0.07), (0.09, -0.2, 0.07), "Body"),
             ("Tail2", (0.09, -0.2, 0.07), (0.185, -0.08, 0.065), "Tail1"),
             ("Tail3", (0.185, -0.08, 0.065), (0.16, 0.06, 0.03), "Tail2")]

    def painter(p, P, Nn, s, t):
        k = p.kind
        z = P[..., 2]
        orange = lambda sd: fur(P, "C2602A", 0.09, sd)
        if k in ("torso", "neck", "thigh"):
            c = orange(31)
            front = smooth(0.25, 0.7, Nn[..., 1]) * smooth(0.18, 0.28, z) * (1 - smooth(0.06, 0.1, np.abs(P[..., 0]) - 0.0) * 0.0)
            c = mix(c, front * (np.abs(P[..., 0]) < 0.07), "EDE6DA")                       # plastron blanc
            return mix(c, smooth(0.5, 0.9, Nn[..., 2]) * 0.3, "9A4520")
        if k == "legF":
            c = orange(32)
            return mix(c, smooth(0.24, 0.14, z), "2A1D16")
        if k == "paw":
            return fur(P, "2A1D16", 0.06, 33)
        if k == "head":
            c = orange(34)
            e, sa = side_elev(s)
            cheek = smooth(-5, -25, e) * smooth(0.3, 0.45, t)
            c = mix(c, cheek, "EFE9DE")                                                    # joues et menton blancs
            c = mix(c, smooth(0.55, 0.7, t) * smooth(-10, -30, e) * 0.0, "EFE9DE")
            return mix(c, smooth(0.93, 0.98, t), "161210")                                  # truffe
        if k == "ear":
            c = orange(35)
            inner = np.abs(np.cos(2 * math.pi * s)) < 0.5
            c = mix(c, inner * 0.7, "E9DDCB")
            return mix(c, smooth(0.45, 0.8, t) * (1 - inner), "1E1612")                    # dos d'oreille noir
        if k == "tail":
            c = orange(36)
            c = mix(c, smooth(0.5, 0.9, Nn[..., 2]) * 0.25, "8E3E1C")
            return mix(c, smooth(0.82, 0.9, t), "F1ECE3")                                  # bout blanc
        if k == "eye":
            c = mix(np.broadcast_to(hexf("C48A2A"), P.shape).copy(), smooth(0.35, 0.5, t) * (1 - smooth(0.5, 0.6, t)), "8A5A14")
            return mix(c, smooth(0.78, 0.86, t), "080605")
        return orange(37)
    k_ = lambda f, rots: (f, rots, None)
    idle = {"Body": wave(8, 120, 0.8, 0, "X"), "Chest": wave(8, 120, 1.5, 0.5, "X"), "Head": wave(8, 120, -1.5, 1.1, "X"),
            "Ear.L": wave(4, 120, 3, 0.2, "Y"), "Ear.R": wave(4, 120, -3, 0.9, "Y"), "Tail3": wave(4, 120, 4, 0, "Z")}
    look = {"Chest": [k_(1, [("Z", 0)]), k_(30, [("Z", 12)]), k_(80, [("Z", 12)]), k_(105, [("Z", 0)]), k_(130, [("Z", -10)]),
                      k_(165, [("Z", -10)]), k_(181, [("Z", 0)])],
            "Head": [k_(1, [("Z", 0)]), k_(30, [("Z", 30), ("Y", -8)]), k_(80, [("Z", 30), ("Y", -12)]), k_(105, [("Z", 0)]),
                     k_(130, [("Z", -35), ("Y", 10)]), k_(165, [("Z", -35), ("Y", 6)]), k_(181, [("Z", 0)])],
            "Ear.L": [k_(1, [("Y", 0)]), k_(40, [("Y", 15)]), k_(140, [("Y", -8)]), k_(181, [("Y", 0)])],
            "Ear.R": [k_(1, [("Y", 0)]), k_(40, [("Y", 8)]), k_(140, [("Y", -15)]), k_(181, [("Y", 0)])]}
    tailk = {"Tail1": [k_(1, [("Z", 0)]), k_(20, [("Z", 12)]), k_(45, [("Z", -6)]), k_(61, [("Z", 0)])],
             "Tail2": [k_(1, [("Z", 0)]), k_(24, [("Z", 18)]), k_(49, [("Z", -10)]), k_(61, [("Z", 0)])],
             "Tail3": [k_(1, [("Z", 0)]), k_(28, [("Z", 22), ("X", 10)]), k_(53, [("Z", -14)]), k_(61, [("Z", 0)])],
             "Ear.L": [k_(1, [("Y", 0)]), k_(8, [("Y", -25)]), k_(14, [("Y", 0)]), k_(61, [("Y", 0)])],
             "Ear.R": [k_(1, [("Y", 0)]), k_(30, [("Y", 0)]), k_(36, [("Y", 25)]), k_(42, [("Y", 0)]), k_(61, [("Y", 0)])]}
    anims = [("MET_Anim_Fox_Idle", 120, idle), ("MET_Anim_Fox_Look", 180, look), ("MET_Anim_Fox_Tail", 60, tailk)]
    return dict(parts=parts, bones=bones, painter=painter, anims=anims, socle=None,
                real="renard roux assis : 0,62 m jusqu'aux pointes des oreilles, queue de 0,4 m enroulée",
                markers={"HeadPoint": (0, 0.08, 0.5)})


# ---- Marmotte (debout) ------------------------------------------------------------------------------------
def marmot():
    parts = []
    tor = [((0, -0.01, 0.025), 0.07, 0.07, 0.07), ((0, -0.01, 0.07), 0.13, 0.12, 0.12), ((0, -0.005, 0.15), 0.14, 0.13, 0.135),
           ((0, 0.005, 0.24), 0.125, 0.115, 0.12), ((0, 0.015, 0.32), 0.1, 0.095, 0.1), ((0, 0.02, 0.37), 0.075, 0.07, 0.075),
           ((0, 0.02, 0.4), 0.05, 0.05, 0.05)]
    parts.append(Part("torso", tor, n=14, bones=["Body", "Chest"]))
    hd = [((0, -0.04, 0.445), 0.045, 0.045, 0.045), ((0, -0.012, 0.45), 0.08, 0.07, 0.068), ((0, 0.035, 0.447), 0.085, 0.072, 0.068),
          ((0, 0.078, 0.435), 0.064, 0.052, 0.05), ((0, 0.104, 0.424), 0.038, 0.034, 0.034), ((0, 0.118, 0.418), 0.014, 0.014, 0.014)]
    parts.append(Part("head", hd, n=12, rigid="Head"))
    for sx, side in ((-1, "L"), (1, "R")):
        parts.append(Part(f"ear{side}", loft_rings([Vector((sx * 0.062, -0.005, 0.485)), Vector((sx * 0.07, -0.007, 0.495)),
                                                    Vector((sx * 0.074, -0.009, 0.5))], [0.016, 0.017, 0.006]),
                          n=6, ref=(0, 0, 1), rigid="Head", kind="ear"))
        parts.append(eye_part(f"eye{side}", (sx * 0.05, 0.068, 0.465), (sx * 0.75, 0.6, 0.25), 0.008, "Head"))
        parts.append(tube(f"arm{side}", [(sx * 0.085, 0.04, 0.33), (sx * 0.08, 0.09, 0.28), (sx * 0.055, 0.115, 0.25),
                                         (sx * 0.04, 0.12, 0.235)], [0.035, 0.026, 0.02, 0.012], n=8, count=5, cap0=False,
                          bones=["Chest", f"Arm.{side}"], kind="arm"))
        parts.append(Part(f"foot{side}", loft_rings([Vector((sx * 0.075, 0.0, 0.016)), Vector((sx * 0.075, 0.06, 0.018)),
                                                     Vector((sx * 0.072, 0.1, 0.012))], [0.025, 0.024, 0.01]),
                          n=6, bones=["Body"], kind="foot"))
    parts.append(tube("tail", [(0, -0.1, 0.05), (0, -0.17, 0.03), (0, -0.24, 0.022)], [0.035, 0.03, 0.016], n=8, count=5,
                      cap0=False, bones=["Body", "Tail"]))
    bones = [("Root", (0, 0, 0), (0, 0.1, 0), None),
             ("Body", (0, -0.01, 0.04), (0, 0.0, 0.22), "Root"),
             ("Chest", (0, 0.0, 0.22), (0, 0.02, 0.4), "Body"),
             ("Head", (0, 0.0, 0.43), (0, 0.11, 0.415), "Chest"),
             ("Arm.L", (-0.085, 0.04, 0.33), (-0.04, 0.12, 0.235), "Chest"),
             ("Arm.R", (0.085, 0.04, 0.33), (0.04, 0.12, 0.235), "Chest"),
             ("Tail", (0, -0.1, 0.05), (0, -0.24, 0.022), "Body")]

    def painter(p, P, Nn, s, t):
        k = p.kind
        base = lambda sd: fur(P, "93704A", 0.1, sd, 70)
        if k == "torso":
            c = base(41)
            c = mix(c, smooth(0.2, 0.8, Nn[..., 1]) * 0.7, "B5976E")                        # ventre plus clair
            return mix(c, smooth(-0.3, -0.9, Nn[..., 1]) * 0.3, "6E5236")
        if k == "head":
            c = base(42)
            c = mix(c, smooth(0.4, 0.8, Nn[..., 2]) * smooth(0.55, 0.2, t), "4E3A28")       # calotte sombre
            c = mix(c, smooth(0.62, 0.8, t) * smooth(0.3, -0.5, Nn[..., 2]) * 0.8, "BFA889")  # museau clair dessous
            return mix(c, smooth(0.95, 0.99, t), "2A2019")
        if k == "ear":
            return fur(P, "6E5236", 0.08, 43)
        if k in ("arm", "foot"):
            c = base(44)
            return mix(c, smooth(0.6, 0.95, t), "3A2B1E")
        if k == "tail":
            c = fur(P, "6E5236", 0.1, 45)
            return mix(c, smooth(0.55, 0.85, t), "2A1F17")
        if k == "eye":
            return mix(np.broadcast_to(hexf("140F0B"), P.shape).copy(), smooth(0.8, 0.9, t), "050404")
        return base(46)
    k_ = lambda f, rots, off=None: (f, rots, off)
    idle = {"Body": wave(8, 90, 1.0, 0, "X"), "Chest": wave(8, 90, 2.0, 0.5, "X"), "Head": wave(8, 90, -2.0, 1.0, "X"),
            "Arm.L": wave(4, 90, 4, 0.3, "X"), "Arm.R": wave(4, 90, 4, 0.5, "X")}
    look = {"Chest": [k_(1, [("Z", 0)]), k_(20, [("Z", 15), ("X", -4)]), k_(70, [("Z", 15), ("X", -4)]), k_(90, [("Z", 0)]),
                      k_(110, [("Z", -15), ("X", -4)]), k_(160, [("Z", -15)]), k_(181, [("Z", 0)])],
            "Head": [k_(1, [("Z", 0)]), k_(20, [("Z", 35), ("X", -8)]), k_(70, [("Z", 35), ("X", -6)]), k_(90, [("Z", 0)]),
                     k_(110, [("Z", -40), ("X", -6)]), k_(160, [("Z", -40)]), k_(181, [("Z", 0)])]}
    tailk = {"Tail": [k_(1, [("X", 0)]), k_(6, [("X", 35)]), k_(12, [("X", -5)]), k_(18, [("X", 30)]), k_(26, [("X", 0)]),
                      k_(61, [("X", 0)])],
             "Head": [k_(1, [("X", 0)]), k_(10, [("X", -10)]), k_(30, [("X", -10)]), k_(45, [("X", 0)]), k_(61, [("X", 0)])],
             "Arm.L": [k_(1, [("X", 0)]), k_(10, [("X", -15)]), k_(30, [("X", -15)]), k_(45, [("X", 0)]), k_(61, [("X", 0)])],
             "Arm.R": [k_(1, [("X", 0)]), k_(10, [("X", -15)]), k_(30, [("X", -15)]), k_(45, [("X", 0)]), k_(61, [("X", 0)])]}
    anims = [("MET_Anim_Marmot_Idle", 90, idle), ("MET_Anim_Marmot_Look", 180, look), ("MET_Anim_Marmot_Tail", 60, tailk)]
    return dict(parts=parts, bones=bones, painter=painter, anims=anims, socle=("rock", 0.3, 0.24, 0.1, 31),
                real="marmotte des Alpes dressée : 0,49 m de haut, queue de 0,15 m",
                markers={"HeadPoint": (0, 0.05, 0.44)})


# ---- Oiseaux sur une branche ------------------------------------------------------------------------------
BIRDS = [("B1", "tit", (-0.2, 0.0, 0.085), 15), ("B2", "robin", (0.02, 0.01, 0.125), -10), ("B3", "tit", (0.24, 0.015, 0.165), 25)]


def birds():
    parts, bones = [], [("Root", (0, 0, 0), (0, 0.1, 0), None)]
    for bid, sp, (bx, by, bz), yaw in BIRDS:
        rot = Matrix.Rotation(R(yaw), 3, "Z")
        o = Vector((bx, by, bz))
        W = lambda p: o + rot @ Vector(p)
        sc_ = 1.0 if sp == "tit" else 1.05
        Sv = lambda p: W((p[0] * sc_, p[1] * sc_, p[2] * sc_))
        body = [(Sv((0, -0.045, 0.045)), 0.012, 0.012, 0.012), (Sv((0, -0.03, 0.05)), 0.024, 0.024, 0.026),
                (Sv((0, -0.005, 0.058)), 0.03, 0.03, 0.034), (Sv((0, 0.018, 0.07)), 0.027, 0.027, 0.03),
                (Sv((0, 0.032, 0.083)), 0.018, 0.018, 0.02)]
        parts.append(Part(f"{bid}_body", body, n=9, ref=(1, 0, 0) if True else None, bones=[f"{bid}_Body", f"{bid}_Head", f"{bid}_Tail"],
                          kind=f"{sp}_body"))
        rot_ = lambda v: tuple(rot @ Vector(v))
        hd = [(Sv((0, 0.022, 0.095)), 0.012, 0.012, 0.012), (Sv((0, 0.03, 0.1)), 0.019, 0.019, 0.018),
              (Sv((0, 0.042, 0.102)), 0.018, 0.017, 0.016), (Sv((0, 0.052, 0.1)), 0.011, 0.01, 0.011)]
        parts.append(Part(f"{bid}_head", hd, n=9, rigid=f"{bid}_Head", kind=f"{sp}_head"))
        parts.append(Part(f"{bid}_beak", loft_rings([Sv((0, 0.052, 0.099)), Sv((0, 0.06, 0.098)), Sv((0, 0.067, 0.097))],
                                                    [0.005, 0.003, 0.0005]), n=6, cap0=False, rigid=f"{bid}_Head", kind="beak"))
        tail = [(Sv((0, -0.042, 0.048)), 0.012, 0.003, 0.003), (Sv((0, -0.075, 0.03)), 0.014, 0.003, 0.003),
                (Sv((0, -0.1, 0.012)), 0.015, 0.0025, 0.0025)]
        parts.append(Part(f"{bid}_tail", tail, n=6, rigid=f"{bid}_Tail", kind=f"{sp}_tail"))
        for sx, side in ((-1, "L"), (1, "R")):
            wing = [(Sv((sx * 0.026, 0.02, 0.072)), 0.004, 0.012, 0.012), (Sv((sx * 0.029, -0.005, 0.06)), 0.005, 0.018, 0.018),
                    (Sv((sx * 0.026, -0.035, 0.045)), 0.004, 0.012, 0.012), (Sv((sx * 0.02, -0.06, 0.035)), 0.002, 0.004, 0.004)]
            parts.append(Part(f"{bid}_wing{side}", wing, n=6, ref=rot_((1, 0, 0)), rigid=f"{bid}_Wing.{side}", kind=f"{sp}_wing"))
            parts.append(eye_part(f"{bid}_eye{side}", Sv((sx * 0.013, 0.043, 0.105)), rot_((sx * 0.8, 0.5, 0.2)), 0.0035,
                                  f"{bid}_Head", kind="beye", n=5))
            parts.append(tube(f"{bid}_leg{side}", [Sv((sx * 0.009, 0.0, 0.035)), Sv((sx * 0.01, 0.004, 0.012)),
                                                  Sv((sx * 0.01, 0.006, -0.002))], [0.0025, 0.002, 0.002], n=4, count=3,
                              cap0=False, rigid=f"{bid}_Body", kind="bleg"))
        bones += [(f"{bid}_Body", tuple(Sv((0, -0.02, 0.03))), tuple(Sv((0, 0.02, 0.085))), "Root"),
                  (f"{bid}_Head", tuple(Sv((0, 0.025, 0.09))), tuple(Sv((0, 0.06, 0.1))), f"{bid}_Body"),
                  (f"{bid}_Tail", tuple(Sv((0, -0.04, 0.048))), tuple(Sv((0, -0.1, 0.012))), f"{bid}_Body"),
                  (f"{bid}_Wing.L", tuple(Sv((-0.026, 0.02, 0.072))), tuple(Sv((-0.022, -0.055, 0.037))), f"{bid}_Body"),
                  (f"{bid}_Wing.R", tuple(Sv((0.026, 0.02, 0.072))), tuple(Sv((0.022, -0.055, 0.037))), f"{bid}_Body")]

    def painter(p, P, Nn, s, t):
        k = p.kind
        sp = k.split("_")[0]
        z = P[..., 2]
        flat = lambda h: np.broadcast_to(hexf(h), P.shape).astype(np.float32).copy()
        if k == "beak":
            return flat("2A2622")
        if k == "beye":
            return mix(flat("0E0B09"), smooth(0.8, 0.9, t), "030303")
        if k == "bleg":
            return flat("6E6A66")
        if sp == "tit":
            if k.endswith("body"):
                c = fur(P, "D9C33A", 0.05, 51, 300)                                         # ventre jaune
                c = mix(c, smooth(0.0, 0.5, -Nn[..., 1] * 0.5 + Nn[..., 2]) * 0.0, "6E7D3A")
                back = smooth(-0.1, 0.4, Nn[..., 2] - Nn[..., 1] * 0.3)
                c = mix(c, back, "71803F")                                                   # dos vert olive
                stripe = (np.abs(Nn[..., 0]) < 0.25) * smooth(0.1, 0.5, Nn[..., 1] - Nn[..., 2] * 0.3)
                return mix(c, stripe, "141414")                                              # cravate noire
            if k.endswith("head"):
                c = flat("141414")
                e, sa = side_elev(s)
                cheek = (np.abs(e) < 25) * smooth(0.25, 0.4, t) * (1 - smooth(0.75, 0.85, t))
                return mix(c, cheek, "F1F1EC")                                               # joue blanche
            if k.endswith("wing"):
                c = fur(P, "5C7186", 0.05, 52, 300)
                return mix(c, (np.abs(t - 0.35) < 0.06), "E9ECEB")                           # barre alaire blanche
            if k.endswith("tail"):
                return fur(P, "4F5F70", 0.05, 53, 300)
        else:                                                                                # rouge-gorge
            if k.endswith("body"):
                c = fur(P, "6E5A44", 0.05, 54, 300)
                breast = smooth(0.0, 0.5, Nn[..., 1]) * smooth(0.045, 0.06, z - P[..., 2] * 0 + 0 * z) * 0 + smooth(0.0, 0.45, Nn[..., 1])
                c = mix(c, breast * (1 - smooth(-0.4, -0.75, Nn[..., 2])), "D8662E")         # poitrine orange
                return mix(c, smooth(-0.45, -0.85, Nn[..., 2]), "E6E1D8")                    # ventre blanc
            if k.endswith("head"):
                c = fur(P, "6E5A44", 0.05, 55, 300)
                e, sa = side_elev(s)
                return mix(c, smooth(10, -15, e) * smooth(0.25, 0.45, t), "D8662E")           # face orange
            if k.endswith("wing") or k.endswith("tail"):
                return fur(P, "5E4C3A", 0.06, 56, 300)
        return flat("777777")
    k_ = lambda f, rots, off=None: (f, rots, off)
    idle, peck, flut = {}, {}, {}
    for n_, (bid, sp, pos, yaw) in enumerate(BIRDS):
        ph = n_ * 1.7
        idle[f"{bid}_Head"] = [k_(1, [("Z", 0)]), k_(12 + 7 * n_, [("Z", 35 - 20 * n_)]), k_(40 + 5 * n_, [("Z", 35 - 20 * n_)]),
                               k_(50 + 5 * n_, [("Z", -30 + 15 * n_)]), k_(80, [("Z", -30 + 15 * n_)]), k_(91, [("Z", 0)])]
        idle[f"{bid}_Tail"] = [k_(1, [("X", 0)]), k_(20 + 9 * n_, [("X", 0)]), k_(24 + 9 * n_, [("X", 20)]), k_(30 + 9 * n_, [("X", 0)]),
                               k_(91, [("X", 0)])]
        st = 1 + 14 * n_
        peck[f"{bid}_Body"] = [k_(1, [("X", 0)]), k_(st, [("X", 0)]), k_(st + 5, [("X", -35)]), k_(st + 8, [("X", -28)]),
                               k_(st + 11, [("X", -35)]), k_(st + 17, [("X", 0)]), k_(61, [("X", 0)])]
        peck[f"{bid}_Head"] = [k_(1, [("X", 0)]), k_(st, [("X", 0)]), k_(st + 5, [("X", -25)]), k_(st + 8, [("X", -10)]),
                               k_(st + 11, [("X", -25)]), k_(st + 17, [("X", 0)]), k_(61, [("X", 0)])]
        peck[f"{bid}_Tail"] = [k_(1, [("X", 0)]), k_(st + 5, [("X", 25)]), k_(st + 17, [("X", 0)]), k_(61, [("X", 0)])]
    # petit envol : l'oiseau du milieu saute, bat des ailes et se repose ; les deux autres tournent la tete
    bid = "B2"
    up = [(1, 0), (8, 0), (14, 0.09), (20, 0.13), (26, 0.1), (32, 0.04), (36, 0.0), (61, 0.0)]
    flut[f"{bid}_Body"] = [k_(f, [("X", -10 if 8 < f < 36 else 0)], (0, 0, h)) for f, h in up]
    for side, sg in (("L", -1), ("R", 1)):
        keys = [k_(1, [("Y", 0)]), k_(8, [("Y", 0)])]
        for j, f in enumerate(range(10, 36, 3)):
            keys.append(k_(f, [("Y", sg * (70 if j % 2 == 0 else 5)), ("Z", sg * (-20 if j % 2 == 0 else 0))]))
        keys += [k_(37, [("Y", 0)]), k_(61, [("Y", 0)])]
        flut[f"{bid}_Wing.{side}"] = keys
    flut[f"{bid}_Tail"] = [k_(1, [("X", 0)]), k_(12, [("X", 15)]), k_(30, [("X", -10)]), k_(38, [("X", 20)]), k_(46, [("X", 0)]),
                          k_(61, [("X", 0)])]
    for b2, sgn in (("B1", 1), ("B3", -1)):
        flut[f"{b2}_Head"] = [k_(1, [("Z", 0)]), k_(14, [("Z", sgn * 45), ("X", 10)]), k_(40, [("Z", sgn * 45), ("X", 10)]),
                              k_(52, [("Z", 0)]), k_(61, [("Z", 0)])]
    anims = [("MET_Anim_Birds_Idle", 90, idle), ("MET_Anim_Birds_Peck", 60, peck), ("MET_Anim_Birds_Flutter", 60, flut)]
    return dict(parts=parts, bones=bones, painter=painter, anims=anims, socle=("branch",),
                real="2 mésanges charbonnières et 1 rouge-gorge : 0,14 m du bec à la queue ; branche de 0,95 m",
                markers={"Bird1": BIRDS[0][2], "Bird2": BIRDS[1][2], "Bird3": BIRDS[2][2]})


# ---- Chouette (type harfang) sur une souche ---------------------------------------------------------------
def owl():
    parts = []
    tor = [((0, 0.0, 0.03), 0.07, 0.06, 0.06), ((0, 0.0, 0.08), 0.135, 0.12, 0.125), ((0, 0.0, 0.17), 0.16, 0.145, 0.15),
           ((0, -0.005, 0.27), 0.155, 0.14, 0.14), ((0, -0.01, 0.35), 0.13, 0.12, 0.115), ((0, -0.01, 0.4), 0.1, 0.095, 0.09)]
    parts.append(Part("torso", tor, n=14, bones=["Body", "Head"]))
    hd = [((0, -0.1, 0.47), 0.05, 0.05, 0.05), ((0, -0.08, 0.475), 0.1, 0.095, 0.09), ((0, -0.03, 0.48), 0.125, 0.115, 0.11),
          ((0, 0.03, 0.478), 0.125, 0.11, 0.11), ((0, 0.07, 0.472), 0.11, 0.095, 0.1), ((0, 0.09, 0.468), 0.075, 0.07, 0.075),
          ((0, 0.1, 0.465), 0.03, 0.03, 0.03)]
    parts.append(Part("head", hd, n=14, rigid="Head"))
    parts.append(Part("beak", loft_rings([Vector((0, 0.09, 0.462)), Vector((0, 0.11, 0.455)), Vector((0, 0.118, 0.44))],
                                         [0.012, 0.008, 0.002]), n=6, cap0=False, rigid="Head", kind="beak"))
    for sx, side in ((-1, "L"), (1, "R")):
        ec = Vector((sx * 0.045, 0.094, 0.49))
        parts.append(eye_part(f"eye{side}", ec, (sx * 0.25, 1.0, 0.0), 0.02, "Head", kind="oeye"))
        # paupiere superieure : calotte autour de l'oeil, ouverte (rangee en haut et en arriere, dans la tete)
        ax = Matrix.Rotation(R(110), 3, "X") @ Vector((sx * 0.25, 1.0, 0.0)).normalized()
        rr = 0.024
        lid = [(ec + ax * rr * math.cos(R(phi)), rr * math.sin(R(phi)) + 1e-4, rr * math.sin(R(phi)) + 1e-4,
                rr * math.sin(R(phi)) + 1e-4) for phi in (8, 35, 60, 82)]
        p = Part(f"lid{side}", lid, n=10, ref=(1, 0, 0), cap1=False, rigid=f"Lid.{side}", kind="lid")
        parts.append(p)
        wing = [((sx * 0.14, 0.02, 0.36), 0.03, 0.06, 0.06), ((sx * 0.165, -0.02, 0.26), 0.035, 0.085, 0.085),
                ((sx * 0.16, -0.06, 0.15), 0.03, 0.075, 0.075), ((sx * 0.13, -0.1, 0.06), 0.02, 0.05, 0.05),
                ((sx * 0.09, -0.13, 0.0), 0.008, 0.02, 0.02)]
        parts.append(Part(f"wing{side}", wing, n=10, ref=(1, 0, 0), bones=[f"Wing.{side}"], rigid=f"Wing.{side}", kind="wing"))
        parts.append(Part(f"foot{side}", loft_rings([Vector((sx * 0.05, 0.02, 0.05)), Vector((sx * 0.05, 0.06, 0.02)),
                                                     Vector((sx * 0.05, 0.085, 0.01))], [0.03, 0.025, 0.012]),
                          n=8, bones=["Body"], kind="foot"))
        for k in range(3):
            a = R(-25 + 25 * k)
            b = Vector((sx * 0.05 + math.sin(a) * 0.02, 0.085, 0.012))
            parts.append(Part(f"claw{side}{k}", loft_rings([b, b + Vector((math.sin(a) * 0.012, 0.012, -0.006)),
                                                            b + Vector((math.sin(a) * 0.016, 0.02, -0.012))], [0.004, 0.003, 0.0005]),
                              n=4, cap0=False, rigid="Body", kind="claw"))
    parts.append(Part("tail", [((0, -0.1, 0.06), 0.06, 0.01, 0.01), ((0, -0.15, 0.01), 0.065, 0.008, 0.008),
                               ((0, -0.17, -0.02), 0.05, 0.005, 0.005)], n=6, rigid="Body", kind="tail"))
    bones = [("Root", (0, 0, 0), (0, 0.1, 0), None),
             ("Body", (0, 0.0, 0.03), (0, -0.01, 0.38), "Root"),
             ("Head", (0, -0.01, 0.4), (0, 0.0, 0.6), "Body"),
             ("Wing.L", (-0.14, 0.02, 0.36), (-0.1, -0.12, 0.02), "Body"),
             ("Wing.R", (0.14, 0.02, 0.36), (0.1, -0.12, 0.02), "Body"),
             ("Lid.L", (-0.045, 0.094, 0.49), (-0.08, 0.094, 0.49), "Head"),
             ("Lid.R", (0.045, 0.094, 0.49), (0.08, 0.094, 0.49), "Head")]

    def painter(p, P, Nn, s, t):
        k = p.kind
        flat = lambda h: np.broadcast_to(hexf(h), P.shape).astype(np.float32).copy()
        white = lambda sd: fur(P, "F0EEE8", 0.035, sd, 120)
        if k in ("torso", "head", "lid", "foot", "tail"):
            c = white(61)
            dens = 0.55 if k == "torso" else 0.35
            sp = spots(P * np.array([1, 1, 2.2]), 0.022, dens, 0.32, 62)
            if k == "torso":
                sp = sp * smooth(-0.6, 0.2, -Nn[..., 1] + 0.2)                               # plus de taches dans le dos
            if k == "head":
                face = smooth(0.3, 0.7, Nn[..., 1])
                sp = sp * (1 - face) * smooth(0.0, 0.4, Nn[..., 2] + 0.2)
            if k == "lid":
                c = mix(c, smooth(0.8, 1.0, t), "8F8170")
            return mix(c, sp * 0.85, "6A5644")
        if k == "wing":
            c = white(63)
            sp = spots(P * np.array([1, 1, 1.6]), 0.02, 0.7, 0.38, 64)
            c = mix(c, smooth(0.6, 0.95, t) * 0.5, "A49582")
            return mix(c, sp, "5E4B3A")
        if k == "beak":
            return flat("2C2826")
        if k == "claw":
            return flat("1A1816")
        if k == "oeye":
            c = mix(flat("6A5A2A"), smooth(0.35, 0.5, t), "F0C232")
            return mix(c, smooth(0.8, 0.88, t), "050505")
        return white(65)
    k_ = lambda f, rots, off=None: (f, rots, off)
    idle = {"Body": wave(8, 120, 1.0, 0, "X"), "Head": wave(8, 120, -1.2, 0.8, "X"),
            "Wing.L": wave(4, 120, 2.0, 0.3, "Y"), "Wing.R": wave(4, 120, -2.0, 0.3, "Y")}
    look = {"Head": [k_(1, [("Z", 0)]), k_(25, [("Z", 95)]), k_(70, [("Z", 95)]), k_(85, [("Z", 95), ("Y", 15)]),
                     k_(100, [("Z", 95)]), k_(125, [("Z", 0)]), k_(145, [("Z", -80)]), k_(170, [("Z", -80)]), k_(181, [("Z", 0)])]}
    blink = {}
    for side in ("L", "R"):
        blink[f"Lid.{side}"] = [k_(1, [("X", 0)]), k_(10, [("X", 0)]), k_(14, [("X", -110)]), k_(18, [("X", -110)]),
                                k_(22, [("X", 0)]), k_(40, [("X", 0)]), k_(44, [("X", -110)]), k_(48, [("X", 0)]), k_(61, [("X", 0)])]
    anims = [("MET_Anim_Owl_Idle", 120, idle), ("MET_Anim_Owl_Look", 180, look), ("MET_Anim_Owl_Blink", 60, blink)]
    return dict(parts=parts, bones=bones, painter=painter, anims=anims, socle=("stump", 0.15, 0.5),
                real="chouette type harfang : 0,58 m de haut ; souche de 0,5 m",
                markers={"HeadPoint": (0, 0.0, 0.48)})


ANIMALS = [("chamois", "Chamois", "chamois", chamois), ("ibex", "Ibex", "bouquetin", ibex), ("fox", "Fox", "renard", fox),
           ("marmot", "Marmot", "marmotte", marmot), ("birds", "Birds", "oiseaux sur une branche", birds),
           ("owl", "Owl", "chouette", owl)]
BUDGET = {"birds": 1500}


# =========================================================================================================
def export_fbx(path, objs, anim):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", object_types={"MESH", "ARMATURE"}, mesh_smooth_type="FACE",
                             use_mesh_modifiers=False, add_leaf_bones=False, use_armature_deform_only=True,
                             armature_nodetype="NULL", bake_anim=anim, bake_anim_use_all_actions=False,
                             bake_anim_use_nla_strips=False, bake_anim_force_startend_keying=True, bake_anim_step=1.0,
                             bake_anim_simplify_factor=0.0, path_mode="AUTO")


def reread(path):
    K.reset_scene()
    bpy.ops.import_scene.fbx(filepath=path, axis_forward="-Z", axis_up="Y")
    sc = bpy.context.scene
    meshes = [o for o in sc.objects if o.type == "MESH"]
    arms = [o for o in sc.objects if o.type == "ARMATURE"]
    mn, mx = K.world_bbox(meshes)
    d = (mx - mn) / U
    skinned = [o for o in meshes if any(m.type == "ARMATURE" for m in o.modifiers)]
    maxinf = max((len(v.groups) for o in skinned for v in o.data.vertices), default=0)
    acts = [a.name for a in bpy.data.actions]
    frames = {}
    for a in bpy.data.actions:
        frames[a.name] = [round(a.frame_range[0]), round(a.frame_range[1])]
    return dict(parts={o.name: K.tri_count(o) for o in meshes}, triangles=sum(K.tri_count(o) for o in meshes),
                bones=sum(len(a.data.bones) for a in arms), skinned=[o.name for o in skinned], max_influences=maxinf,
                size_studio=[round(d.x, 2), round(d.z, 2), round(d.y, 2)], below_ground=mn.z < -1e-3,
                actions=acts, frames=frames, uv=all(len(o.data.uv_layers) > 0 for o in skinned))


def build_animal(key, Name, fn, coll):
    spec = fn()
    model = f"MET_Animal_{Name}"
    socle_objs, shift = [], Vector((0, 0, 0))
    so = spec["socle"]
    if so and so[0] == "rock":
        _, sx, sy, h, seed = so
        socle_objs = rock_socle(model, coll, sx, sy, h, seed)
        shift = Vector((0, 0, h * 0.96))
    elif so and so[0] == "stump":
        _, r, h = so
        socle_objs = stump_socle(model, coll, r, h)
        shift = Vector((0, 0, h + 0.005))
    elif so and so[0] == "branch":
        socle_objs = branch_socle(model, coll)
        shift = Vector((0, 0, 0.05))
        for o in socle_objs:
            o.data.transform(Matrix.Translation(shift))
    parts, bones = spec["parts"], spec["bones"]
    rects, dens = pack(parts)
    png = paint(parts, rects, lambda p, P, Nn, s, t: spec["painter"](p, P, Nn, s, t), os.path.join(TDIR, f"{model}_Color.png"))
    me, owner = build_mesh(f"{model}_Skin", parts, rects, shift)
    ob = bpy.data.objects.new(f"{model}_Skin", me)
    coll.objects.link(ob)
    ao = make_armature(model, bones, shift, coll)
    ob.parent = ao
    mod = ob.modifiers.new("Armature", "ARMATURE")
    mod.object = ao
    skin(ob, parts, owner, bones, shift)
    acts = []
    for an, length, tracks in spec["anims"]:
        acts.append((an, length, make_action(ao, an, length, tracks)))
    ao.animation_data.action = None
    return dict(key=key, Name=Name, model=model, spec=spec, skin=ob, rig=ao, bone_names=[bn.name for bn in ao.data.bones], socle=socle_objs, png=png, acts=acts, shift=shift,
                rects=len(rects))


def main():
    sc = K.reset_scene()
    sc.render.fps = FPS
    coll = bpy.data.collections.new("Animals")
    sc.collection.children.link(coll)
    built = []
    for key, Name, fr, fn in ANIMALS:
        if ONLY and key not in ONLY:
            continue
        b = build_animal(key, Name, fn, coll)
        built.append(b)
        print(f"BUILT {b['model']} tris={K.tri_count(b['skin'])} bones={len(b['rig'].data.bones)} socle="
              f"{sum(K.tri_count(o) for o in b['socle'])} actions={len(b['acts'])}", flush=True)
    # exports
    for b in built:
        objs = [b["rig"], b["skin"]] + b["socle"]
        b["rig"].animation_data.action = None
        for pb in b["rig"].pose.bones:
            pb.rotation_quaternion, pb.location = (1, 0, 0, 0), (0, 0, 0)
        b["fbx"] = os.path.join(MDIR, f"{b['key']}.fbx")
        export_fbx(b["fbx"], objs, False)
        b["anim_fbx"] = []
        for an, length, act in b["acts"]:
            b["rig"].animation_data.action = act
            sc.frame_start, sc.frame_end = 1, length + 1
            p = os.path.join(MDIR, f"anim_{b['key']}_{an.rsplit('_', 1)[-1].lower()}.fbx")
            export_fbx(p, [b["rig"], b["skin"]], True)
            b["anim_fbx"].append((an, length, p))
        b["rig"].animation_data.action = None
    blend = os.path.join(BDIR, "animals.blend" if not ONLY else "animals_partial.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend, compress=True)
    print("BLEND", os.path.relpath(blend, root), flush=True)
    renders = render(sc, built) if DO_RENDER else []
    # relecture
    res = []
    for b in built:
        rr = reread(b["fbx"])
        skin_t = sum(t for n, t in rr["parts"].items() if n.endswith("_Skin"))
        budget = BUDGET.get(b["key"], 2500)
        ok = skin_t <= budget and rr["max_influences"] <= 4 and not rr["below_ground"] and rr["uv"]
        print(f"FBX_REREAD {b['model']} tris={rr['triangles']} skin={skin_t}/{budget} parts={len(rr['parts'])} bones={rr['bones']} "
              f"maxinf={rr['max_influences']} size_studio={rr['size_studio']} below={rr['below_ground']} ok={ok}", flush=True)
        an = []
        for name, length, p in b["anim_fbx"]:
            ra = reread(p)
            fr = list(ra["frames"].values())
            print(f"ANIM_REREAD {name} file={os.path.basename(p)} actions={len(ra['actions'])} frames={fr} bones={ra['bones']}",
                  flush=True)
            an.append(dict(name=name, file=os.path.relpath(p, root).replace(os.sep, "/"), length=length, frames=fr,
                           seconds=round(length / FPS, 2)))
        res.append(dict(b=b, rr=rr, skin_t=skin_t, budget=budget, ok=ok, anims=an))
    return res, renders, blend


# =========================================================================================================
def prev_mats(b):
    m = T.image_mat(f"M_{b['model']}", b["png"], rough=0.85)
    b["skin"].data.materials.clear()
    b["skin"].data.materials.append(m)
    S.preview_materials(root, b["socle"])


def render(sc, built):
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    for b in built:
        prev_mats(b)
    # 1. planche : tous les animaux en ligne avec l'avatar de 5 studs
    xs, x = [], 0.0
    gap = 0.35
    for b in built:
        objs = [b["skin"]] + b["socle"]
        mn, mx = K.world_bbox(objs)
        w = mx.x - mn.x
        xs.append((b, x - mn.x))
        x += w + gap
    total = x
    for b, dx in xs:
        for o in [b["rig"]] + b["socle"]:
            o.location.x += dx - total / 2
    ref = V.person(prev, (-total / 2 - 0.6) / U, 0.0)
    mn = Vector(((-total / 2 - 1.0) / U, -3.0, 0.0))
    mx = Vector(((total / 2 + 0.2) / U, 3.0, 6.0))
    tiles = [C.shot(sc, mn, mx, os.path.join(MDIR, "an_tmp_line.png"), label="Planche 163 : chamois, bouquetin, renard, marmotte, "
                    "oiseaux, chouette · avatar de 5 studs", res=(1600, 620), samples=48, direction=(0.25, 1.0, 0.22), lens=50, zoom=2.1)]
    tiles.append(C.shot(sc, mn, mx, os.path.join(MDIR, "an_tmp_line2.png"), label="Vue de trois-quarts arrière", res=(1600, 620),
                        samples=48, direction=(-0.6, -1.0, 0.35), lens=50, zoom=2.1))
    S.save_grid(tiles, 1, os.path.join(MDIR, "animals_sheet.png"))
    print("SHEET animals_sheet.png", flush=True)
    for o in ref:
        o.hide_render = True
    # 2. gros plans : chaque animal seul (3/4 avant) puis poses cles de ses animations
    close, poses = [], []
    for b, dx in xs:
        others = [o for bb, _ in xs if bb is not b for o in [bb["skin"]] + bb["socle"]]
        for o in others:
            o.hide_render = True
        objs = [b["skin"]] + b["socle"]
        mn, mx = K.world_bbox(objs)
        pad = Vector((0.08, 0.08, 0.05))
        close.append(C.shot(sc, (mn - pad) / U, (mx + pad) / U, os.path.join(MDIR, f"an_tmp_c_{b['key']}.png"),
                            label=f"{b['model']}", res=(620, 560), samples=48, direction=(0.75, 1.0, 0.35), lens=60))
        for an, length, act in b["acts"]:
            b["rig"].animation_data.action = act
            mid = {"Idle": length // 4, "Look": 50, "Ears": 6, "Tail": 28, "Peck": 21, "Flutter": 20, "Blink": 16}.get(
                an.rsplit("_", 1)[-1], length // 3)
            sc.frame_set(mid + 1)
            poses.append(C.shot(sc, (mn - pad * 2) / U, (mx + pad * 2) / U, os.path.join(MDIR, f"an_tmp_p_{an}.png"),
                                label=f"{an} (image {mid + 1})", res=(480, 420), samples=32, direction=(0.75, 1.0, 0.35), lens=60))
        b["rig"].animation_data.action = None
        sc.frame_set(1)
        for o in others:
            o.hide_render = False
    S.save_grid(close, 3, os.path.join(MDIR, "animals_closeups.png"))
    print("SHEET animals_closeups.png", flush=True)
    S.save_grid(poses, 6, os.path.join(MDIR, "animals_poses.png"))
    print("SHEET animals_poses.png", flush=True)
    for b, dx in xs:
        for o in [b["rig"]] + b["socle"]:
            o.location.x -= dx - total / 2
    for o in ref:
        bpy.data.objects.remove(o)
    return ["assets/models/animals/animals_sheet.png", "assets/models/animals/animals_closeups.png",
            "assets/models/animals/animals_poses.png"]


# =========================================================================================================
def rbv(p):
    """Blender (metres) -> Roblox (studs) : x, z, -y."""
    return (p[0] / U, p[2] / U, -p[1] / U)


def num(v):
    return f"{v:.3f}".rstrip("0").rstrip(".") if abs(v) > 1e-9 else "0"


def write_finish(res):
    L = ["--!strict",
         "-- finish_animals_studio.luau : finition du kit des animaux (planche 163). Genere par tools/blender/model_animals.py.",
         "-- A lancer par le Studio Director APRES l'import (accord du createur, DEC-025), sur les modeles ranges par FinishImport.",
         "-- Par animal : MeshPart skinnee `<Modele>_Skin` (TextureID = image envoyee), socle fixe, AnimationController + Animator,",
         "-- reperes (Attachments sous une Part invisible `Markers`), aucune collision (aucun dossier Colliders).",
         "local TEXTURES: { [string]: string } = {"]
    for r in res:
        L.append(f'\t{r["b"]["model"]} = "", -- rbxassetid:// de {r["b"]["model"]}_Color.png (a remplir apres l\'envoi)')
    L.append("}")
    L.append("local MARKERS: { [string]: { [string]: Vector3 } } = {")
    for r in res:
        b = r["b"]
        sh = b["shift"]
        mk = ", ".join(f"{n} = Vector3.new({', '.join(num(c) for c in rbv(Vector(p) + sh))})" for n, p in b["spec"]["markers"].items())
        L.append(f"\t{b['model']} = {{ {mk} }},")
    L.append("}")
    L += ["",
          "local function finish(model: Model)",
          "\tlocal name = model.Name",
          "\tlocal pivot = model:GetPivot()",
          "\tfor _, d in model:GetDescendants() do",
          "\t\tif d:IsA(\"BasePart\") then",
          "\t\t\td.Anchored = true",
          "\t\t\td.CanCollide = false",
          "\t\t\td.CanTouch = false",
          "\t\t\td.CanQuery = false",
          "\t\tend",
          "\tend",
          "\tlocal skin = model:FindFirstChild(name .. \"_Skin\", true)",
          "\tif skin and skin:IsA(\"MeshPart\") then",
          "\t\tskin.Material = Enum.Material.SmoothPlastic",
          "\t\tskin.Color = Color3.new(1, 1, 1)",
          "\t\tif TEXTURES[name] and TEXTURES[name] ~= \"\" then",
          "\t\t\tskin.TextureID = TEXTURES[name]",
          "\t\tend",
          "\t\tskin.CastShadow = true",
          "\telse",
          "\t\twarn(\"[MET] \" .. name .. \" : MeshPart _Skin introuvable\")",
          "\tend",
          "\tif not model:FindFirstChildOfClass(\"AnimationController\") and not model:FindFirstChildOfClass(\"Humanoid\") then",
          "\t\tlocal ac = Instance.new(\"AnimationController\")",
          "\t\tac.Parent = model",
          "\t\tInstance.new(\"Animator\").Parent = ac",
          "\tend",
          "\tif not model:FindFirstChild(\"Markers\") then",
          "\t\tlocal m = Instance.new(\"Part\")",
          "\t\tm.Name = \"Markers\"",
          "\t\tm.Size = Vector3.new(0.2, 0.2, 0.2)",
          "\t\tm.Transparency = 1",
          "\t\tm.Anchored, m.CanCollide, m.CanTouch, m.CanQuery = true, false, false, false",
          "\t\tm.CFrame = pivot",
          "\t\tm.Parent = model",
          "\t\tfor n, p in MARKERS[name] or {} do",
          "\t\t\tlocal a = Instance.new(\"Attachment\")",
          "\t\t\ta.Name = n",
          "\t\t\ta.Position = p",
          "\t\t\ta.Parent = m",
          "\t\tend",
          "\tend",
          "\tlocal bones = 0",
          "\tfor _, d in model:GetDescendants() do",
          "\t\tif d:IsA(\"Bone\") then",
          "\t\t\tbones += 1",
          "\t\tend",
          "\tend",
          "\tprint(string.format(\"[MET] %s : os=%d, texture=%s\", name, bones, tostring(TEXTURES[name] ~= \"\")))",
          "end",
          "",
          "local n = 0",
          "for _, m in game:GetService(\"Selection\"):Get() do",
          "\tif m:IsA(\"Model\") and MARKERS[m.Name] then",
          "\t\tfinish(m)",
          "\t\tn += 1",
          "\tend",
          "end",
          "print(\"[MET] animaux finis :\", n)"]
    p = os.path.join(root, "tools", "blender", "finish_animals_studio.luau")
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")
    print("FINISH", os.path.relpath(p, root), flush=True)


def fr2(x):
    return f"{x:.2f}".replace(".", ",")


def write_fiche(res, renders, blend):
    out = [f"# Fiche d'import : kit des animaux de décor (planche 163), {TODAY}", "",
           "Statut : **généré, exporté, FBX relus** (exécuté localement dans Blender 5.3). **Rien n'est importé** dans Studio. "
           "L'envoi des modèles, des images et des animations sur le compte du créateur se fera **seulement après son « oui » "
           "pour ce lot** (DEC-025) ; l'agent Art n'importe rien.", "",
           "Décision : DEC-097 point 9 (le Creator Store gratuit n'avait rien d'utilisable ; l'Art modélise et anime). "
           "Script : `tools/blender/model_animals.py` ; fichier Blender : `" + os.path.relpath(blend, root).replace(os.sep, "/") + "` ; "
           "finition Studio : `tools/blender/finish_animals_studio.luau`.", "",
           "Style : réaliste stylisé de l'Art Bible, **proportions vraies et taille réelle** (1 stud = 0,28 m ; un avatar de "
           "5 studs = 1,40 m) ; la planche 163 sert de référence de couleurs et de poses, sans ses gros yeux de dessin animé. "
           "Aucune ressource extérieure : formes, couleurs du pelage et animations sont produites par le script.", "",
           "## Synthèse (mesurée sur les FBX relus)", "",
           "| Modèle | Animal (taille réelle) | Size Studio X × Y × Z (studs) | Triangles maillage skinné / budget | Socle (triangles, MeshParts) | Os | Influences max | Image |",
           "|---|---|---|---|---|---|---|---|"]
    for r in res:
        b, rr = r["b"], r["rr"]
        x, y, z = rr["size_studio"]
        socle = [n for n in rr["parts"] if "_Socle_" in n]
        st = sum(rr["parts"][n] for n in socle)
        out.append(f"| `{b['model']}` | {b['spec']['real']} | {fr2(x)} × {fr2(y)} × {fr2(z)} | {r['skin_t']} / {r['budget']} | "
                   f"{st} ({len(socle)}) | {rr['bones']} | {rr['max_influences']} | `assets/textures/animals/{b['model']}_Color.png` (512²) |")
    tot = sum(r["rr"]["triangles"] for r in res)
    out += ["", f"Total : {tot} triangles (maillages + socles). Une MeshPart skinnée par animal ; socle = MeshParts fixes à "
            "matière de la palette (`Rock`, `Snow`, `Bark`, `WoodLight`, `Fir`, `SnowShade`), posées par `ApplyPalette`.", "",
            "## Animations (une par fichier FBX, boucles)", "",
            "| Animation | Fichier | Durée | Images (relues) |", "|---|---|---|---|"]
    for r in res:
        for a in r["anims"]:
            out.append(f"| `{a['name']}` | `{a['file']}` | {fr2(a['seconds'])} s ({a['length']} images à 30 i/s) | {a['frames']} |")
    out += ["", "Contenu : `Idle` = respiration (tronc, cou, tête, oreilles) ; `Look` = tourner la tête d'un côté puis de "
            "l'autre ; `Ears` / `Tail` = coups d'oreilles ou de queue ; oiseaux : `Peck` (picorer à tour de rôle), `Flutter` "
            "(l'oiseau du milieu fait un petit envol en battant des ailes et se repose, les deux autres le regardent) ; "
            "chouette : `Look` (tête tournée à 95° puis à −80°), `Blink` (double clignement, paupières supérieures).",
            "Les animations ne bougent que des rotations d'os (et la hauteur du corps pour l'envol) : pas d'échelle animée "
            "(non prise en charge par Roblox).", "",
            "## Lignes FinishImport", "", "```lua"]
    for r in res:
        b, rr = r["b"], r["rr"]
        x, y, z = rr["size_studio"]
        out.append(f'FinishImport({{ name = "{b["model"]}", folder = "Animals", x = {x}, y = {y}, z = {z}, parts = {len(rr["parts"])} }})')
    out += ["```", "",
            "## Pièces et repères", ""]
    for r in res:
        b, rr = r["b"], r["rr"]
        pl = ", ".join(f"`{n}` ({t})" for n, t in rr["parts"].items())
        mk = ", ".join(f"`{n}`" for n in b["spec"]["markers"])
        out.append(f"- `{b['model']}` : {pl}. Os : {', '.join('`' + bn + '`' for bn in b['bone_names'])}. Repères : {mk}.")
    out += ["", "Collisions : **aucune** (décor traversable ; pas de dossier `Colliders`).", "",
            "## Procédure d'import (Studio Director, après le « oui » du créateur)", "",
            "1. Envoyer les 6 images `assets/textures/animals/MET_Animal_*_Color.png` (type Image) et noter les IDs dans la "
            "table `TEXTURES` de `finish_animals_studio.luau`.",
            "2. Envoyer les 6 modèles `assets/models/animals/<animal>.fbx` (type Model, un envoi chacun), insérer dans "
            "`MET_ImportStaging`, `FinishImport` (lignes ci-dessus, dossier `Animals`), puis la finition sur la sélection : "
            "TextureID, `AnimationController` + `Animator`, repères, tout ancré et sans collision.",
            "3. Animations : pour chaque animal, ouvrir l'éditeur d'animation sur le modèle, **Importer depuis un FBX** chaque "
            "fichier `anim_<animal>_<action>.fbx`, régler **Looped** et la priorité `Idle` (Action pour `Peck`, `Flutter`, "
            "`Blink`), puis **publier** sous le nom `MET_Anim_<Animal>_<Action>` sur le compte du créateur (accord requis). "
            "Le code (Lead) joue `Idle` en boucle et les autres au hasard toutes les 6 à 15 s, seulement à moins de 80 studs.",
            "4. Captures en qualité haute et basse, éclairage Realistic, à côté d'un avatar (`adaptations-roblox-realisme` §5).", "",
            "## À vérifier à l'import (non vérifié ici)", "",
            "- Le sens des os et l'échelle du squelette importé (FBX en mètres, `FBX_SCALE_UNITS` comme le reste du projet) : "
            "première fois qu'un modèle skinné du projet est importé ; vérifier sur le chamois avant les 5 autres.",
            "- La lecture d'une animation FBX par l'éditeur d'animation (os appariés par nom) ; si l'import d'animation échoue, "
            "les clés sont simples à refaire à la main dans l'éditeur (tableau ci-dessus).",
            "- La taille réelle rend les oiseaux petits (0,5 stud) : si le créateur les veut plus visibles, `Model:ScaleTo(1,5)` "
            "sur le modèle entier (os compris).", "",
            "## Planches", ""]
    for p in renders:
        out.append(f"- `{p}`")
    out += ["", "## Limites", "",
            "- Rien d'importé, aucune capture Studio ; animations vérifiées seulement dans Blender (poses clés sur la planche "
            "`animals_poses.png`).",
            "- Pelage peint (image 512² par animal, bruit de poil et motifs) : pas de poils en géométrie, pas de carte de "
            "normales (budget PS5 ; TextureID seule).",
            "- Aucun son (à proposer : cris discrets, battements d'ailes, à la charge du son et de ui-ux)."]
    p = os.path.join(root, "docs", "reports", f"import-animaux-{TODAY}.md")
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out) + "\n")
    print("FICHE", os.path.relpath(p, root), flush=True)


if __name__ == "__main__":
    res, renders, blend = main()
    write_finish(res)
    if not ONLY:
        write_fiche(res, renders, blend)
    print(f"ANIMALS_DONE models={len(res)} ok={all(r['ok'] for r in res)} tris={sum(r['rr']['triangles'] for r in res)}", flush=True)
