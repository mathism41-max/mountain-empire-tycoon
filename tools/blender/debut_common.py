# debut_common.py : petits outils communs aux modeles du nouveau debut (DEC-137, DEC-139) : arche d'entree
# (model_debut_arche.py) et place du debut (model_debut_place.py). Proprietaire : art-blender-artist.
# Tout est en STUDS (repere village_kit : X largeur, +Y facade = -Z Roblox, Z haut). Rendus seulement pour les planches.
import bpy, math, os
from mathutils import Vector

import met_kit as K
import village_kit as V
from met_kit import R


# ------------------------------------------------------------------------------------------------ geometrie
def bulb(a, c, r=0.22, key="Light"):
    """Ampoule legere : octaedre (8 triangles), un peu etire en hauteur."""
    x, y, z = c
    v = [(x + r, y, z), (x - r, y, z), (x, y + r, z), (x, y - r, z), (x, y, z + r * 1.3), (x, y, z - r * 1.3)]
    a.faces(key, v, [(4, 0, 2), (4, 2, 1), (4, 1, 3), (4, 3, 0), (5, 2, 0), (5, 1, 2), (5, 3, 1), (5, 0, 3)])
    return c


def bulbs_on(a, pts, r=0.22, key="Light"):
    return [bulb(a, p, r, key) for p in pts]


def chain(p0, p1, n, sag=0.0):
    """n points regulierement espaces de p0 a p1 (extremites exclues), chainette approchee (sag au milieu)."""
    p0, p1 = Vector(p0), Vector(p1)
    out = []
    for i in range(1, n + 1):
        t = i / (n + 1)
        p = p0.lerp(p1, t)
        p.z -= sag * 4 * t * (1 - t)
        out.append(tuple(p))
    return out


def scallops(p0, p1, n_span, per_span, sag):
    """Guirlande festonnee : n_span festons de p0 a p1, per_span ampoules par feston (bout compris)."""
    p0, p1 = Vector(p0), Vector(p1)
    out = []
    for s in range(n_span):
        a0 = p0.lerp(p1, s / n_span)
        a1 = p0.lerp(p1, (s + 1) / n_span)
        for i in range(per_span):
            t = i / per_span
            p = a0.lerp(a1, t)
            p.z -= sag * 4 * t * (1 - t)
            out.append(tuple(p))
    out.append(tuple(p1))
    return out


def star(a, key, c, r_out, r_in, depth, axis="Y", branches=5):
    """Etoile a branches, plate (epaisseur depth), dans le plan XZ (axis Y) ou YZ (axis X). Centre c."""
    cx, cy, cz = c
    ring_f, ring_b = [], []
    for i in range(branches * 2):
        ang = math.pi / 2 + math.pi * i / branches
        rr = r_out if i % 2 == 0 else r_in
        u, w = rr * math.cos(ang), rr * math.sin(ang)
        if axis == "Y":
            ring_f.append((cx + u, cy + depth / 2, cz + w))
            ring_b.append((cx + u, cy - depth / 2, cz + w))
        else:
            ring_f.append((cx + depth / 2, cy + u, cz + w))
            ring_b.append((cx - depth / 2, cy + u, cz + w))
    n = len(ring_f)
    verts = ring_f + ring_b + [((cx, cy + depth / 2, cz) if axis == "Y" else (cx + depth / 2, cy, cz)),
                               ((cx, cy - depth / 2, cz) if axis == "Y" else (cx - depth / 2, cy, cz))]
    cf, cb = 2 * n, 2 * n + 1
    faces = []
    for i in range(n):
        j = (i + 1) % n
        faces.append((cf, i, j))
        faces.append((cb, n + j, n + i))
        faces.append((i, n + i, n + j, j))
    a.faces(key, verts, faces)


def tri_prism_y(a, key, tri, y0, y1):
    """Prisme triangulaire : triangle (x, z) extrude de y0 a y1 (relief d'enseigne)."""
    return a.prism_y(key, list(tri), y0, y1)


def snowflake(a, key, c, r, y0, y1, bar=0.16):
    """Flocon a 6 branches (3 barres croisees) dans le plan XZ, epaisseur y0..y1, et 6 petites pointes."""
    x, _, z = c
    for k in range(3):
        ang = R(90 + 60 * k)
        dx, dz = math.cos(ang) * r, math.sin(ang) * r
        prof = [(x - dx - bar * math.sin(ang), z - dz + bar * math.cos(ang)),
                (x + dx - bar * math.sin(ang), z + dz + bar * math.cos(ang)),
                (x + dx + bar * math.sin(ang), z + dz - bar * math.cos(ang)),
                (x - dx + bar * math.sin(ang), z - dz - bar * math.cos(ang))]
        a.prism_y(key, prof, y0, y1)


def fir_tiers(a, key, base, h, r0, tiers=6, seg=10, star_k=0.22, seed=0.0, snow_key=None):
    """Sapin en etages dentes (cones) : base = pied du feuillage. Renvoie le sommet."""
    x, y, z = base
    step = h / (tiers + 0.7)
    for i in range(tiers):
        t = i / max(1, tiers - 1)
        r = r0 * (1 - 0.78 * t)
        th = step * 2.0 if i < tiers - 1 else h - i * step
        a.cone(key, r, th, (x, y, z + i * step), seg=seg, star=star_k, twist=seed + i * 0.45)
        if snow_key and i < tiers - 1:
            a.cone(snow_key, r * 0.55, th * 0.35, (x, y, z + i * step + th * 0.55), seg=seg, star=star_k,
                   twist=seed + i * 0.45, rtop=r * 0.18)
    return (x, y, z + h)


def spiral_points(base, h, r0, n, turns=3.0, r_top=0.15, phase=0.0, inset=0.92):
    """Points en spirale sur un cone (guirlande d'un sapin)."""
    x, y, z = base
    out = []
    for i in range(n):
        t = (i + 0.5) / n
        ang = phase + 2 * math.pi * turns * t
        rr = (r0 * (1 - t) + r_top * t) * inset
        out.append((x + rr * math.cos(ang), y + rr * math.sin(ang), z + h * t))
    return out


# ------------------------------------------------------------------------------------------------ rendus
def load_np(path):
    import numpy as np
    im = bpy.data.images.load(path)
    try:
        im.colorspace_settings.name = "Non-Color"
    except Exception:
        pass
    w, h = im.size
    px = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)
    bpy.data.images.remove(im)
    return px


def crop_frac(px, x0, y0, x1, y1):
    """Recadre une image (fractions mesurees depuis le HAUT a gauche, comme dans une visionneuse)."""
    h, w = px.shape[:2]
    r0, r1 = int((1 - y1) * h), int((1 - y0) * h)
    return px[r0:r1, int(x0 * w):int(x1 * w)].copy()


def fit_h(px, H):
    import numpy as np
    h, w = px.shape[:2]
    W = max(1, int(round(w * H / h)))
    ys = (np.arange(H) * h / H).astype(int).clip(0, h - 1)
    xs = (np.arange(W) * w / W).astype(int).clip(0, w - 1)
    return px[ys][:, xs]


def grid(rows, out, gap=8, H=None):
    """rows : liste de listes d'images numpy ; chaque ligne mise a la meme hauteur, lignes empilees (la 1re en haut)."""
    import numpy as np
    lines = []
    for row in rows:
        hh = H or min(p.shape[0] for p in row)
        parts = []
        for i, p in enumerate(row):
            if i:
                parts.append(np.ones((hh, gap, 4), dtype=np.float32))
            parts.append(fit_h(p, hh))
        lines.append(np.concatenate(parts, axis=1))
    W = max(l.shape[1] for l in lines)
    padded = []
    for i, l in enumerate(lines):
        if l.shape[1] < W:
            l = np.concatenate([l, np.ones((l.shape[0], W - l.shape[1], 4), dtype=np.float32)], axis=1)
        if i:
            padded.append(np.ones((gap, W, 4), dtype=np.float32))
        padded.append(l)
    canvas = np.concatenate(list(reversed(padded)), axis=0)   # pixels Blender : 1re ligne = bas de l'image
    canvas[..., 3] = 1.0
    img = bpy.data.images.new("grid", canvas.shape[1], canvas.shape[0], alpha=False)
    img.colorspace_settings.name = "Non-Color"
    img.pixels[:] = canvas.ravel()
    img.filepath_raw = out
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def night(sc, on=True, emit=7.0):
    """Ambiance du soir (case 10) : ciel bleu nuit, soleil faible et froid, ampoules plus fortes."""
    w = sc.world
    bg = w.node_tree.nodes.get("Background")
    sun = next(o for o in sc.objects if o.type == "LIGHT" and o.data.type == "SUN")
    if on:
        bg.inputs["Color"].default_value = (*K.hex_rgb("2A3F6E"), 1.0)
        bg.inputs["Strength"].default_value = 0.55
        sun.data.energy = 0.5
        sun.data.color = K.hex_rgb("9FB4E6")
    else:
        bg.inputs["Color"].default_value = (*K.hex_rgb("A9C6EC"), 1.0)
        bg.inputs["Strength"].default_value = 0.9
        sun.data.energy = 3.2
        sun.data.color = K.hex_rgb("FFE2B8")
    m = K.material("Light")
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Emission Strength"].default_value = emit if on else 2.0


def warm_points(sc, pts, energy=60.0, name="Warm"):
    """Lampes ponctuelles chaudes (rendu du soir seulement ; dans le jeu : PointLight aux reperes)."""
    out = []
    for i, p in enumerate(pts):
        d = bpy.data.lights.new(f"{name}{i}", "POINT")
        d.energy = energy
        d.color = K.hex_rgb("FFB65C")
        d.shadow_soft_size = 0.2
        o = bpy.data.objects.new(f"{name}{i}", d)
        o.location = Vector(p) * V.U
        sc.collection.objects.link(o)
        out.append(o)
    return out


# ------------------------------------------------------------------------------------------------ toits et boites
def roof_x(a, x0, x1, ycen, half_w, z0, w0, pitch, board_key="WoodDark", snow_key="Snow", thick=0.4, snow=1.0,
           snow_ext=0.35, ridge_r=0.6, cornice=True):
    """Toit a deux pans, faitage le long de X (de x0 a x1), centre en y = ycen. Sous-face des voliges :
    z(ay) = z0 + (w0 - ay) * tan(pitch), ay = distance horizontale au faitage ; versants jusqu'a ay = half_w.
    Voliges (board_key), neige epaisse arrondie, faitiere et corniches de neige. Renvoie (z(ay), z du haut)."""
    p = R(pitch)
    tp = math.tan(p)

    def zu(ay):
        return z0 + (w0 - ay) * tp
    xm, L = (x0 + x1) / 2, x1 - x0
    for s in (-1, 1):
        n = Vector((0, s * math.sin(p), math.cos(p)))
        ac = half_w / 2
        c = Vector((xm, ycen + s * ac, zu(ac))) + n * (thick / 2)
        a.box(board_key, (L, half_w / math.cos(p), thick), tuple(c), rot=(-s * p, 0, 0), grain=(1, 0, 0))
        hs = half_w + snow_ext
        c = Vector((xm, ycen + s * hs / 2, zu(hs / 2))) + n * (thick + snow / 2 - 0.03)
        a.box(snow_key, (L + 2 * snow_ext, hs / math.cos(p), snow), tuple(c), rot=(-s * p, 0, 0), bevel=min(0.3, snow * 0.3),
              smooth=True)
        if cornice:
            e = Vector((0, ycen + s * (hs - 0.15), zu(hs - 0.15))) + n * (thick + snow * 0.55)
            a.cyl(snow_key, snow * 0.5, L + 2 * snow_ext - 0.2, (x0 - snow_ext + 0.1, e.y, e.z), rot=(0, R(90), 0), seg=8)
    top = zu(0) + (thick + snow) / math.cos(p)
    a.cyl(snow_key, ridge_r, L + 2 * snow_ext - 0.1, (x0 - snow_ext + 0.05, ycen, top - ridge_r * 0.8), rot=(0, R(90), 0),
          seg=9)
    return zu, top + ridge_r * 0.2


def gable_x(a, key, x0, x1, ycen, w0, zwall, ztop):
    """Pignon plein (triangle) dans le plan YZ, epaisseur x0..x1."""
    a.prism_x(key, [(ycen - w0, zwall), (ycen + w0, zwall), (ycen, ztop)], x0, x1)


def extents(a):
    """Boite (studs) de tout ce qui est deja construit."""
    mn = Vector((1e9, 1e9, 1e9))
    mx = Vector((-1e9, -1e9, -1e9))
    for b in a.bms.values():
        for v in b.verts:
            for i in range(3):
                mn[i] = min(mn[i], v.co[i])
                mx[i] = max(mx[i], v.co[i])
    return mn, mx


def center_anchor(a, tol=0.02):
    """Si la boite n'est pas centree sur l'origine en X et Y, pose le repere `_Anchor` (2 micro-tetraedres) qui la rend
    symetrique : FinishImport met le pivot au centre de l'emprise, il tombe alors sur l'origine du modele (reperes justes).
    Renvoie (taille attendue X, Y, Z dans Studio) en studs."""
    mn, mx = extents(a)
    hx = max(abs(mn.x), abs(mx.x))
    hy = max(abs(mn.y), abs(mx.y))
    top = mx.z
    if abs(mn.x + mx.x) > tol or abs(mn.y + mx.y) > tol:
        g = a.group
        a.group = None
        V.anchor(a, (-hx, -hy, 0.0), (hx, hy, top))
        a.group = g
    return (2 * hx, top, 2 * hy)


def barrel(a, c, r=0.9, h=2.6, seg=8, wood="WoodLight", hoop="Iron"):
    """Tonneau bombe (2 troncs de cone) et 2 cercles de fer."""
    x, y, z = c
    a.cyl(wood, r * 0.86, h / 2, (x, y, z), seg=seg, r2=r)
    a.cyl(wood, r, h / 2, (x, y, z + h / 2), seg=seg, r2=r * 0.86)
    for zz in (h * 0.2, h * 0.8):
        a.cyl(hoop, r * 0.97, 0.16, (x, y, z + zz - 0.08), seg=seg, caps=False)
    return (x, y, z + h)
