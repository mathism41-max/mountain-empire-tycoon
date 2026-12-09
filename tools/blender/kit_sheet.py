# kit_sheet.py : outils communs des kits de l'agent Art permanent (DEC-084, DEC-088), Blender 5.3 headless.
# Proprietaire : art-blender-artist. Utilise par tools/blender/model_kit_shop.py, model_kit_interior.py (et kits suivants).
# Reprend les conventions du kit village n° 1 (Art Bible §35) : studs a la construction, metres a l'export, pivot = point
# d'accroche force par 2 micro-tetraedres `_Anchor`, une MeshPart par matiere, aucune collision de MeshPart.
# Fournit : enregistrement des cles de palette du kit, boite symetrique (center_box), tiges, volutes de fer forge,
# planche de rendu etiquetee (avatar de 5 studs a cote de chaque objet), composition avec des pieces du kit n° 1 (FBX).
import bpy, os, math
import numpy as np
from mathutils import Vector, Matrix

import met_kit as K
from met_kit import R
import village_kit as V

U = V.U

# Cles du palier 1 « blocs » (DEC-077), identiques au kit village n° 1 (model_kit_village.py, KIT_KEYS)
BLOCK_KEYS = {
    "BlockDark": ("6B4528", "SmoothPlastic", 0.60, 0.0, True, "palier 1 : blocs lisses brun fonce (DEC-077)"),
    "BlockLight": ("8A5A34", "SmoothPlastic", 0.60, 0.0, True, "palier 1 : blocs brun clair"),
    "BlockTimber": ("4A3020", "SmoothPlastic", 0.60, 0.0, True, "palier 1 : blocs brun sombre"),
    "BlockStone": ("8C8C88", "SmoothPlastic", 0.60, 0.0, True, "palier 1 : blocs gris pierre"),
}
EMISSIVE = {"Fire": 2.5, "Light": 2.0, "Glass": 0.6}


def register_keys(keys):
    """Cles du kit : ajoutees a met_kit.PALETTE (export, fiche) et a la table EXTRA de la finition (couleur et matiere)."""
    for k, v in keys.items():
        V.VILLAGE_KEYS[k] = v
        K.PALETTE.setdefault(k, v)


def center_box(a):
    """Boite symetrique en X et Y autour de l'origine, posee au sol : pivot de FinishImport = origine du script."""
    hx = hy = zt = 0.0
    for b in a.bms.values():
        for v in b.verts:
            hx, hy, zt = max(hx, abs(v.co.x)), max(hy, abs(v.co.y)), max(zt, v.co.z)
    V.anchor(a, (-hx, -hy, 0.0), (hx, hy, zt))


def rod(a, key, p0, p1, r, seg=8):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    q = d.normalized().to_track_quat("Z", "Y")
    a.cyl(key, r, d.length, tuple(p0), rot=tuple(q.to_euler()), seg=seg)


def xform(verts, M):
    """Applique une matrice 4x4 a des sommets bmesh deja crees (rotation d'une piece apres coup)."""
    for v in verts:
        if v.is_valid:
            v.co = M @ v.co


def about(c, rx=0.0, ry=0.0, rz=0.0):
    """Matrice de rotation autour du point c (radians, ordre X puis Y puis Z)."""
    c = Vector(c)
    return (Matrix.Translation(c) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X")
            @ Matrix.Translation(-c))


def spiral_yz(a, key, c, r0, r1, a0, turns, w=0.1, seg=10, x=0.0):
    """Volute de fer forge dans le plan YZ (x fixe) : spirale de r0 a r1 a partir de l'angle a0 (radians)."""
    pts = []
    for i in range(seg + 1):
        t = i / seg
        ang = a0 + t * turns * 2 * math.pi
        r = r0 + (r1 - r0) * t
        pts.append(Vector((x, c[0] + r * math.cos(ang), c[1] + r * math.sin(ang))))
    for i in range(seg):
        a.beam(key, tuple(pts[i]), tuple(pts[i + 1]), w, w)
    return pts


def quad(a, key, pts, toward):
    """Face simple (2 triangles) orientee vers `toward` ; la cle doit etre dans a.keep_normals."""
    p = [Vector(q) for q in pts]
    n = (p[1] - p[0]).cross(p[2] - p[0])
    if n.dot(Vector(toward)) < 0:
        p = list(reversed(p))
    a.keep_normals.add(key if not a.group else f"{a.group}_{key}")
    return a.faces(key, [tuple(q) for q in p], [tuple(range(len(p)))])


# =========================================================================================================
# Rendus
def load_rgba(p):
    im = bpy.data.images.load(p)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    px = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)
    bpy.data.images.remove(im)
    return px


def save_grid(tiles, cols_n, out, gap=6, cleanup=True):
    imgs = [load_rgba(p) for p in tiles]
    h, w = imgs[0].shape[:2]
    rows_n = (len(imgs) + cols_n - 1) // cols_n
    Wc, Hc = cols_n * w + (cols_n - 1) * gap, rows_n * h + (rows_n - 1) * gap
    canvas = np.ones((Hc, Wc, 4), dtype=np.float32)
    for i, im in enumerate(imgs):
        r_, c_ = divmod(i, cols_n)
        y0 = Hc - (r_ + 1) * h - r_ * gap
        x0 = c_ * (w + gap)
        canvas[y0:y0 + h, x0:x0 + w] = im
    canvas[..., 3] = 1.0
    img = bpy.data.images.new(os.path.basename(out), Wc, Hc, alpha=False)
    img.colorspace_settings.name = "Non-Color"
    img.pixels[:] = canvas.ravel()
    img.filepath_raw = out
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    if cleanup:
        for p in tiles:
            try:
                os.remove(p)
            except OSError:
                pass
    return Wc, Hc


_TXT_MAT = []


def label(sc, text, aspect):
    """Etiquette (nom de la piece) en bas a gauche de l'image, attachee a la camera."""
    if not _TXT_MAT or _TXT_MAT[0].name not in bpy.data.materials:
        _TXT_MAT[:] = [V.simple_mat("M_Label", "1B2A4E", 1.0)]
    cam = sc.camera
    cu = bpy.data.curves.new("Label", "FONT")
    cu.body = text
    ob = bpy.data.objects.new("Label", cu)
    ob.data.materials.append(_TXT_MAT[0])
    sc.collection.objects.link(ob)
    ob.parent = cam
    hw = 18.0 / cam.data.lens
    hh = hw / aspect
    cu.size = 0.075 * hh
    ob.location = (-hw * 0.95, -hh * 0.93, -1.0)
    return ob


def preview_materials(root, objs, extra_alpha=None):
    """Materiaux d'apercu : PBR (WoodDark, WoodLight, Stone), braises et ampoules lumineuses, vitrages transparents."""
    V.apply_preview_materials(root, objs)
    extra_alpha = extra_alpha or {}
    for o in objs:
        k = o.name.rsplit("_", 1)[-1]
        if k in ("Fire",):
            o.data.materials[0] = V.simple_mat("M_Fire_glow", "FF8A3A", 0.3, emit=EMISSIVE["Fire"])
        elif k in extra_alpha:
            hx = K.PALETTE[k][0]
            o.data.materials[0] = V.simple_mat(f"M_{k}_prev", hx, 0.05, alpha=extra_alpha[k])
        elif k == "Anchor":
            o.hide_render = True


def _scene_ready(sc, res, samples):
    if not any(o.name == "Ground" for o in sc.objects):
        K.add_ground(sc, 400 * U)
    if not any(o.type == "LIGHT" for o in sc.objects):
        K.setup_render(sc, res=res, samples=samples)
    sc.render.resolution_x, sc.render.resolution_y = res
    try:
        sc.eevee.taa_render_samples = samples
    except Exception:
        pass


def render_tiles(sc, built, out_dir, prefix, ref, res=(520, 400), samples=24, direction=(0.95, 1.25, 0.55), zoom=1.1,
                 hidden_groups=None):
    """Une image par modele (les autres caches), silhouette de 5 studs a droite, nom en bas a gauche.
    hidden_groups : {nom du modele: [groupes caches dans le rendu]} (etat par defaut de la finition)."""
    hidden_groups = hidden_groups or {}
    tiles = []
    for b in built:
        hg = hidden_groups.get(b["spec"]["name"], [])
        for bb in built:
            for o in bb["objs"]:
                o.hide_render = (bb is not b) or o.name.endswith("_Anchor") or any(f"_{g}_" in o.name for g in hg)
        mn, mx = V.bbox_studs([o for o in b["objs"] if not o.name.endswith("_Anchor")])
        px = mx.x + 2.2
        for o in ref:
            o.location = (px * U, (mn.y + mx.y) / 2 * U, 0)
        fmn = (mn.x, mn.y, 0.0)
        fmx = (px + 1.0, mx.y, max(mx.z, 5.0))
        for ob in [o for o in sc.objects if o.name.startswith("Label") or o.type == "CAMERA"]:
            bpy.data.objects.remove(ob)
        _scene_ready(sc, res, samples)
        cam = K.frame_camera(sc, Vector(fmn) * U, Vector(fmx) * U, direction=direction, lens=50, margin=1.0,
                             aspect=res[0] / res[1])
        c = (Vector(fmn) + Vector(fmx)) * U / 2
        cam.location = c + (cam.location - c) / zoom
        label(sc, b["spec"]["short"], res[0] / res[1])
        p = os.path.join(out_dir, f"{prefix}_{b['spec']['file']}.png")
        K.render_to(sc, p)
        tiles.append(p)
    for ob in [o for o in sc.objects if o.name.startswith("Label")]:
        bpy.data.objects.remove(ob)
    for o in ref:
        o.location = (0, 0, 0)
    return tiles


def import_fbx_piece(root, rel, coll):
    """Importe un FBX du depot (piece du kit n° 1) pour une composition de rendu ; materiaux d'apercu par cle."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(root, rel), axis_forward="-Z", axis_up="Y")
    new = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    for o in new:
        for c in list(o.users_collection):
            c.objects.unlink(o)
        coll.objects.link(o)
        k = o.name.split(".")[0].rsplit("_", 1)[-1]
        if k in K.PALETTE:
            o.data.materials.clear()
            o.data.materials.append(K.material(k))
    for o in new:
        k = o.name.split(".")[0].rsplit("_", 1)[-1]
        if k in V.TEX:
            o.data.materials[0] = V.make_pbr(root, k)
        if k == "Anchor":
            o.hide_render = True
    return new


def place_copy(objs, coll, loc=(0, 0, 0), rotz=0.0, skip=()):
    """Copies liees d'objets (rendu seulement) placees a loc (studs) et tournees de rotz (degres) autour du pivot."""
    out = []
    M = Matrix.Translation(Vector(loc) * U) @ Matrix.Rotation(R(rotz), 4, "Z")
    for o in objs:
        if o.name.endswith("_Anchor") or any(s in o.name for s in skip):
            continue
        c = o.copy()
        coll.objects.link(c)
        c.matrix_world = M @ o.matrix_world
        c.hide_render = False
        out.append(c)
    return out


def render_view(sc, mn, mx, out, res=(1600, 900), samples=48, direction=(0.45, 1.3, 0.5), lens=40, zoom=1.0):
    for ob in [o for o in sc.objects if o.type == "CAMERA" or o.name.startswith("Label")]:
        bpy.data.objects.remove(ob)
    _scene_ready(sc, res, samples)
    cam = K.frame_camera(sc, Vector(mn) * U, Vector(mx) * U, direction=direction, lens=lens, margin=0.95,
                         aspect=res[0] / res[1])
    c = (Vector(mn) + Vector(mx)) * U / 2
    cam.location = c + (cam.location - c) / zoom
    K.render_to(sc, out)
