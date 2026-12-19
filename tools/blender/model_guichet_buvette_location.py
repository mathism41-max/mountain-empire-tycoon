# model_guichet_buvette_location.py : guichet et buvette dans le style de la location, VERSION 2 TEXTUREE (2026-12-19).
#   MET_Building_Counter_L1 : guichet niveau 1 (memes noms de modele et de pieces lues par le code)
#   MET_Place_Buvette_A     : buvette de la place (meme nom que l'actuelle)
# Version 1 (aplats de couleur) : commit bfe50ea7, memes fichiers.
# Forme : MET_Building_Rental_L1_Look1 (pignon en facade, toit a 28 degres enneige, poteaux sombres, encadrements clairs,
# socle de pierre, lanterne). Matiere (retour du createur) : les 3 textures DEJA envoyees de l'ancienne buvette
# (village_kit.TEX), teintees par SurfaceAppearance.Color (accepte dans Studio, fiche import-coffre-station-2026-12-17) :
#   wood_plank_wall -> rondins (relief modele, 1 rondin = 1 planche de l'image) ; rough_wood -> bois veine, fil dans le sens
#   de chaque planche ; rustic_stone_wall_02 -> socle. Aucune nouvelle image.
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_guichet_buvette_location.py -- <racine>
#         [--tiles=<dossier des rendus> --v1=<dossier avec guichet.fbx et buvette.fbx de la version 1>]
#   (rendus assembles par sheet_guichet_buvette_location.py)
# Sorties : assets/models/style_location/{guichet,buvette}_location.fbx (+ _parts.json),
#   assets/blender/style_location/guichet_buvette_location.blend, tools/blender/finish_guichet_buvette_location_studio.luau.
# Construction en studs, export en metres (1 stud = 0,28 m), origine au sol, facade +Y Blender = -Z Roblox.
import bpy, bmesh, sys, os, math, json, random
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
opt = lambda n: next((x.split("=", 1)[1] for x in argv if x.startswith(f"--{n}=")), None)
TILES, V1DIR = opt("tiles"), opt("v1")
CAT, DATE = "style_location", "2026-12-19"
U = V.U

S.register_keys(dict(S.BLOCK_KEYS))
KEYS = {
    "BlockIron": ("2A2D33", "SmoothPlastic", 0.55, 0.0, True, "fer lisse gris tres fonce"),
    "BlockSand": ("C4A06E", "SmoothPlastic", 0.60, 0.0, True, "brun sable"),
    "Primary": ("5A3B26", "SmoothPlastic", 0.60, 0.0, True, "porte"),
    "Secondary": ("A27A52", "SmoothPlastic", 0.60, 0.0, True, "encadrements"),
}
S.register_keys(KEYS)
K.PALETTE.update(KEYS)

# cle (ou « groupe_cle ») -> (texture de V.TEX, metres par image, teinte SurfaceAppearance.Color, couleur et matiere de repli)
ROUND = 2.33 / 11 / U            # hauteur d'un rondin (studs) : 11 planches par image de wood_plank_wall
SURF = {
    "WoodDark": ("WoodDark", 2.33, "FFFFFF", "6B4528", "WoodPlanks"),
    "BlockDark": ("WoodDark", 2.33, "FFFFFF", "6B4528", "WoodPlanks"),
    "WoodLight": ("WoodLight", 1.3, "FFFFFF", "8A5A34", "Wood"),
    "Timber": ("WoodLight", 1.3, "8E7C72", "4A3020", "Wood"),
    "BlockTimber": ("WoodLight", 1.3, "8E7C72", "4A3020", "Wood"),
    "Sign_WoodLight": ("WoodLight", 1.3, "A68C78", "5A3B26", "Wood"),
    "Sign_BlockLight": ("WoodLight", 1.3, "A68C78", "5A3B26", "Wood"),
    "Stone": ("Stone", 1.2, "FFFFFF", "8C8C88", "Cobblestone"),
}
GRAIN_U = {"WoodDark"}           # fil de wood_plank_wall le long de U, de rough_wood le long de V
TP = math.tan(R(28.0))           # pente de la location


def surf_of(oname):
    tail = oname.split(".")[0].rsplit("_", 2)
    return SURF.get("_".join(tail[-2:])) or SURF.get(tail[-1])


# =========================================================================================================== geometrie texturee
class TAsset(V.VAsset):
    """VAsset + calques : `lock` (UV et sens deja poses), `ou`/`ov` (decalage d'UV propre a chaque piece de bois)."""

    def __init__(self, name):
        super().__init__(name)
        self.rnd = random.Random(1219)

    def bm(self, key):
        k = key if not self.group else f"{self.group}_{key}"
        new = k not in self.bms
        b = super().bm(key)
        if new:
            b.loops.layers.uv.verify()
            for n in ("lock", "ou", "ov"):
                b.faces.layers.float.new(n)
        return b

    def tag(self, key, verts, g):
        b = self.bm(key)
        super().tag(key, verts, g)
        lu, lv, lk = (b.faces.layers.float[n] for n in ("ou", "ov", "lock"))
        # rondins et bardage : decalage le long du fil seulement (les joints restent a la hauteur des rondins)
        o = (self.rnd.random(), 0.0 if key in ("WoodDark", "BlockDark") else self.rnd.random())
        for f in {f for v in verts if v.is_valid for f in v.link_faces}:
            if f[lk] == 0.0 and f[lu] == 0.0:
                f[lu], f[lv] = o[0] + 0.001, o[1]

    def turn(self, key, p0, axis, rings, seg, smooth=True, tile=1.3, phase=0.0, caps=3):
        """Piece tournee : anneaux (distance le long de l'axe, rayon) depuis p0 ; fil du bois le long de l'axe.
        caps : 1 = debut ferme, 2 = fin fermee (bouts caches laisses ouverts pour economiser)."""
        b = self.bm(key)
        uvl, lk = b.loops.layers.uv.verify(), b.faces.layers.float["lock"]
        p0, ax = Vector(p0), Vector(axis).normalized()
        e1 = ax.cross(Vector((0, 1, 0)) if abs(ax.y) < 0.9 else Vector((1, 0, 0))).normalized()
        e2 = ax.cross(e1)
        ou, ov, tl = self.rnd.random(), self.rnd.random(), tile / U
        rm = max(r for _, r in rings)
        ang = [2 * math.pi * (i + phase) / seg for i in range(seg)]
        loops = [[b.verts.new(p0 + ax * d + (e1 * math.cos(t) + e2 * math.sin(t)) * r) for t in ang] for d, r in rings]
        s, c = 0.0, 2 * math.pi * rm / seg / tl
        for j in range(len(rings) - 1):
            ds = math.hypot(rings[j + 1][0] - rings[j][0], rings[j + 1][1] - rings[j][1])
            for i in range(seg):
                n = (i + 1) % seg
                f = b.faces.new((loops[j][i], loops[j][n], loops[j + 1][n], loops[j + 1][i]))
                f.smooth, f[lk] = smooth, 1.0
                for lp, (cu, cv) in zip(f.loops, ((i, s), (i + 1, s), (i + 1, s + ds), (i, s + ds))):
                    lp[uvl].uv = (ou + cu * c, ov + cv / tl)
            s += ds
        for ring in ([list(reversed(loops[0]))] if caps & 1 else []) + ([loops[-1]] if caps & 2 else []):
            f = b.faces.new(ring)
            f[lk] = 1.0
            for lp in f.loops:
                q = lp.vert.co - p0
                lp[uvl].uv = (ou + q.dot(e1) / tl, ov + q.dot(e2) / tl)

    def logs(self, key, face, plane, span, z0, z1, bulge=0.2, holes=(), fine=True):
        """Rondins horizontaux en relief sur un mur. span(z) -> (s0, s1) ; joints a k * ROUND, comme l'image.
        holes = [(s0, s1, k0, k1)] : rondins k0..k1-1 interrompus. L'image est calee : 1 planche = 1 rondin."""
        b = self.bm(key)
        uvl, lk = b.loops.layers.uv.verify(), b.faces.layers.float["lock"]
        T = 2.33 / U
        out = V.wp(face, 0, 0, 1, 0) - V.wp(face, 0, 0, 0, 0)
        for k in range(int(z0 / ROUND), int(math.ceil(z1 / ROUND))):
            zc = (k + 0.5) * ROUND
            zs = [zc + t * ROUND / 2 for t in ((-1.0, -0.8, 0.0, 0.8, 1.0) if fine else (-1.0, -0.72, 0.72, 1.0))]
            zs = [z for z in zs if z0 < z < z1]
            zs = ([z0] if k * ROUND <= z0 else []) + zs + ([z1] if (k + 1) * ROUND >= z1 else [])
            cuts = [None]
            for h in holes:
                if h[2] <= k < h[3]:
                    cuts = [(None, h[0]), (h[1], None)]
            ou = self.rnd.random()
            for cut in cuts:
                rows = []
                for z in zs:
                    s0, s1 = span(z)
                    if cut:
                        s0, s1 = (s0 if cut[0] is None else cut[0]), (s1 if cut[1] is None else cut[1])
                    t = (z - zc) / (ROUND / 2)
                    p = bulge * math.sqrt(max(0.0, 1 - 0.96 * t * t))
                    rows.append([(b.verts.new(V.wp(face, plane, s, p, z)), s) for s in (s0, s1)] + [z])
                for r0, r1 in zip(rows[:-1], rows[1:]):
                    quad = [(r0[0], r0[2]), (r0[1], r0[2]), (r1[1], r1[2]), (r1[0], r1[2])]
                    f = b.faces.new([q[0][0] for q in quad])
                    f.normal_update()
                    if f.normal.dot(out) < 0:
                        f.normal_flip()
                    f.smooth, f[lk] = True, 1.0
                    at = {q[0][0]: (q[0][1], q[1]) for q in quad}
                    for lp in f.loops:
                        s, z = at[lp.vert]
                        lp[uvl].uv = (ou + s / T, z / ROUND / 11)

    def sheet(self, key, stations):
        """Volume lisse : sections fermees (meme nombre de points) reliees, bouts fermes. Neige des toits."""
        b = self.bm(key)
        rs = [[b.verts.new(Vector(p)) for p in st] for st in stations]
        n = len(rs[0])
        for a0, a1 in zip(rs[:-1], rs[1:]):
            for i in range(n):
                j = (i + 1) % n
                b.faces.new((a0[i], a1[i], a1[j], a0[j])).smooth = True
        b.faces.new(rs[0]).smooth = True
        b.faces.new(list(reversed(rs[-1]))).smooth = True


def build(a, coll):
    """Comme village_kit.build_objects, avec teinte et echelle par cle, decalage par piece et UV verrouillees."""
    objs = []
    for key in sorted(a.bms):
        b = a.bms[key]
        lk, lu, lv, gx, gy, gz = (b.faces.layers.float[n] for n in ("lock", "ou", "ov", "gx", "gy", "gz"))
        if any(v.co.z < -1e-4 for v in b.verts):
            bmesh.ops.bisect_plane(b, geom=list(b.verts) + list(b.edges) + list(b.faces), dist=1e-5, plane_co=(0, 0, 0),
                                   plane_no=(0, 0, 1), clear_inner=True)
        for locked in (False, True):                                                      # jamais de soudure entre rondins et boites
            sel = [f for f in b.faces if (f[lk] != 0.0) == locked]
            if sel:
                bmesh.ops.remove_doubles(b, verts=list({v for f in sel for v in f.verts}), dist=1e-5)
        bmesh.ops.recalc_face_normals(b, faces=[f for f in b.faces if f[lk] == 0.0])
        b.normal_update()
        under = [f for f in b.faces if f.normal.z < -0.99 and max(v.co.z for v in f.verts) < 1e-4]
        bmesh.ops.delete(b, geom=under, context="FACES")                                  # faces posees au sol : invisibles
        for e in b.edges:
            lf = e.link_faces
            e.smooth = len(lf) == 2 and lf[0].smooth and lf[1].smooth and lf[0].normal.angle(lf[1].normal, 0.0) < R(55)
        sf = surf_of("x_" + key)
        tile = sf[1] if sf else 2.0
        uv = b.loops.layers.uv.verify()
        for f in b.faces:
            if f[lk] != 0.0:
                continue
            n, g, o = f.normal, Vector((f[gx], f[gy], f[gz])), (f[lu], f[lv])
            t = None
            if sf and sf[0] != "Stone" and g.length > 0.5:
                t = g - n * n.dot(g)
                t = t.normalized() if t.length > 0.35 else None
            for lp in f.loops:
                c = lp.vert.co
                if t is None:
                    ax = max(range(3), key=lambda i: abs(n[i]))
                    p = (c.y, c.z) if ax == 0 else (c.x, c.z) if ax == 1 else (c.x, c.y)
                else:
                    bt = n.cross(t)
                    bt = -bt if bt.z < -0.01 else bt
                    s, r = c.dot(t), c.dot(bt)
                    p = (s, r) if sf[0] in GRAIN_U else (r, s)
                lp[uv].uv = (p[0] / tile + o[0], p[1] / tile + o[1])
        oname = f"{a.name}_{key}"
        me = bpy.data.meshes.new(oname)
        bmesh.ops.triangulate(b, faces=b.faces)
        b.to_mesh(me)
        me.materials.append(preview_mat(oname))
        ob = bpy.data.objects.new(oname, me)
        coll.objects.link(ob)
        objs.append(ob)
    return objs


_MAT = {}


def preview_mat(oname):
    """Meme calcul que SurfaceAppearance : ColorMap x Color, normale, rugosite. Sinon couleur unie de la palette."""
    sf = surf_of(oname)
    if sf is None:
        return K.material(oname.split(".")[0].rsplit("_", 1)[-1])
    mk = (sf[0], sf[2])
    if mk not in _MAT:
        m = V.make_pbr(root, sf[0])
        m.name = f"M_{sf[0]}_{sf[2]}"
        nt = m.node_tree
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        src = bsdf.inputs["Base Color"].links[0].from_socket
        mul = nt.nodes.new("ShaderNodeVectorMath")
        mul.operation = "MULTIPLY"
        mul.inputs[1].default_value = K.hex_rgb(sf[2])
        nt.links.new(src, mul.inputs[0])
        nt.links.new(mul.outputs[0], bsdf.inputs["Base Color"])
        _MAT[mk] = m
    return _MAT[mk]


def make(name, builder, parent):
    coll = bpy.data.collections.new(name)
    parent.children.link(coll)
    a = TAsset(name)
    info = builder(a)
    for b in a.bms.values():
        for v in b.verts:
            v.co = v.co * U
    objs = build(a, coll)
    return dict(name=name, objs=objs, info=info, tris=sum(K.tri_count(o) for o in objs))


# =========================================================================================================== pieces communes
def gable_roof(a, T, W, half, ov, wt, y0, y1, slab, snow, rake_h, rake_t, gables):
    """Toit a deux pans (faitage le long de Y) : voliges, planches de rive, pignons en rondins, neige a bords arrondis."""
    e = half + ov
    ridge = wt + TP * half

    def un(x):
        return ridge - TP * abs(x)
    for s in (-1, 1):
        vs = a.prism_y(W, [(0, ridge), (s * e, un(e)), (s * e, un(e) + slab), (0, ridge + slab)], y0, y1)
        a.tag(W, vs, Vector((0, 1, 0)))
    lo, hi, r = -0.16, rake_h - 0.16, e + 0.04
    for ya, yb in ((y0 - rake_t, y0), (y1, y1 + rake_t)):
        for s in (-1, 1):
            vs = a.prism_y(T, [(0, ridge + lo), (s * r, un(r) + lo), (s * r, un(r) + hi), (0, ridge + hi)], ya, yb)
            a.tag(T, vs, Vector((s * 1.0, 0, -TP)).normalized())
    for face, plane in gables:
        back = plane - 0.2 if face == "F" else plane + 0.2
        vs = a.prism_y(W, [(-half, wt - 0.02), (half, wt - 0.02), (0, ridge + 0.02)], min(plane, back), max(plane, back))
        a.tag(W, vs, Vector((1, 0, 0)))
        a.logs(W, face, plane, lambda z: (-(ridge + 0.1 - z) / TP, (ridge + 0.1 - z) / TP), wt - 0.1, ridge + 0.05, bulge=0.16, fine=face == "F")
    # neige : section (x, epaisseur) ronde aux egouts, bouts ronds, epaisseur et bord legerement irreguliers
    rnd = a.rnd
    ends = ((0.10, 0.10), (0.0, 0.45), (0.05, 0.8), (0.28, 1.0))                          # (retrait, epaisseur) a chaque bout
    ya, yb = y0 - rake_t, y1 + rake_t
    L = yb - ya
    st = [(ya + d, k, False) for d, k in ends] + [(ya + L * t, rnd.uniform(0.92, 1.0), True) for t in (0.3, 0.5, 0.7)]
    st += [(yb - d, k, False) for d, k in reversed(ends)]
    secs = []
    for y, k, mid in st:
        sec, h = [], snow * k
        for s in (-1, 1):
            w = e - 0.08 + (rnd.uniform(-0.07, 0.0) if mid else -0.03)
            pts = [(w - 0.02, -0.1), (w + 0.07, 0.12 * h), (w + 0.1, 0.42 * h), (w + 0.03, 0.75 * h), (w - 0.14, 0.95 * h), (w - 0.5, h),
                   (w * 0.5, h * (rnd.uniform(0.94, 1.0) if mid else 1.0)), (0.5, h)]
            sec.append([(s * x, y, un(x) + slab + z) for x, z in pts])
        top = [(0.0, y, ridge + slab + h + (0.06 if k > 0.5 else 0.0))]
        secs.append(sec[0] + top + list(reversed(sec[1])) + [(0.0, y, ridge + slab - 0.1)])
    a.sheet("Snow", secs)
    return un, ridge


def cage_lantern(a, x, y, z, light, iron):
    """Lanterne a barreaux pendue a une potence (face +Y du poteau, y = face). Renvoie le centre de la flamme."""
    yc, s = y + 0.62, 0.92
    a.beam(iron, (x, y - 0.03, z + 1.75), (x, yc + 0.12, z + 1.75), 0.11, 0.13)
    a.beam(iron, (x, y, z + 1.2), (x, yc - 0.12, z + 1.7), 0.08, 0.08)
    a.bx(iron, (x - 0.14, y - 0.02, z + 0.95), (x + 0.14, y + 0.07, z + 1.95))
    a.box(iron, (0.74 * s, 0.74 * s, 0.12 * s), (x, yc, z + 0.06 * s))
    a.box(light, (0.44 * s, 0.44 * s, 0.76 * s), (x, yc, z + 0.5 * s))
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box(iron, (0.09 * s, 0.09 * s, 0.84 * s), (x + sx * 0.28 * s, yc + sy * 0.28 * s, z + 0.5 * s))
    for wx, wy, wz in ((0.49, 0.49, 0.05), (0.06, 0.49, 0.8), (0.49, 0.06, 0.8)):         # barreaux en croix sur les 4 vitres
        a.box(iron, (wx * s, wy * s, wz * s), (x, yc, z + 0.5 * s))
    a.turn(iron, (x, yc, z + 0.9 * s), (0, 0, 1), [(0, 0.56 * s), (0.08, 0.56 * s), (0.42, 0.14 * s), (0.75, 0.05)], 4, smooth=False,
           phase=0.5)
    return (x, yc, z + 0.5 * s)


def stones(a, face, plane, s0, s1, depth, h):
    """Rang de moellons irreguliers le long d'une face (relief + texture), devant un noyau plein."""
    s, b = s0, a.bm("Stone")
    inner = V.wp(face, 0, 0, 0, 0) - V.wp(face, 0, 0, 1, 0)
    while s < s1 - 0.05:
        w = a.rnd.uniform(0.9, 2.1)
        if s1 - s - w < 0.6:
            w = s1 - s
        seen = set(b.faces)
        V.fbox(a, "Stone", face, plane, s + 0.02, s + w - 0.02, -depth, a.rnd.uniform(-0.05, 0.04), 0, h - a.rnd.uniform(0.0, 0.07))
        new = [f for f in b.faces if f not in seen]
        for f in new:
            f.normal_update()
        ctr = sum((f.calc_center_median() for f in new), Vector()) / len(new)
        bmesh.ops.delete(b, geom=[f for f in new if (f.calc_center_median() - ctr).normalized().dot(inner) > 0.9], context="FACES_ONLY")
        s += w


def mug(a, x, y, z, r=0.24, h=0.46):
    a.turn("White", (x, y, z), (0, 0, 1), [(0, r * 0.86), (h, r)], 8, caps=2)
    a.box("White", (0.06, 0.2, 0.24), (x, y + r + 0.07, z + h * 0.52))


def bottle(a, x, y, z):
    a.turn("GlassDark", (x, y, z), (0, 0, 1), [(0, 0.2), (0.62, 0.2), (0.82, 0.08), (1.12, 0.08)], 6, caps=2)


# =========================================================================================================== guichet
def b_counter(a):
    T, W, L, I = "BlockTimber", "BlockDark", "WoodLight", "Iron"
    WT, XO, FL, YF, YB = 7.2, 4.25, 0.2, 1.25, -4.2
    # socle : moellons devant et sur les cotes, arriere ouvert
    for s in (-1, 1):
        a.bx("Stone", (min(s * 3.85, s * 4.36), YB - 0.2, 0), (max(s * 3.85, s * 4.36), YF + 0.2, 0.43))
        stones(a, "R" if s > 0 else "L", 4.42 * s, YB - 0.25, YF + 0.3, 0.5, 0.5)
    a.bx("Stone", (-3.85, 0.95, 0), (3.85, YF + 0.2, 0.43))
    stones(a, "F", YF + 0.27, -4.45, 4.45, 0.5, 0.5)
    for i in range(6):                                                                    # plancher : lames
        y0 = YB - 0.1 + i * 0.86
        a.bx(T, (-3.9, y0, 0), (3.9, y0 + 0.83, FL), grain=(1, 0, 0))
    # poteaux et sablieres chanfreines
    for s in (-1, 1):
        x0, x1 = sorted((s * 3.6, s * 4.35))
        a.bx(T, (x0, 0.65, FL - 0.05), (x1, 1.4, WT), bevel=0.07)
        a.bx(T, (x0, YB - 0.15, FL - 0.05), (x1, YB + 0.6, WT), bevel=0.07)
    a.bx(T, (-4.4, 0.75, WT - 0.7), (4.4, 1.5, WT), bevel=0.07)
    a.bx(T, (-4.4, YB - 0.2, WT - 0.4), (4.4, YB + 0.5, WT), bevel=0.07)
    # cotes en rondins : la crete reste a x = 4,25 (calendrier du secret pose sur la paroi +X)
    y0, y1, xf = YB + 0.5, 0.75, XO - 0.2
    hy0, hy1, k0, k1 = -2.7, -0.9, 5, 7
    hz0, hz1 = k0 * ROUND, k1 * ROUND
    a.bx(W, (xf - 0.14, y0, 0.3), (xf, y1, WT + 0.2), grain=(0, 1, 0))
    a.logs(W, "R", xf, lambda z: (y0, y1), 0.4, WT + 0.05)
    for (ya, yb, za, zb) in ((y0, y1, 0.3, hz0), (y0, y1, hz1, WT + 0.2), (y0, hy0, hz0, hz1), (hy1, y1, hz0, hz1)):
        a.bx(W, (-xf, ya, za), (-xf + 0.14, yb, zb), grain=(0, 1, 0))
    a.logs(W, "L", -xf, lambda z: (y0, y1), 0.4, WT + 0.05, holes=[(hy0, hy1, k0, k1)])
    xa, xb = -XO - 0.08, -xf + 0.2
    for (ya, yb, za, zb) in ((hy0 - 0.25, hy0 + 0.02, hz0, hz1), (hy1 - 0.02, hy1 + 0.25, hz0, hz1),
                             (hy0 - 0.25, hy1 + 0.25, hz1 - 0.02, hz1 + 0.25), (hy0 - 0.3, hy1 + 0.3, hz0 - 0.25, hz0 + 0.02)):
        a.bx(L, (xa, ya, za), (xb, yb, zb))
    # comptoir : rondins sous le plateau, plateau en 2 planches (dessus 2,85, inchange), encadrement de la baie, sans vitre
    a.bx(W, (-3.65, 0.95, 0.3), (3.65, YF + 0.08, 2.5), grain=(1, 0, 0))
    a.logs(W, "F", YF + 0.08, lambda z: (-3.62, 3.62), 0.4, 2.5)
    a.bx(L, (-3.95, 0.1, 2.47), (3.95, 0.88, 2.85), bevel=0.05)
    a.bx(L, (-3.95, 0.9, 2.45), (3.95, 1.7, 2.85), bevel=0.06)
    a.bx(L, (-3.6, 0.3, 1.4), (3.6, 0.96, 1.5))
    for s in (-1, 1):
        x0, x1 = sorted((s * 3.4, s * 3.64))
        a.bx(L, (x0, 1.0, 2.84), (x1, 1.6, WT - 0.72), bevel=0.04)
    a.bx(L, (-3.64, 1.0, WT - 1.04), (3.64, 1.62, WT - 0.69), bevel=0.04)
    gable_roof(a, T, W, XO, 0.6, WT, YB - 0.3, 2.1, 0.36, 0.42, 0.56, 0.2, [("F", 1.15), ("B", YB + 0.1)])
    # enseigne VIERGE : planche veinee sombre (texte creme du jeu lisible), cadre clair
    sz0, sz1 = WT + 0.2, WT + 1.12
    a.group = "Sign"
    a.bx("BlockLight", (-1.97, YF, sz0), (1.97, YF + 0.3, sz1), grain=(1, 0, 0))
    a.group = None
    for (x0, x1, z0, z1) in ((-2.07, 2.07, sz0 - 0.09, sz0 + 0.02), (-2.07, 2.07, sz1 - 0.02, sz1 + 0.08),
                             (-2.07, -1.95, sz0, sz1), (1.95, 2.07, sz0, sz1)):
        a.bx(L, (x0, YF, z0), (x1, YF + 0.35, z1))
    lamp = cage_lantern(a, -3.95, 1.4, 5.05, "Light", I)
    for c, sz in (((4.5, -3.0, 0), (0.39, 1.0, 0.75)), ((-4.5, -1.6, 0), (0.39, 1.3, 0.8))):
        a.ico("Snow", 1.0, c, scale=sz, sub=2)
    V.anchor(a, (-4.89, -4.7, 0.0), (4.89, 4.7, 10.34))                                   # meme boite que la version 1
    cols = V.Cols()                                                                       # identiques a l'actuel
    cols.add("Desk", (-XO, 0.1, 0), (XO, 1.6, 2.85))
    cols.add("SideL", (-XO, -4.2, 0), (-XO + 0.3, 1.3, 7.6))
    cols.add("SideR", (XO - 0.3, -4.2, 0), (XO, 1.3, 7.6))
    markers = {
        "Staff": ((0, -2.375, 0.2), (0, 1, 0)),
        "TicketSlot": ((0, 1.3, 3.2), (0, 1, 0)),
        "Sign": ((0, YF + 0.3, WT + 0.66), (0, 1, 0)),
        "Calendar": ((XO + 0.03, 0, 4.0), (1, 0, 0)),
        "Lamp": (lamp, None),
    }
    return dict(cols=cols, markers=markers)


# =========================================================================================================== buvette
def b_buvette(a):
    T, W, L, I = "Timber", "WoodDark", "WoodLight", "Iron"
    X0, X1, YF, YK, WT = -6.6, 6.6, 3.5, -4.5, 8.9
    cols = V.Cols()
    # socle de moellons, plancher, poteaux, sablieres
    a.bx("Stone", (X0 - 0.55, YK - 0.55, 0), (X1 + 0.55, YF + 0.95, 0.36))
    stones(a, "F", YF + 1.02, X0 - 0.65, X1 + 0.65, 0.5, 0.42)
    stones(a, "L", X0 - 0.62, YK - 0.6, YF + 0.95, 0.5, 0.42)
    stones(a, "B", YK - 0.62, X0 - 0.6, X1 + 0.6, 0.5, 0.42)
    a.bx(L, (X0 + 0.2, YK + 0.1, 0.35), (X1 - 0.2, YF + 0.2, 0.5), grain=(1, 0, 0))
    for x in (X0, X1):
        for y in (YK, YF):
            a.bx(T, (x - 0.5, y - 0.5, 0.35), (x + 0.5, y + 0.5, WT), bevel=0.1)
    a.bx(T, (X0 - 0.55, YF - 0.1, WT - 0.7), (X1 + 0.55, YF + 0.55, WT), bevel=0.08)
    a.bx(T, (X0 - 0.55, YK - 0.55, WT - 0.7), (X1 + 0.55, YK + 0.1, WT))
    a.bx(T, (X0 - 0.3, YK, WT - 0.65), (X0 + 0.3, YF, WT + 0.1))
    # murs de rondins : dos (dehors et dedans), cote droit, muret gauche ; tablette laterale
    inx, iny = (X0 + 0.45, X1 - 0.2), (YK + 0.4, YF - 0.4)
    a.bx(W, (X0, YK - 0.1, 0.3), (X1, YK + 0.08, WT), grain=(1, 0, 0))
    a.logs(W, "B", YK - 0.1, lambda z: (X0 + 0.4, X1 - 0.4), 0.3, WT - 0.5, bulge=0.22, fine=False)
    a.logs(W, "F", YK + 0.08, lambda z: inx, 3.3, WT, bulge=0.16, fine=False)
    a.bx(W, (X1 - 0.05, YK, 0.3), (X1 + 0.1, YF, WT + 0.15), grain=(0, 1, 0))
    a.logs(W, "R", X1 + 0.1, lambda z: iny, 0.3, WT + 0.05, bulge=0.2, fine=False)
    a.logs(W, "L", X1 - 0.05, lambda z: iny, 3.3, WT + 0.05, bulge=0.16, fine=False)
    a.bx(W, (X0 - 0.06, YK, 0.3), (X0 + 0.15, YF, 3.6), grain=(0, 1, 0))
    a.logs(W, "L", X0 - 0.06, lambda z: iny, 0.3, 3.6, bulge=0.22)
    a.bx(L, (X0 - 0.85, YK + 0.5, 3.55), (X0 - 0.24, YF - 0.5, 3.93), bevel=0.05)
    a.bx(L, (X0 - 0.22, YK + 0.5, 3.56), (X0 + 0.4, YF - 0.5, 3.95))
    # comptoir : rondins, plateau en 3 planches, encadrement de la baie
    a.bx(W, (X0 + 0.45, YF + 0.1, 0.3), (X1 - 0.45, YF + 0.66, 3.6), grain=(1, 0, 0))
    a.logs(W, "F", YF + 0.66, lambda z: (X0 + 0.46, X1 - 0.46), 0.38, 3.58, bulge=0.26)
    for (y0, y1, dz) in ((YF - 0.2, YF + 0.35, 0.0), (YF + 0.37, YF + 0.92, 0.02), (YF + 0.94, YF + 1.5, 0.0)):
        a.bx(L, (X0 + 0.3, y0, 3.55), (X1 - 0.3, y1, 3.95 - dz), bevel=0.05)
    for s in (-1, 1):
        x0, x1 = sorted((s * 5.74, s * 6.12))
        a.bx(L, (x0, YF - 0.05, 3.94), (x1, YF + 0.65, WT - 0.72), bevel=0.05)
    a.bx(L, (-6.12, YF - 0.05, WT - 1.08), (6.12, YF + 0.67, WT - 0.69), bevel=0.05)
    # fond : meuble, plan de travail, 2 etageres sur equerres, bouteilles, tasses, marmite, conduit
    a.bx(W, (X0 + 0.4, YK + 0.15, 0.45), (X1 - 0.4, YK + 1.6, 3.2), grain=(1, 0, 0))
    a.bx(L, (X0 + 0.3, YK + 0.15, 3.18), (X1 - 0.25, YK + 1.8, 3.5))
    for z in (4.75, 6.55):
        a.bx(L, (X0 + 0.5, YK + 0.15, z), (2.7, YK + 1.25, z + 0.22))
        for x in (-5.6, -1.7, 2.2):
            a.beam(I, (x, YK + 0.2, z - 0.5), (x, YK + 0.95, z - 0.02), 0.09, 0.09)
        for i in range(6):
            x = -5.3 + i * 1.45 + a.rnd.uniform(-0.12, 0.12)
            if z < 5:
                mug(a, x, YK + 0.72, z + 0.22)
            else:
                bottle(a, x, YK + 0.75, z + 0.22)
    a.turn(I, (3.6, YK + 1.0, 3.48), (0, 0, 1), [(0, 0.5), (0.25, 0.62), (1.2, 0.62), (1.35, 0.5), (1.75, 0.12), (1.95, 0.12)], 10, caps=2)
    px, py = 4.6, YK + 0.9
    a.turn(I, (px, py, 3.48), (0, 0, 1), [(0, 0.32), (14.2 - 3.48, 0.32)], 10, caps=0)
    a.turn(I, (px, py, 14.18), (0, 0, 1), [(0, 0.56), (0.06, 0.56), (0.45, 0.1)], 10)
    for x in (-3.4, -2.75, 2.4):
        mug(a, x, YF + 0.62, 3.93, r=0.26, h=0.48)
    # toit, pignons, enseigne, guirlande pendue le long des rives
    ya, yb = YK - 1.0, YF + 1.2
    un, ridge = gable_roof(a, T, W, X1, 0.9, WT, ya, yb, 0.5, 0.5, 0.7, 0.28, [("F", YF + 0.12), ("B", YK - 0.05)])
    sz0, sz1 = WT + 0.34, WT + 1.76
    a.group = "Sign"
    a.bx(L, (-2.9, YF + 0.28, sz0), (2.9, YF + 0.62, sz1), grain=(1, 0, 0))
    a.group = None
    for (x0, x1, z0, z1) in ((-3.04, 3.04, sz0 - 0.13, sz0 + 0.02), (-3.04, 3.04, sz1 - 0.02, sz1 + 0.12),
                             (-3.04, -2.88, sz0, sz1), (2.88, 3.04, sz0, sz1)):
        a.bx(L, (x0, YF + 0.28, z0), (x1, YF + 0.69, z1))
    gy = yb + 0.28 + 0.1
    for s in (-1, 1):
        pts = []
        for i in range(13):                                                               # 4 festons par cote
            x = 0.12 + i * 7.2 / 12
            pts.append(Vector((s * x, gy, un(x) + 0.1 - 0.28 * math.sin(math.pi * (i % 3) / 3))))
        for p, q in zip(pts[:-1], pts[1:]):
            a.turn(I, p, q - p, [(0, 0.035), ((q - p).length, 0.035)], 3, caps=0)
        a.group = "Garland"
        for i, p in enumerate(pts):
            if i % 3:
                a.turn("Light", p + Vector((0, 0.02, 0.02)), (0, 0, -1), [(0, 0.07), (0.2, 0.17), (0.34, 0.14), (0.43, 0.05)], 6, caps=2)
        a.group = None
    l2 = cage_lantern(a, X1, YF + 0.5, 5.75, "Glass", I)
    l1 = cage_lantern(a, X0, YF + 0.5, 5.75, "Glass", I)
    # remise : rondins, poteaux, porte a lames, appentis enneige sous le debord du grand toit
    S0, S1, SY0, SY1 = X1 + 0.3, X1 + 4.6, YK - 0.2, YK + 5.2
    p = math.tan(R(15.0))

    def su(x):
        return 6.9 - p * (x - S0)
    a.bx("Stone", (S0, SY0 - 0.05, 0), (S1 + 0.05, SY1 + 0.05, 0.36))
    stones(a, "F", SY1 + 0.14, S0, S1 + 0.15, 0.4, 0.42)
    stones(a, "R", S1 + 0.14, SY0 - 0.1, SY1 + 0.1, 0.4, 0.42)
    stones(a, "B", SY0 - 0.14, S0, S1 + 0.1, 0.4, 0.42)
    vs = a.prism_y(W, [(S0, 0.3), (S1 - 0.15, 0.3), (S1 - 0.15, su(S1) + 0.02), (S0, su(S0) + 0.02)], SY0 + 0.15, SY1 - 0.15)
    a.tag(W, vs, Vector((1, 0, 0)))
    slope = lambda z: (S0, min(S1 - 0.1, S0 + max(0.05, (6.95 - z) / p)))
    a.logs(W, "F", SY1 - 0.15, slope, 0.3, su(S0), bulge=0.18)
    a.logs(W, "B", SY0 + 0.15, slope, 0.3, su(S0), bulge=0.18, fine=False)
    a.logs(W, "R", S1 - 0.15, lambda z: (SY0 + 0.1, SY1 - 0.1), 0.3, su(S1) + 0.05, bulge=0.18)
    for y in (SY0, SY1):
        a.bx(T, (S1 - 0.45, y - 0.2, 0.35), (S1 + 0.1, y + 0.2, su(S1)))
    for i in range(4):
        a.bx(T, (S0 + 0.95 + i * 0.525, SY1 - 0.1, 0.4), (S0 + 1.46 + i * 0.525, SY1 + 0.12, 5.0), grain=(0, 0, 1))
    for z in (1.2, 4.0):
        a.bx(I, (S0 + 1.0, SY1 + 0.1, z), (S0 + 2.3, SY1 + 0.17, z + 0.16))
    for (x0, x1, z0, z1) in ((0.65, 0.96, 0.4, 5.3), (3.04, 3.35, 0.4, 5.3), (0.65, 3.35, 4.99, 5.3)):
        a.bx(L, (S0 + x0, SY1 - 0.1, z0), (S0 + x1, SY1 + 0.25, z1))
    a.bx(I, (S0 + 2.65, SY1 + 0.1, 2.5), (S0 + 2.82, SY1 + 0.3, 3.1))
    r0, r1 = S0 + 0.2, S1 + 0.6
    ya, yb = SY0 - 0.5, SY1 + 0.6
    vs = a.prism_y(W, [(r0, su(r0)), (r1, su(r1)), (r1, su(r1) + 0.35), (r0, su(r0) + 0.35)], ya, yb)
    a.tag(W, vs, Vector((0, 1, 0)))
    for y in (ya - 0.18, yb):
        vs = a.prism_y(T, [(r0, su(r0) - 0.12), (r1 + 0.04, su(r1) - 0.12), (r1 + 0.04, su(r1) + 0.38), (r0, su(r0) + 0.38)], y, y + 0.18)
        a.tag(T, vs, Vector((1, 0, -p)).normalized())
    secs = []
    for y, k in ((ya - 0.1, 0.1), (ya - 0.18, 0.5), (ya - 0.1, 0.85), (ya + 0.2, 1.0), (ya + 2.2, 0.93), (ya + 4.2, 1.0), (yb - 0.2, 1.0),
                 (yb + 0.1, 0.85), (yb + 0.18, 0.5), (yb + 0.1, 0.1)):
        h = 0.46 * k
        secs.append([(x, y, su(x) + 0.35 + z) for x, z in ((r0, -0.1), (r0, h), (r0 + 2.0, h), (r1 - 0.5, h), (r1 - 0.15, 0.93 * h),
                                                          (r1 + 0.02, 0.7 * h), (r1 + 0.08, 0.35 * h), (r1 + 0.02, -0.05))])
    a.sheet("Snow", secs)
    # 4 tabourets ronds a pieds inclines et 2 tonneaux, aux places de l'actuelle
    for k, x in enumerate((-4.2, -1.4, 1.4, 4.2)):
        y = YF + 2.6
        a.turn(L, (x, y, 2.5), (0, 0, 1), [(0, 0.58), (0.18, 0.63), (0.26, 0.56)], 11)
        legs = []
        for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            p0, p1 = Vector((x + dx * 0.52, y + dy * 0.52, -0.03)), Vector((x + dx * 0.3, y + dy * 0.3, 2.46))
            a.turn(T, p0, p1 - p0, [(0, 0.1), ((p1 - p0).length, 0.12)], 4, smooth=False, phase=0.5, caps=0)
            legs.append(p0.lerp(p1, 0.38))
        for i in range(4):
            p0, p1 = legs[i], legs[(i + 1) % 4]
            a.turn(T, p0, p1 - p0, [(0, 0.055), ((p1 - p0).length, 0.055)], 3, caps=0)
        cols.add(f"Stool_{k + 1}", (x - 0.65, y - 0.65, 0), (x + 0.65, y + 0.65, 2.8))
    for (x, y, r, h) in ((X0 - 2.0, YF + 0.6, 1.0, 3.1), (X0 - 2.2, YF - 2.0, 0.9, 2.7)):
        a.turn(L, (x, y, 0), (0, 0, 1), [(0, r * 0.8), (h * 0.25, r * 0.95), (h * 0.5, r), (h * 0.75, r * 0.95), (h, r * 0.8)], 12, smooth=False, caps=2)
        for t, q in ((0.1, 0.885), (0.3, 0.98), (0.7, 0.98), (0.9, 0.885)):
            a.turn(I, (x, y, h * t - 0.07), (0, 0, 1), [(0, r * q), (0.14, r * q)], 12, caps=0)
        a.turn("Snow", (x, y, h - 0.03), (0, 0, 1), [(0, r * 0.76), (0.1, r * 0.78), (0.2, r * 0.6), (0.26, r * 0.25)], 10, caps=2)
        cols.add(f"Barrel_{len(cols)}", (x - r, y - r, 0), (x + r, y + r, h))
    for c, sz in (((X0 - 0.5, YK - 0.5, 0), (1.5, 1.0, 0.6)), ((S1 + 0.1, SY0 + 0.6, 0), (0.95, 1.4, 0.55))):
        a.ico("Snow", 1.0, c, scale=sz, sub=2)
    V.anchor(a, (-12.695, -8.395, 0.0), (12.695, 8.395, 14.63))                           # meme boite que l'actuelle
    cols.add("Deck", (X0 - 0.6, YK - 0.5, 0), (X1 + 0.6, YF + 0.3, 0.5))
    cols.add("Back", (X0 - 0.5, YK - 0.6, 0), (X1 + 0.5, YK + 1.8, 10.0))
    cols.add("SideR", (X1 - 0.5, YK, 0), (X1 + 0.5, YF + 0.5, 10.0))
    cols.add("SideL", (X0 - 0.9, YK, 0), (X0 + 0.5, YF + 0.5, 4.0))
    cols.add("Counter", (X0 + 0.3, YF - 0.2, 0), (X1 - 0.3, YF + 1.5, 3.95))
    cols.add("Shed", (S0, SY0, 0), (S1, SY1, 8.0))
    markers = {"Steam": ((3.6, YK + 1.0, 5.9), None), "Sign": ((0.0, YF + 0.62, WT + 1.05), (0, 1, 0)),
               "Lights_1": (l1, None), "Lights_2": (l2, None), "Smoke_1": ((px, py, 14.984), None),
               "Vendor": ((0.0, YF - 1.6, 0.5), (0, 1, 0))}
    for k, x in enumerate((-4.2, -1.4, 1.4, 4.2)):
        markers[f"Order_{k + 1}"] = ((x, YF + 2.6, 2.75), (0, -1, 0))
    markers["Garland"] = ((0.0, gy, ridge), None)
    return dict(cols=cols, markers=markers)


# =========================================================================================================== rendus
def scene_setup(sc):
    K.add_ground(sc, 600 * V.U)
    K.setup_render(sc, res=(1600, 900), samples=48)
    sun = next(o for o in sc.objects if o.type == "LIGHT")
    sun.rotation_euler = (R(-52), 0, R(32))                                              # soleil devant, a gauche
    sun.data.energy = 3.4


def sign_text(coll, text, at, h):
    """Texte du jeu (SurfaceGui creme, contour brun), rendu seulement."""
    out = []
    for dy, off, col in ((0.03, 0.035, "3A2616"), (0.06, 0.0, "F4E9D8")):
        cu = bpy.data.curves.new("SignText", "FONT")
        cu.body, cu.align_x, cu.align_y, cu.size, cu.offset = text, "CENTER", "CENTER", h * V.U, off * V.U
        cu.materials.append(V.simple_mat("M_Txt" + col, col, 1.0))
        o = bpy.data.objects.new("SignText", cu)
        o.matrix_world = Matrix.Translation(Vector((at[0], at[1] + dy, at[2])) * V.U) @ Matrix.Rotation(R(180), 4, "Z") @ Matrix.Rotation(R(90), 4, "X")
        coll.objects.link(o)
        out.append(o)
    return out


def camera(sc, eye, target, lens):
    for o in [o for o in sc.objects if o.type == "CAMERA"]:
        bpy.data.objects.remove(o)
    cd = bpy.data.cameras.new("Cam")
    cd.lens, cd.clip_start, cd.clip_end = lens, 0.02, 500
    cam = bpy.data.objects.new("Cam", cd)
    e, t = Vector(eye) * V.U, Vector(target) * V.U
    cam.location = e
    cam.rotation_euler = (t - e).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam


def render_all(sc, built, out):
    os.makedirs(out, exist_ok=True)
    scene_setup(sc)
    K.PALETTE["Accent"] = ("4A3020", "SmoothPlastic", 0.60, 0.0, True, "planches de rive de la location")
    K.PALETTE.setdefault("Pane", ("CFE3F0", "Glass", 0.05, 0.0, False, "vitre claire"))
    refc = bpy.data.collections.new("Refs")
    sc.collection.children.link(refc)

    def fbx(rel):
        obs = S.import_fbx_piece(root, rel, refc)
        bpy.context.view_layer.update()
        for o in obs:
            if o.name.split(".")[0].endswith("_Pane"):
                o.data.materials[0] = V.simple_mat("M_Pane_prev", "CFE3F0", 0.05, alpha=0.55)
        return obs
    sources = {
        "rental": fbx("assets/models/kit_palier1/rental_l1_look1.fbx"),
        "counter_old": fbx("assets/models/kit_debut/counter_l1.fbx"),
        "counter_v1": fbx(os.path.join(V1DIR, "guichet.fbx")),
        "buvette_v1": fbx(os.path.join(V1DIR, "buvette.fbx")),
        "buvette_old": fbx("assets/models/debut_place/buvette.fbx"),
        "lea": fbx("assets/models/characters/npc_lea.fbx"),
        "counter": built[0]["objs"], "buvette": built[1]["objs"],
    }
    for o in sources["counter_v1"]:
        if o.name.split(".")[0].endswith("_Sign_BlockLight"):
            o.data.materials[0] = K.material("BlockSand")
    for obs in sources.values():
        for o in obs:
            o.hide_render = True
    live = []

    def put(key, x=0.0, rotz=0.0):
        live.extend(S.place_copy(sources[key], refc, loc=(x, 0, 0), rotz=rotz))

    def lea(x, y, z):
        live.extend(S.place_copy(sources["lea"], refc, loc=(x, y, z)))

    def avatar(x, y):
        live.extend(V.person(refc, x, y))

    def text(t, at, h):
        live.extend(sign_text(refc, t, at, h))

    def clear():
        for o in live:
            bpy.data.objects.remove(o)
        live.clear()

    def shot(name, eye, target, lens, res):
        camera(sc, eye, target, lens)
        sc.render.resolution_x, sc.render.resolution_y = res
        K.render_to(sc, os.path.join(out, name + ".png"))

    def setup(key, x=0.0):
        """Batiment, texte d'enseigne, personnel et client a x."""
        put(key, x)
        if key == "rental":
            text("Location", (x, 4.85, 9.4), 1.35)
            avatar(x + 2.75, 7.2)
        elif key.startswith("counter"):
            new = not key.endswith("_old")
            text("Billets", (x, 1.55 if new else 1.4, 7.86 if new else 7.02), 0.95 if new else 0.85)
            lea(x, -2.375, 0.2)                                                           # repere Staff exact
            avatar(x - 2.5, 4.6)
        else:
            new = not key.endswith("_old")
            if new:
                text("Buvette", (x, 4.15, 9.95), 1.35)
            avatar(x - 6.6, 8.2)
    # 1. les trois cote a cote, memes lumiere et echelle, a hauteur de joueur (vue de face, +X a gauche)
    for key, x in (("rental", 22.5), ("counter", 5.0), ("buvette", -15.0)):
        setup(key, x)
    shot("trio", (18.0, 88.0, 9.0), (3.0, 0.0, 6.6), 46, (2400, 780))
    clear()
    # 2. et 3. vue 3/4 et face de chacun ; 4. avant
    q = dict(rental=((17, 25, 7.0), (0, 0, 5.8)), counter=((12, 18.5, 6.5), (0, 0, 4.9)), buvette=((-20, 30, 7.5), (0.6, 0, 6.2)))
    fr = dict(rental=((0, 34, 6.0), (0, 0, 6.0)), counter=((0, 25, 5.4), (0, 0, 5.0)), buvette=((1.5, 43, 6.5), (1.5, 0, 6.6)))
    for key in ("rental", "counter", "buvette"):
        setup(key)
        shot("q_" + key, *q[key], 38, (1000, 800))
        shot("f_" + key, *fr[key], 45, (1000, 800))
        clear()
    for key in ("counter", "buvette"):
        for tag in ("old", "v1"):
            setup(f"{key}_{tag}")
            shot(f"{tag}_{key}", *q[key], 38, (1000, 800))
            clear()
    # gros plans du comptoir (version 2)
    setup("counter")
    shot("z_counter", (5.2, 9.6, 5.0), (-0.3, 0.6, 3.6), 34, (1200, 800))
    clear()
    put("buvette")
    shot("z_buvette", (-6.8, 13.5, 5.6), (-1.9, 3.0, 3.7), 34, (1200, 800))
    clear()
    # controles : arriere du guichet (joueur sur le tapis), vue du tampon (Config StampView), dos et cabanon de la buvette
    put("counter"); lea(0, -2.375, 0.2)
    shot("c_back", (5, -20, 8.5), (0, 0, 4.2), 38, (1000, 800))
    shot("c_side", (-18, 6, 6), (0, -1, 4.8), 38, (1000, 800))
    shot("c_calendar", (18, -4, 6), (0, -1, 4.8), 38, (1000, 800))
    clear()
    put("counter"); avatar(0, 4.5)
    hide = ("Counter_L1_Pane", "Counter_L1_BlockTimber", "Counter_L1_BlockDark", "Counter_L1_Snow", "Counter_L1_Sign_BlockLight")
    for o in live:
        if o.name.split(".")[0].endswith(hide):
            o.hide_render = True
    e = Vector((0.1, -1.35, 5.2))
    shot("c_stamp", e, e + Vector((0, math.cos(R(24)), -math.sin(R(24)))), 18 / (math.tan(R(28)) * 16 / 9), (1280, 720))
    clear()
    put("buvette"); avatar(0, 1.9)
    shot("b_back", (20, -28, 11), (0.6, 0, 5.8), 38, (1000, 800))
    shot("b_shed", (22, 26, 9), (2, 0, 5.8), 38, (1000, 800))
    shot("b_in", (1.5, 17, 7.5), (0, -2, 5.6), 32, (1000, 800))
    clear()


# =========================================================================================================== lot
SPECS = [dict(name="MET_Building_Counter_L1", folder="Buildings", builder=b_counter, budget=2000, file="guichet_location"),
         dict(name="MET_Place_Buvette_A", folder="Place", builder=b_buvette, budget=5500, file="buvette_location")]

sc = K.reset_scene()
top = bpy.data.collections.new("MET_" + CAT)
sc.collection.children.link(top)
built = []
for s in SPECS:
    b = make(s["name"], s["builder"], top)
    b["spec"] = s
    for o in b["objs"]:
        o.hide_render = o.name.endswith("_Anchor")
    vis = [o for o in b["objs"] if not o.name.endswith("_Anchor")]
    mn, mx = V.bbox_studs(vis)
    b["vis"] = (tuple(round(c, 2) for c in mn), tuple(round(c, 2) for c in mx))
    V.export_fbx(b["objs"], os.path.join(root, "assets", "models", CAT, s["file"] + ".fbx"))
    built.append(b)
V.save_blend(os.path.join(root, "assets", "blender", CAT, "guichet_buvette_location.blend"))
if TILES:
    render_all(sc, built, TILES)

models = []
for b in built:
    s, info = b["spec"], b["info"]
    path = os.path.join(root, "assets", "models", CAT, s["file"] + ".fbx")
    rr = V.reread(path)
    ok = rr["triangles"] == b["tris"] <= s["budget"] and len(rr["parts"]) <= 16 and not rr["below_ground"]
    print(f"FBX_REREAD {s['name']} tris={rr['triangles']} parts={len(rr['parts'])} size_studio={rr['size_studio']} "
          f"visible_blender={b['vis']} budget={s['budget']} ok={ok}", flush=True)
    models.append(dict(name=s["name"], folder=s["folder"], size=rr["size_studio"], parts=len(rr["parts"]), cols=info["cols"],
                       markers=info["markers"], names=list(rr["parts"])))
    with open(path[:-4] + "_parts.json", "w", encoding="utf-8") as f:
        json.dump(dict(name=s["name"], triangles=rr["triangles"], parts=rr["parts"], size_studio=rr["size_studio"],
                       markers={k: [round(c, 3) for c in V.rb(p)] for k, (p, _) in info["markers"].items()},
                       colliders=[c["name"] for c in info["cols"]], date=DATE), f, indent=1, ensure_ascii=False)

# script de finition : celui du kit, avec les textures et teintes de ce lot (table SURF, par fin de nom de piece)
fin = os.path.join(root, "tools", "blender", "finish_guichet_buvette_location_studio.luau")
V.write_finish(fin, "guichet et buvette, style de la location, version 2 texturée", models, "model_guichet_buvette_location.py")
txt = open(fin, encoding="utf-8").read()


def swap(old, new):
    global txt
    assert txt.count(old) == 1, "write_finish a change, a rebrancher : " + old
    txt = txt.replace(old, new)


used = sorted({"_".join(n.rsplit("_", 2)[-2:]) if "_Sign_" in n else n.rsplit("_", 1)[-1] for m in models for n in m["names"]})
table = ["-- Textures de ce lot, par fin de nom : image, teinte (SurfaceAppearance.Color, multiplie l'image), couleur et matière de repli",
         "type Surf = { maps: string, tint: string, color: string, material: Enum.Material }",
         "local SURF: { [string]: Surf } = {"]
for k in used:
    if k in SURF:
        tx, _, ti, co, ma = SURF[k]
        table.append(f'\t{k} = {{ maps = "{tx}", tint = "{ti}", color = "{co}", material = Enum.Material.{ma} }},')
table += ["}", "", "type Box = {"]
swap("type Box = {", "\n".join(table))
swap("\t\t\tlocal extra = EXTRA[key]\n", "\t\t\tlocal surf: Surf? = SURF[string.match(part.Name, \"_(%a+_%a+)$\") or \"\"] or SURF[key]\n"
     "\t\t\tlocal extra = surf or EXTRA[key]\n")
swap("local ids = MAPS[key]", "local ids = MAPS[if surf then surf.maps else key]")
swap("\t\t\t\t\tsa.Parent = part\n", "\t\t\t\t\tsa.Parent = part\n"
     "\t\t\t\t\tif surf then\n\t\t\t\t\t\t(sa :: any).Color = Color3.fromHex(surf.tint)\n\t\t\t\t\tend\n")
open(fin, "w", encoding="utf-8", newline="\n").write(txt)
print("GUICHET_BUVETTE_DONE", flush=True)
