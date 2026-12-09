# tex_tools.py : petites images et UV dediees des objets de l'agent Art permanent (DEC-088), Blender 5.3 headless.
# Proprietaire : art-blender-artist. Utilise par tools/blender/model_skis_emile.py et model_kit_story.py.
# - Images dessinees en numpy (aucune IA, aucun generateur, aucune image d'un autre jeu) : bruit de valeur, traits
#   anti-crenteles, disques, polygones ; enregistrees en PNG par bpy (ligne 0 = bas de l'image, convention Blender).
# - UV dediees pour les pieces qui recoivent UNE image entiere (dessus des skis, papiers, photo) : le reste du kit garde
#   les UV a l'echelle reelle de village_kit.build_objects.
import bpy, os, math
import numpy as np
from mathutils import Vector

import village_kit as V
import met_kit as K


# =========================================================================================================
# Images
def save_png(arr, path):
    """arr : (H, W, 3|4) flottants 0..1, ligne 0 = BAS de l'image. sRGB (couleur)."""
    arr = np.clip(arr, 0.0, 1.0).astype(np.float32)
    h, w = arr.shape[:2]
    if arr.shape[2] == 3:
        arr = np.concatenate([arr, np.ones((h, w, 1), np.float32)], axis=2)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img = bpy.data.images.new(os.path.basename(path), w, h, alpha=True)
    img.colorspace_settings.name = "sRGB"
    img.alpha_mode = "STRAIGHT"
    img.pixels[:] = arr.ravel()
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    return w, h


def hexf(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)


def canvas(w, h, hexc):
    c = np.zeros((h, w, 3), np.float32)
    c[:] = hexf(hexc)
    return c


def grid(w, h):
    """Coordonnees des centres de pixels (x vers la droite, y vers le HAUT), en pixels."""
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    return xs + 0.5, ys + 0.5


def value_noise(w, h, cells_x, cells_y, rng, octaves=1):
    """Bruit de valeur lisse (0..1), periodique sur la largeur ; octaves superposees."""
    out = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    cx, cy = cells_x, cells_y
    for _ in range(octaves):
        g = rng.random((cy + 2, cx + 1)).astype(np.float32)
        g = np.concatenate([g, g[:, :1]], axis=1)
        xs = np.linspace(0, cx, w, endpoint=False)
        ys = np.linspace(0, cy, h, endpoint=False)
        x0 = np.floor(xs).astype(int)
        y0 = np.floor(ys).astype(int)
        fx = xs - x0
        fy = ys - y0
        fx = fx * fx * (3 - 2 * fx)
        fy = fy * fy * (3 - 2 * fy)
        a = g[y0][:, x0]
        b = g[y0][:, x0 + 1]
        c = g[y0 + 1][:, x0]
        d = g[y0 + 1][:, x0 + 1]
        top = a + (b - a) * fx[None, :]
        bot = c + (d - c) * fx[None, :]
        out += amp * (top + (bot - top) * fy[:, None])
        tot += amp
        amp *= 0.5
        cx, cy = cx * 2, cy * 2
    return out / tot


def blend(c, mask, hexc, alpha=1.0):
    m = np.clip(mask, 0, 1)[..., None] * alpha
    col = hexc if isinstance(hexc, np.ndarray) else hexf(hexc)
    c[:] = c * (1 - m) + col * m
    return c


def seg_dist(X, Y, p0, p1):
    x0, y0 = p0
    x1, y1 = p1
    dx, dy = x1 - x0, y1 - y0
    L2 = dx * dx + dy * dy
    if L2 < 1e-9:
        return np.hypot(X - x0, Y - y0)
    t = np.clip(((X - x0) * dx + (Y - y0) * dy) / L2, 0, 1)
    return np.hypot(X - (x0 + t * dx), Y - (y0 + t * dy))


def stroke(c, X, Y, pts, width, hexc, alpha=1.0, soft=0.8):
    """Polyligne (pixels) d'epaisseur `width`, bords adoucis."""
    if len(pts) < 2:
        return c
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    pad = width + 2
    h, w = X.shape
    x0, x1 = max(int(min(xs) - pad), 0), min(int(max(xs) + pad) + 1, w)
    y0, y1 = max(int(min(ys) - pad), 0), min(int(max(ys) + pad) + 1, h)
    if x0 >= x1 or y0 >= y1:
        return c
    Xs, Ys = X[y0:y1, x0:x1], Y[y0:y1, x0:x1]
    d = np.full(Xs.shape, 1e9, np.float32)
    for a, b in zip(pts, pts[1:]):
        d = np.minimum(d, seg_dist(Xs, Ys, a, b))
    m = np.clip((width / 2 + soft / 2 - d) / soft, 0, 1)
    sub = c[y0:y1, x0:x1]
    blend(sub, m, hexc, alpha)
    return c


def disc(c, X, Y, cx, cy, r, hexc, alpha=1.0, soft=1.0):
    m = np.clip((r - np.hypot(X - cx, Y - cy)) / soft + 0.5, 0, 1)
    return blend(c, m, hexc, alpha)


def ring(c, X, Y, cx, cy, r, width, hexc, alpha=1.0, soft=1.0):
    d = np.abs(np.hypot(X - cx, Y - cy) - r)
    m = np.clip((width / 2 - d) / soft + 0.5, 0, 1)
    return blend(c, m, hexc, alpha)


def poly_mask(X, Y, pts):
    """Masque plein d'un polygone (regle pair-impair)."""
    inside = np.zeros(X.shape, bool)
    n = len(pts)
    for i in range(n):
        x0, y0 = pts[i]
        x1, y1 = pts[(i + 1) % n]
        cond = (y0 > Y) != (y1 > Y)
        with np.errstate(divide="ignore", invalid="ignore"):
            xi = x0 + (Y - y0) * (x1 - x0) / (y1 - y0 + 1e-12)
        inside ^= cond & (X < xi)
    return inside.astype(np.float32)


def snowflake(c, X, Y, cx, cy, r, width, hexc, alpha=1.0, rot=0.0):
    """Flocon a six branches (trait), avec deux paires de barbes par branche."""
    for k in range(6):
        a = rot + k * math.pi / 3
        ex, ey = cx + r * math.cos(a), cy + r * math.sin(a)
        stroke(c, X, Y, [(cx, cy), (ex, ey)], width, hexc, alpha)
        for f, L in ((0.45, 0.32), (0.72, 0.22)):
            bx, by = cx + f * r * math.cos(a), cy + f * r * math.sin(a)
            for s in (-1, 1):
                b = a + s * math.radians(50)
                stroke(c, X, Y, [(bx, by), (bx + L * r * math.cos(b), by + L * r * math.sin(b))], width * 0.85, hexc, alpha)
    return c


# =========================================================================================================
# UV dediees (appelees apres village_kit.build_objects : coordonnees en metres)
def uv_planar(ob, ax=(0, 1), bounds=None, flip_u=False):
    """Image entiere etalee sur la boite (axes ax) de la piece : u = axe ax[0], v = axe ax[1]."""
    me = ob.data
    co = [v.co for v in me.vertices]
    if bounds is None:
        lo = [min(c[i] for c in co) for i in range(3)]
        hi = [max(c[i] for c in co) for i in range(3)]
    else:
        lo, hi = bounds
    uvl = me.uv_layers.active or me.uv_layers.new(name="UVMap")
    du = (hi[ax[0]] - lo[ax[0]]) or 1.0
    dv = (hi[ax[1]] - lo[ax[1]]) or 1.0
    for loop in me.loops:
        c = me.vertices[loop.vertex_index].co
        u = (c[ax[0]] - lo[ax[0]]) / du
        uvl.data[loop.index].uv = ((1 - u) if flip_u else u, (c[ax[1]] - lo[ax[1]]) / dv)


def uv_along_path(ob, path, half_width, center_x_of):
    """Image etiree le long d'une ligne (skis) : u = abscisse curviligne / longueur, v = ecart lateral / largeur.
    path : points (metres) de la ligne ; center_x_of(c) -> x du centre de la ligne pour le sommet c."""
    me = ob.data
    P = [Vector(p) for p in path]
    cum = [0.0]
    for a, b in zip(P, P[1:]):
        cum.append(cum[-1] + (b - a).length)
    total = cum[-1]
    uvl = me.uv_layers.active or me.uv_layers.new(name="UVMap")
    cache = {}
    for v in me.vertices:
        c = v.co
        q = Vector((center_x_of(c), c.y, c.z))
        best, bs = 1e9, 0.0
        for i, (a, b) in enumerate(zip(P, P[1:])):
            d = b - a
            t = max(0.0, min(1.0, (q - a).dot(d) / max(d.length_squared, 1e-12)))
            dist = (a + d * t - q).length
            if dist < best:
                best, bs = dist, cum[i] + t * d.length
        cache[v.index] = (bs / total, (c.x - center_x_of(c)) / (2 * half_width) + 0.5)
    for loop in me.loops:
        uvl.data[loop.index].uv = cache[loop.vertex_index]


_HOOKS = []
_ORIG = [None]


def add_uv_hook(fn):
    """fn(objs) appele apres chaque village_kit.build_objects (make() de run_pipeline) : UV dediees avant l'export."""
    if _ORIG[0] is None:
        _ORIG[0] = V.build_objects

        def patched(a, coll):
            objs = _ORIG[0](a, coll)
            for h in _HOOKS:
                h(objs)
            return objs
        V.build_objects = patched
    _HOOKS.append(fn)


def key_of(ob):
    return ob.name.split(".")[0].rsplit("_", 1)[-1]


def image_mat(name, png, rough=0.6, emit=0.0, alpha=False):
    """Materiau d'apercu avec l'image (rendu seulement)."""
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(png, check_existing=True)
    t.interpolation = "Cubic"
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    if emit:
        nt.links.new(t.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = emit
    if alpha:
        nt.links.new(t.outputs["Alpha"], b.inputs["Alpha"])
        try:
            m.surface_render_method = "BLENDED"
        except Exception:
            pass
    return m
