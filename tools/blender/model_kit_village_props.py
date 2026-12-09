# model_kit_village_props.py : kit village n° 1 bis, accessoires de rue (DEC-083, DEC-084, DEC-085), Blender 5.3 headless.
# Proprietaire : art-blender-artist. Ressources CC0 validees par le createur (DEC-085), telechargees par
# tools/blender/fetch_thirdparty_cc0.py dans assets/thirdparty/ (licences : assets/thirdparty/LICENSES.md).
#
# Produit :
#  - textures du village pour Roblox (copies _met, 1024 px, RVB 8 bits) : enduit `white_stucco_02` (cle Plaster) et planches
#    de toit `dark_planks` (sous-faces et rives), dans assets/textures/polyhaven/<id>/ ;
#  - un ATLAS commun aux accessoires scannes (4 cartes separees : couleur, normale OpenGL, rugosite, metal ; pas d'ORM) :
#    assets/textures/met/kit_village_props/met_props_atlas_<carte>_1k.png ;
#  - 9 accessoires de rue (tonneau, caisses, seau, boites a fromage, luge, charrette a bras, buches sur chevalet, pile de
#    caisses) decimes, recolores dans la palette, exportes en FBX dans assets/models/kit_village_props/ ;
#  - la planche de rendu (silhouette d'avatar de 5 studs), le script de finition Studio et la fiche d'import.
# Rien n'est execute depuis les archives telechargees : seuls les maillages (glTF/GLB) et les images sont lus.
#
# Usage : blender --background --factory-startup --python tools/blender/model_kit_village_props.py -- <racine> [--no-render]
# Repere : studs dans les constructeurs (village_kit), metres a l'export ; avant = +Y Blender = -Z Roblox ; pivot au sol, au
# centre de la boite englobante.
import bpy, bmesh, sys, os, math, json
import numpy as np
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
TP = os.path.join(root, "assets", "thirdparty")
MDIR = os.path.join(root, "assets", "models", "kit_village_props")
ATLAS_DIR = os.path.join(root, "assets", "textures", "met", "kit_village_props")
ATLAS = {k: os.path.join(ATLAS_DIR, f"met_props_atlas_{k}_1k.png") for k in ("color", "normal", "roughness", "metalness")}
SCRIPT = "model_kit_village_props.py"
FOLDER = "KitVillageProps"

# Cle des pieces scannees : une MeshPart par accessoire, SurfaceAppearance de l'atlas (couleur posee par l'image)
PROP_KEYS = {"Scan": ("8A5A34", "Wood", 0.70, 0.0, False, "accessoires scannes Poly Haven CC0 (atlas SurfaceAppearance)")}
for _k, _v in PROP_KEYS.items():
    V.VILLAGE_KEYS[_k] = _v
    K.PALETTE.setdefault(_k, _v)
V.TEX["Scan"] = ("met_props_atlas", 1.0, ("", "", ""))   # IDs a remplir apres l'envoi (4 images, metal compris)

# =========================================================================================================
# 1. Textures du village (enduit, planches de toit) : copies pretes pour Roblox
VILLAGE_TEX = [
    dict(id="white_stucco_02", key="Plaster", tint="ECE6DA", strength=0.85, real=1.80,
         use="crépi des murs `Plaster` (kit village : murs crépis à colombages, pignons crépis)"),
    dict(id="dark_planks", key="Roof", tint="5A3B26", strength=0.75, real=2.00,
         use="sous-faces et rives des toits (planches à recouvrement), pour les distinguer du bardage `wood_plank_wall`"),
]


def img_to_np(path):
    im = bpy.data.images.load(path)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    px = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)
    bpy.data.images.remove(im)
    return px


def np_to_png(px, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    h, w = px.shape[:2]
    out = np.ones((h, w, 4), dtype=np.float32)
    out[..., :3] = np.clip(px[..., :3], 0.0, 1.0)
    im = bpy.data.images.new(os.path.basename(path), w, h, alpha=False)
    im.colorspace_settings.name = "Non-Color"
    im.pixels[:] = out.ravel()
    im.filepath_raw = path
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)


def resize(px, w, h):
    H, W = px.shape[:2]
    if (W, H) == (w, h):
        return px.copy()
    im = bpy.data.images.new("tmp_resize", W, H, alpha=True)
    im.colorspace_settings.name = "Non-Color"
    im.pixels[:] = px.ravel()
    im.scale(w, h)
    out = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)
    bpy.data.images.remove(im)
    return out


def hex01(h):
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float32)


def lum(c):
    return c[..., 0] * 0.2126 + c[..., 1] * 0.7152 + c[..., 2] * 0.0722


def tint_color(px, target_hex, strength):
    """Gain par canal vers la teinte visee (luminance moyenne visee comprise), dose par `strength`."""
    rgb = px[..., :3]
    mean = rgb.reshape(-1, 3).mean(0)
    gain = hex01(target_hex) / np.maximum(mean, 1e-4)
    g = 1.0 + (gain - 1.0) * strength
    out = px.copy()
    out[..., :3] = np.clip(rgb * g[None, None, :], 0, 1)
    return out, mean, g


def hue_shift(px, target_hex, strength):
    """Rapproche la teinte de la cible sans changer la luminosite (bois des accessoires)."""
    rgb = px[..., :3]
    mean = rgb.reshape(-1, 3).mean(0)
    t = hex01(target_hex)
    ratio = (t / max(float(lum(t)), 1e-4)) / np.maximum(mean / max(float(lum(mean)), 1e-4), 1e-4)
    g = 1.0 + (ratio - 1.0) * strength
    out = px.copy()
    out[..., :3] = np.clip(rgb * g[None, None, :], 0, 1)
    return out, mean, g


def convert_village_textures():
    info = []
    for t in VILLAGE_TEX:
        src = os.path.join(TP, "polyhaven", t["id"])
        dst = os.path.join(root, "assets", "textures", "polyhaven", t["id"])
        rec = dict(t)
        for kind in ("diff", "nor_gl", "rough"):
            px = img_to_np(os.path.join(src, f"{t['id']}_{kind}_1k.png"))
            px = resize(px, 1024, 1024)
            if kind == "diff":
                px, mean, g = tint_color(px, t["tint"], t["strength"])
                rec["src_mean"] = "%02X%02X%02X" % tuple((mean * 255).round().astype(int))
                rec["gain"] = [round(float(x), 3) for x in g]
                rec["out_mean"] = "%02X%02X%02X" % tuple((px[..., :3].reshape(-1, 3).mean(0) * 255).round().astype(int))
            elif kind == "rough":
                px[..., 1] = px[..., 0]
                px[..., 2] = px[..., 0]
            np_to_png(px, os.path.join(dst, f"{t['id']}_{kind}_1k_met.png"))
        rec["files"] = [f"assets/textures/polyhaven/{t['id']}/{t['id']}_{k}_1k_met.png" for k in ("diff", "nor_gl", "rough")]
        print(f"TEX {t['id']} mean {rec['src_mean']} -> {rec['out_mean']} gain {rec['gain']}", flush=True)
        info.append(rec)
    return info


# =========================================================================================================
# 2. Atlas des accessoires scannes (regions en fraction de l'image ; v = 0 en bas, comme les UV et les pixels Blender)
N, GUT = 1024, 4
SCANS = {
    "barrel": dict(id="wine_barrel_01", region=(0.0, 0.5, 0.5, 1.0), tint="8A5A34", hue=0.55, tris=680),
    "crate1": dict(id="wooden_crate_01", region=(0.5, 0.5, 1.0, 1.0), tint="8A5A34", hue=0.45, tris=420),
    "crate2": dict(id="wooden_crate_02", region=(0.0, 0.0, 0.5, 0.5), tint="8A5A34", hue=0.45, tris=420),
    "bucket": dict(id="wooden_bucket_01", region=(0.5, 0.25, 1.0, 0.5), tint="8A5A34", hue=0.5, tris=300),
    "cheese": dict(id="CheeseBox_01", region=(0.5, 0.0, 1.0, 0.25), tint="B88A5A", hue=0.3, tris=120),
}
AO_IN_COLOR = 0.30   # Roblox n'a pas de carte d'occlusion : 30 % de l'AO du scan multiplie dans la couleur (signale)


def region_px(reg):
    u0, v0, u1, v1 = reg
    return int(round(u0 * N)), int(round(v0 * N)), int(round(u1 * N)), int(round(v1 * N))


def clean_marks(name, px):
    """DEC-050 : aucun texte ni marque. Efface les marquages des scans (monogramme de `wooden_crate_02`, tampons et nom
    rouges de `CheeseBox_01`) en recopiant du bois voisin. Lignes en bas a haut (pixels Blender)."""
    out = px.copy()
    n = 0
    if name == "crate2":
        for x0, x1 in ((20, 155), (240, 380)):
            out[150:290, x0:x1] = px[150 - 125:290 - 125, x0:x1]
            n += (x1 - x0) * 140
    elif name == "cheese":
        r, g, b = px[..., 0], px[..., 1], px[..., 2]
        mask = (r - g > 0.22) & (r > 1.7 * g) & (r > 1.7 * b)
        for _ in range(3):          # dilatation de 3 px (bords des tampons)
            m2 = mask.copy()
            m2[1:] |= mask[:-1]; m2[:-1] |= mask[1:]; m2[:, 1:] |= mask[:, :-1]; m2[:, :-1] |= mask[:, 1:]
            mask = m2
        n = int(mask.sum())
        H, W = mask.shape
        src = out.copy()
        for dx in (150, -150, 300, -300, 75, -75):
            sh = np.roll(src, dx, axis=1)
            shm = np.roll(mask, dx, axis=1)
            take = mask & ~shm
            out[take] = sh[take]
            mask = mask & ~take
        if mask.any():               # reste : diffusion depuis les pixels voisins
            for _ in range(60):
                acc = np.zeros_like(out); cnt = np.zeros(mask.shape, np.float32)
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    sh = np.roll(np.roll(out, dy, 0), dx, 1); shm = np.roll(np.roll(mask, dy, 0), dx, 1)
                    ok = ~shm
                    acc[ok] += sh[ok]; cnt[ok] += 1
                fill = mask & (cnt > 0)
                out[fill] = acc[fill] / cnt[fill][:, None]
                mask = mask & ~fill
                if not mask.any():
                    break
    return out, n


def build_atlas():
    canv = dict(color=np.zeros((N, N, 4), np.float32), normal=np.zeros((N, N, 4), np.float32),
                roughness=np.zeros((N, N, 4), np.float32), metalness=np.zeros((N, N, 4), np.float32))
    canv["normal"][..., :3] = (0.5, 0.5, 1.0)
    info = {}
    for name, s in SCANS.items():
        d = os.path.join(TP, "polyhaven", s["id"], "textures")
        diff = img_to_np(os.path.join(d, f"{s['id']}_diff_1k.jpg"))
        arm = img_to_np(os.path.join(d, f"{s['id']}_arm_1k.jpg"))
        nor = img_to_np(os.path.join(d, f"{s['id']}_nor_gl_1k.jpg"))
        diff, s["marks_px"] = clean_marks(name, diff)
        col, mean, g = hue_shift(diff, s["tint"], s["hue"])
        ao = arm[..., 0:1]
        col[..., :3] *= (1.0 - AO_IN_COLOR * (1.0 - ao))
        rough = np.repeat(arm[..., 1:2], 4, axis=2)
        metal = np.repeat(arm[..., 2:3], 4, axis=2)
        x0, y0, x1, y1 = region_px(s["region"])
        w, h = x1 - x0, y1 - y0
        iw, ih = w - 2 * GUT, h - 2 * GUT
        for key, src in (("color", col), ("normal", nor), ("roughness", rough), ("metalness", metal)):
            small = resize(src, iw, ih)
            padded = np.pad(small, ((GUT, GUT), (GUT, GUT), (0, 0)), mode="edge")
            canv[key][y0:y1, x0:x1] = padded
        info[name] = dict(src_mean="%02X%02X%02X" % tuple((mean * 255).round().astype(int)), gain=[round(float(x), 3) for x in g],
                          px=(w, h), metal_max=round(float(arm[..., 2].max()), 2), marks_px=s["marks_px"])
    for key, px in canv.items():
        np_to_png(px, ATLAS[key])
    print("ATLAS " + json.dumps(info), flush=True)
    return info


def atlas_uv(uv, reg):
    x0, y0, x1, y1 = region_px(reg)
    w, h = x1 - x0, y1 - y0
    return ((x0 + GUT + uv[0] * (w - 2 * GUT)) / N, (y0 + GUT + uv[1] * (h - 2 * GUT)) / N)


# =========================================================================================================
# 3. Import, nettoyage, decimation des scans (bmesh en metres, UV de l'atlas)
_SCAN_CACHE = {}


def load_scan(name):
    """Renvoie un bmesh (metres, centre XY, pose au sol, UV dans l'atlas) decime au budget de SCANS[name]."""
    if name in _SCAN_CACHE:
        return _SCAN_CACHE[name].copy()
    s = SCANS[name]
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(TP, "polyhaven", s["id"], f"{s['id']}_1k.gltf"))
    new = [o for o in bpy.data.objects if o not in before]
    bm = bmesh.new()
    src_tris = 0
    for o in new:
        if o.type != "MESH" or o.name.endswith("_base"):   # tonneau : le chevalet du scan est retire (illisible une fois decime)
            continue
        me = o.data.copy()
        me.transform(o.matrix_world)
        src_tris += sum(len(p.vertices) - 2 for p in me.polygons)
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
    for o in new:
        bpy.data.objects.remove(o, do_unlink=True)
    # objet temporaire pour le modificateur de decimation (evalue par le depsgraph, sans operateur de vue)
    me = bpy.data.meshes.new("scan_tmp")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("scan_tmp", me)
    bpy.context.scene.collection.objects.link(ob)
    tri_now = sum(len(p.vertices) - 2 for p in me.polygons)
    mod = ob.modifiers.new("dec", "DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = min(1.0, s["tris"] / max(tri_now, 1))
    mod.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get()
    me2 = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    bpy.data.objects.remove(ob, do_unlink=True)
    bpy.data.meshes.remove(me)
    bm = bmesh.new()
    bm.from_mesh(me2)
    bpy.data.meshes.remove(me2)
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="EAR_CLIP")
    uv = bm.loops.layers.uv.active
    for f in bm.faces:
        for lp in f.loops:
            lp[uv].uv = atlas_uv(lp[uv].uv, s["region"])
    mn = Vector((1e9,) * 3); mx = Vector((-1e9,) * 3)
    for v in bm.verts:
        for i in range(3):
            mn[i] = min(mn[i], v.co[i]); mx[i] = max(mx[i], v.co[i])
    off = Vector((-(mn.x + mx.x) / 2, -(mn.y + mx.y) / 2, -mn.z))
    for v in bm.verts:
        v.co += off
    s["src_tris"] = src_tris
    s["dims_m"] = [round(mx[i] - mn[i], 3) for i in range(3)]
    _SCAN_CACHE[name] = bm
    print(f"SCAN {name} {s['id']} src_tris={src_tris} -> {len(bm.faces)} dims_m={s['dims_m']}", flush=True)
    return bm.copy()


def scan_object(model, parts, coll):
    """parts : liste de (nom du scan, matrice 4x4 en METRES). Un seul objet <model>_Scan (une MeshPart)."""
    out = bmesh.new()
    for nm, mat in parts:
        b = load_scan(nm)
        b.transform(mat)
        me = bpy.data.meshes.new("tmp_join")
        b.to_mesh(me)
        b.free()
        out.from_mesh(me)
        bpy.data.meshes.remove(me)
    out.normal_update()
    for f in out.faces:
        f.smooth = True
    for e in out.edges:
        lf = e.link_faces
        e.smooth = len(lf) == 2 and lf[0].normal.angle(lf[1].normal, 0.0) < R(40)
    me = bpy.data.meshes.new(f"{model}_Scan")
    out.to_mesh(me)
    out.free()
    me.materials.append(K.material("Scan"))
    ob = bpy.data.objects.new(f"{model}_Scan", me)
    coll.objects.link(ob)
    return ob


def M(loc=(0, 0, 0), rz=0.0, rx=0.0, s=1.0):
    return Matrix.Translation(Vector(loc)) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(rx, 4, "X") @ Matrix.Scale(s, 4)


# =========================================================================================================
# 4. Luge Kenney (Holiday Kit, CC0) : faces reparties par couleur de la palette (aucune texture Kenney gardee)
KENNEY_SLED = os.path.join(TP, "kenney", "holiday-kit", "extracted", "Models", "GLB format", "sled.glb")
SLED_MAP = [("WoodLight", "B0603F"), ("WoodLight", "A35F45"), ("Timber", "7B4A36"), ("WoodLight", "EE966B"),
            ("Red", "C9474A"), ("Red", "D94B45"), ("Iron", "3A3A40"), ("Steel", "8A8E9E"), ("Snow", "FFFFFF")]


def kenney_faces():
    """Faces de la luge Kenney (metres) avec leur cle de palette (couleur lue dans colormap.png a l'UV du centre)."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=KENNEY_SLED)
    new = [o for o in bpy.data.objects if o not in before]
    ob = next(o for o in new if o.type == "MESH")
    img = None
    for sl in ob.material_slots:
        for n in sl.material.node_tree.nodes:
            if n.type == "TEX_IMAGE" and n.image:
                img = n.image
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    me = ob.data
    uvl = me.uv_layers.active.data
    out = []
    mw = ob.matrix_world
    for p in me.polygons:
        u = sum(uvl[li].uv[0] for li in p.loop_indices) / p.loop_total
        v = sum(uvl[li].uv[1] for li in p.loop_indices) / p.loop_total
        c = px[min(h - 1, max(0, int(v * h))), min(w - 1, max(0, int(u * w))), :3]
        best = min(SLED_MAP, key=lambda kv: float(((hex01(kv[1]) - c) ** 2).sum()))
        out.append((best[0], [tuple(mw @ me.vertices[i].co) for i in p.vertices]))
    for o in new:
        bpy.data.objects.remove(o, do_unlink=True)
    return out


# =========================================================================================================
# 5. Constructeurs (studs). Chaque constructeur renvoie dict(cols, markers, groups_doc, scan=[(nom, matrice metres)])
def cap(a, c, rx, ry, h, key="Snow", sub=2):
    """Chapeau de neige (demi-ellipsoide aplati) centre en c (studs), pose sur une surface a z = c.z."""
    a.ico(key, 1.0, c, scale=(rx, ry, h), sub=sub)


def b_barrel(a):
    sc = load_scan("barrel"); d = SCANS["barrel"]["dims_m"]; sc.free()
    top = d[2] / U
    cap(a, (0.15, -0.1, top - 0.05), 0.95, 0.85, 0.22)
    cols = V.Cols(); cols.add("Barrel", (-d[0] / 2 / U, -d[1] / 2 / U, 0), (d[0] / 2 / U, d[1] / 2 / U, top))
    return dict(cols=cols, markers={}, scan=[("barrel", M())],
                groups_doc=["Tonneau de chêne cerclé (scan Poly Haven `wine_barrel_01`, CC0), bois rapproché de `WoodLight`, "
                            "chapeau de neige."])


def b_crate(name, rz=0.0):
    def f(a):
        sc = load_scan(name); d = SCANS[name]["dims_m"]; sc.free()
        top = d[2] / U
        cap(a, (0.0, 0.0, top - 0.04), d[0] / 2 / U * 0.82, d[1] / 2 / U * 0.8, 0.18)
        cols = V.Cols(); cols.add("Crate", (-d[0] / 2 / U, -d[1] / 2 / U, 0), (d[0] / 2 / U, d[1] / 2 / U, top))
        return dict(cols=cols, markers={}, scan=[(name, M(rz=rz))],
                    groups_doc=[f"Caisse de bois (scan Poly Haven `{SCANS[name]['id']}`, CC0), neige sur le couvercle."])
    return f


def b_bucket(a):
    sc = load_scan("bucket"); d = SCANS["bucket"]["dims_m"]; sc.free()
    cols = V.Cols(); cols.add("Bucket", (-0.6, -0.6, 0), (0.6, 0.6, d[2] / U * 0.75))
    return dict(cols=cols, markers={}, scan=[("bucket", M())],
                groups_doc=["Seau de bois cerclé à anse (scan Poly Haven `wooden_bucket_01`, CC0) : fontaine, écurie, étal."])


def b_cheese(a):
    """Trois boites a fromage empilees (le meme scan, trois fois : DEC-084) sur une planchette."""
    sc = load_scan("cheese"); sc.free()
    d = SCANS["cheese"]["dims_m"]
    h = d[2]
    parts = [("cheese", M((0.0, 0.0, 0.03))), ("cheese", M((0.02, 0.01, 0.03 + h), rz=R(17))),
             ("cheese", M((-0.01, 0.0, 0.03 + 2 * h), rz=R(-9)))]
    a.box("WoodLight", (d[0] / U + 0.35, d[1] / U + 0.35, 0.03 / U), (0, 0, 0.015 / U), bevel=0.02)
    cols = V.Cols(); cols.add("Stack", (-d[0] / 2 / U - 0.2, -d[1] / 2 / U - 0.2, 0), (d[0] / 2 / U + 0.2, d[1] / 2 / U + 0.2, (0.03 + 3 * h) / U))
    return dict(cols=cols, markers={}, scan=parts,
                groups_doc=["Trois boîtes à fromage en bois (scan Poly Haven `CheeseBox_01`, CC0) sur une planchette : étal de "
                            "la fromagerie. Étiquettes du scan neutres (aucune marque lisible)."])


def b_sled(a):
    S = 1.15 / U   # 1,15 m de long
    for key, poly in kenney_faces():
        vs = [(x * S, y * S, z * S) for x, y, z in poly]
        a.faces(key, vs, [tuple(range(len(vs)))])
    a.keep_normals.update({k for k in a.bms})
    cap(a, (0.0, -0.3, 0.375 * S * 0.62), 0.9, 1.2, 0.12)
    cols = V.Cols(); cols.add("Sled", (-0.313 * S, -0.5 * S, 0), (0.313 * S, 0.5 * S, 0.375 * S))
    return dict(cols=cols, markers={}, scan=[],
                groups_doc=["Luge de bois (forme du Holiday Kit de Kenney, CC0) : faces reparties sur `WoodLight`, `Timber`, "
                            "`Red`, `Iron` selon leur couleur d'origine ; texture `rough_wood` (déjà envoyée) sur le bois."])


def b_handcart(a):
    """Charrette a bras de montagne (modelisee : aucune ressource CC0 legere ne convenait, Quaternius non telecharge)."""
    r, zb = 1.45, 1.75                    # roue (studs), dessus du plateau
    L, W = 4.6, 3.4                       # plateau
    yb = -0.4                             # centre du plateau (essieu sous le tiers arriere)
    # roues pleines en planches, bandage de fer, moyeu
    for s in (-1, 1):
        x = s * (W / 2 + 0.35)
        a.cyl("Timber", r - 0.08, 0.34, (x - 0.17, yb - 0.9, r), rot=(0, R(90), 0), seg=12)
        a.cyl("Iron", r, 0.30, (x - 0.15, yb - 0.9, r), rot=(0, R(90), 0), seg=12, caps=False)
        a.cyl("Iron", 0.32, 0.55, (x - 0.275, yb - 0.9, r), rot=(0, R(90), 0), seg=8)
    a.box("Iron", (W + 0.9, 0.22, 0.22), (0, yb - 0.9, r))                                 # essieu
    # brancards (longerons prolonges en poignees) et traverse
    for s in (-1, 1):
        a.beam("Timber", (s * (W / 2 - 0.3), yb - L / 2 - 0.1, zb - 0.32), (s * (W / 2 - 0.15), yb + L / 2 + 2.4, zb - 0.6), 0.32, 0.32)
        a.box("Timber", (0.28, 0.28, zb - 0.9), (s * (W / 2 - 0.3), yb + L / 2 - 0.3, (zb - 0.9) / 2))   # bequille avant
    a.beam("Timber", (-(W / 2 - 0.15), yb + L / 2 + 2.25, zb - 0.6), ((W / 2 - 0.15), yb + L / 2 + 2.25, zb - 0.6), 0.22, 0.22)
    # plateau de planches et ridelles a claire-voie
    for i in range(5):
        w = W / 5
        a.box("WoodLight", (w - 0.06, L, 0.16), (-W / 2 + w * (i + 0.5), yb, zb - 0.08))
    for s in (-1, 1):
        for z in (zb + 0.25, zb + 0.85):
            a.box("WoodLight", (0.12, L, 0.34), (s * (W / 2 - 0.06), yb, z))
        for y in (yb - L / 2 + 0.2, yb, yb + L / 2 - 0.2):
            a.box("Timber", (0.16, 0.18, 1.2), (s * (W / 2 - 0.02), y, zb + 0.6))
    for y in (yb - L / 2 + 0.06, yb + L / 2 - 0.06):
        a.box("WoodLight", (W, 0.12, 0.34), (0, y, zb + 0.25))
    # chargement : deux bidons de lait (acier) et une bache de neige
    for x, y in ((-0.7, yb - 0.6), (0.75, yb + 0.7)):
        a.cyl("Steel", 0.62, 1.25, (x, y, zb), seg=8)
        a.cyl("Steel", 0.40, 0.35, (x, y, zb + 1.25), seg=8, r2=0.30)
        a.cyl("Iron", 0.34, 0.12, (x, y, zb + 1.60), seg=8)
        cap(a, (x, y, zb + 1.70), 0.36, 0.36, 0.10, sub=1)
    cap(a, (0.3, yb - 1.5, zb), 1.1, 0.6, 0.2)
    cols = V.Cols(); cols.add("Cart", (-W / 2 - 0.7, yb - L / 2, 0), (W / 2 + 0.7, yb + L / 2 + 2.4, zb + 1.2))
    return dict(cols=cols, markers={}, scan=[],
                groups_doc=["Charrette à bras de montagne : roues pleines cerclées de fer, brancards, ridelles à claire-voie, "
                            "deux bidons de lait. Modélisée (aucune charrette CC0 légère disponible : le pack Quaternius n'a pas "
                            "pu être téléchargé, voir LICENSES.md)."])


def b_logs(a):
    """Buches sur chevalet, billot et hache, petit tas de buches fendues."""
    # chevalet en X (deux paires de pieds croises) et traverse
    for y in (-1.6, 1.6):
        for s in (-1, 1):
            a.beam("Timber", (s * 1.1, y, 0.0), (-s * 0.35, y, 2.4), 0.3, 0.3)
    a.beam("Timber", (0, -1.9, 1.95), (0, 1.9, 1.95), 0.26, 0.26)
    # trois rondins poses dans le X
    for x, z, rr in ((-0.45, 2.25, 0.5), (0.5, 2.25, 0.48), (0.02, 2.95, 0.46)):
        a.cyl("Bark", rr, 4.6, (x, -2.3, z), rot=(R(-90), 0, 0), seg=8)
        for yy in (-2.31, 2.31):
            a.cyl("WoodLight", rr - 0.06, 0.03, (x, yy - 0.015, z), rot=(R(-90), 0, 0), seg=8)
    cap(a, (0.0, 0.0, 3.4), 0.5, 2.0, 0.14)
    # billot et hache plantee
    a.cyl("Bark", 0.8, 1.3, (2.6, 0.6, 0.0), seg=10)
    a.cyl("WoodLight", 0.74, 0.04, (2.6, 0.6, 1.3), seg=10)
    a.beam("WoodLight", (2.55, 0.55, 1.35), (2.75, 0.9, 2.9), 0.14, 0.18)
    a.box("Iron", (0.10, 0.55, 0.42), (2.55, 0.5, 1.45), rot=(R(-12), 0, 0))
    # buches fendues (quartiers : prismes triangulaires)
    prof = [(-0.32, 0.0), (0.32, 0.0), (0.0, 0.5)]
    for i, (x, y, rz) in enumerate(((-2.4, -0.6, 10), (-2.0, 0.3, -20), (-2.8, 0.5, 35), (-2.35, 0.0, 80))):
        z = 0.0 if i < 3 else 0.5
        a.prism("WoodLight", prof, 1.5, (x, y, z), rot=(0, 0, R(rz)))
    cols = V.Cols(); cols.add("Horse", (-1.3, -2.3, 0), (1.3, 2.3, 3.4)); cols.add("Block", (1.8, -0.2, 0), (3.4, 1.4, 1.3))
    return dict(cols=cols, markers={}, scan=[],
                groups_doc=["Rondins sur chevalet en X, billot avec hache plantée, quartiers de bûches au sol, neige sur le "
                            "dessus. Modélisé (aucun rondin CC0 léger : `dead_tree_trunk` de Poly Haven pèse 100 000 triangles)."])


def b_crate_stack(a):
    """Pile de caisses : composition des memes scans (crate2, crate1, tonneau, seau) = kit DEC-084."""
    for n in ("crate1", "crate2", "barrel", "bucket"):
        load_scan(n).free()
    d1, d2, db = SCANS["crate1"]["dims_m"], SCANS["crate2"]["dims_m"], SCANS["barrel"]["dims_m"]
    parts = [("crate2", M((-0.30, 0.0, 0.0), rz=R(90))),
             ("crate1", M((-0.30, 0.02, d2[2]), rz=R(6))),
             ("barrel", M((0.68, -0.05, 0.0), rz=R(40))),
             ("bucket", M((0.55, 0.55, 0.0), rz=R(-30)))]
    cap(a, (-0.30 / U, 0.02 / U, (d2[2] + d1[2]) / U - 0.04), d1[0] / 2 / U * 0.8, d1[1] / 2 / U * 0.8, 0.18)
    cap(a, (0.68 / U, -0.05 / U, db[2] / U - 0.05), 0.9, 0.85, 0.2)
    cols = V.Cols()
    cols.add("Crates", ((-0.30 - d2[1] / 2) / U, -d2[0] / 2 / U, 0), ((-0.30 + d2[1] / 2) / U, d2[0] / 2 / U, (d2[2] + d1[2]) / U))
    cols.add("Barrel", ((0.68 - db[0] / 2) / U, (-0.05 - db[1] / 2) / U, 0), ((0.68 + db[0] / 2) / U, (-0.05 + db[1] / 2) / U, db[2] / U))
    return dict(cols=cols, markers={}, scan=parts,
                groups_doc=["Composition du kit (DEC-084) : caisses `wooden_crate_02` et `wooden_crate_01` empilées, tonneau, "
                            "seau ; une seule MeshPart texturée (même atlas), neige sur le dessus. Exemple de combinaison : "
                            "d'autres piles se composent dans Studio avec les modèles seuls."])


PROPS = [
    dict(name="MET_Prop_Barrel_A", file="barrel_a", builder=b_barrel, budget=800),
    dict(name="MET_Prop_Crate_A", file="crate_a", builder=b_crate("crate1"), budget=800),
    dict(name="MET_Prop_Crate_B", file="crate_b", builder=b_crate("crate2"), budget=800),
    dict(name="MET_Prop_Bucket_A", file="bucket_a", builder=b_bucket, budget=600),
    dict(name="MET_Prop_CheeseBoxes_A", file="cheese_boxes_a", builder=b_cheese, budget=600),
    dict(name="MET_Prop_Sled_A", file="sled_a", builder=b_sled, budget=600),
    dict(name="MET_Prop_HandCart_A", file="hand_cart_a", builder=b_handcart, budget=800),
    dict(name="MET_Prop_LogHorse_A", file="log_horse_a", builder=b_logs, budget=800),
    dict(name="MET_Prop_CrateStack_A", file="crate_stack_a", builder=b_crate_stack, budget=2000),
]


# =========================================================================================================
# 6. Construction, recentrage, export, relecture
def recenter(objs, cols):
    mn, mx = K.world_bbox(objs)
    off = Vector((-(mn.x + mx.x) / 2, -(mn.y + mx.y) / 2, -mn.z))
    if off.length > 1e-6:
        for o in objs:
            o.data.transform(Matrix.Translation(off))
        for c in cols:
            c["c"] = c["c"] + off / U
    return off


def build_all(coll_parent):
    built = []
    for p in PROPS:
        coll = bpy.data.collections.new(p["name"])
        coll_parent.children.link(coll)
        a = V.VAsset(p["name"])
        info = p["builder"](a) or {}
        objs = []
        if a.bms:
            V.to_metres(a)
            objs += V.build_objects(a, coll)
        if info.get("scan"):
            objs.append(scan_object(p["name"], info["scan"], coll))
        off = recenter(objs, info.get("cols", []))
        tris = sum(K.tri_count(o) for o in objs)
        mn, mx = V.bbox_studs(objs)
        print(f"BUILT {p['name']} tris={tris} parts={len(objs)} recenter_m=({off.x:.3f}, {off.y:.3f}, {off.z:.3f}) "
              f"size_studio=({mx.x - mn.x:.2f}, {mx.z - mn.z:.2f}, {mx.y - mn.y:.2f})", flush=True)
        built.append(dict(spec=p, objs=objs, info=info, tris=tris, bbox=(mn, mx)))
    return built


def atlas_material():
    m = bpy.data.materials.new("M_Scan_Atlas")
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")

    def img(k, color):
        im = bpy.data.images.load(ATLAS[k], check_existing=True)
        if not color:
            im.colorspace_settings.name = "Non-Color"
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = im
        return n
    nt.links.new(img("color", True).outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(img("roughness", False).outputs["Color"], bsdf.inputs["Roughness"])
    nt.links.new(img("metalness", False).outputs["Color"], bsdf.inputs["Metallic"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(img("normal", False).outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def preview_materials(objs):
    pbr = {k: V.make_pbr(root, k) for k in ("WoodDark", "WoodLight", "Stone")}
    sm = atlas_material()
    for o in objs:
        k = o.name.rsplit("_", 1)[-1]
        if k in pbr:
            o.data.materials[0] = pbr[k]
        elif k == "Scan":
            o.data.materials[0] = sm


def swatch_material(tid):
    d = os.path.join(root, "assets", "textures", "polyhaven", tid)
    m = bpy.data.materials.new(f"M_{tid}_swatch")
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")

    def img(kind, color):
        im = bpy.data.images.load(os.path.join(d, f"{tid}_{kind}_1k_met.png"), check_existing=True)
        if not color:
            im.colorspace_settings.name = "Non-Color"
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = im
        return n
    nt.links.new(img("diff", True).outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(img("rough", False).outputs["Color"], bsdf.inputs["Roughness"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(img("nor_gl", False).outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def swatch_wall(coll):
    """Pan de mur crepi (4 x 3 m, 1 image = 1,8 m) sous un debord de toit en planches (1 image = 2 m) : rendu seulement."""
    objs = []
    for tid, verts, real in (("white_stucco_02", [(-2, 0, 0), (2, 0, 0), (2, 0, 3), (-2, 0, 3)], 1.8),
                             ("dark_planks", [(-2.3, 0, 3.0), (2.3, 0, 3.0), (2.3, 1.2, 3.35), (-2.3, 1.2, 3.35)], 2.0)):
        me = bpy.data.meshes.new(f"Swatch_{tid}")
        me.from_pydata(verts, [], [(0, 1, 2, 3)] if tid == "white_stucco_02" else [(3, 2, 1, 0)])
        uv = me.uv_layers.new()
        for li, lp in enumerate(me.loops):
            c = Vector(verts[lp.vertex_index])
            uv.data[li].uv = (c.x / real, (c.z if tid == "white_stucco_02" else c.y) / real)
        me.materials.append(swatch_material(tid))
        ob = bpy.data.objects.new(f"Swatch_{tid}", me)
        ob.location = (0, 0.6, 0)
        coll.objects.link(ob)
        objs.append(ob)
    return objs


def load_rgba(p):
    return img_to_np(p)


def render_sheet(sc, built):
    allobjs = [o for b in built for o in b["objs"]]
    preview_materials(allobjs)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    sw = swatch_wall(prev)
    tiles = []
    for b in built + [None]:
        for bb in built:
            for o in bb["objs"]:
                o.hide_render = bb is not b
        for o in sw:
            o.hide_render = b is not None
        if b is None:
            for o in ref:
                o.location = (2.8, -1.2, 0)
            fmn, fmx = (-2.5 / U, -1.5 / U, 0.0), (3.5 / U, 1.5 / U, 3.4 / U)
            tag = "swatch"
            view = (0.35, -1.0, 0.25)
        else:
            mn, mx = b["bbox"]
            px = mx.x + 1.6
            for o in ref:
                o.location = (px * U, (mn.y + mx.y) / 2 * U, 0)
            fmn, fmx = (mn.x, mn.y, 0.0), (px + 1.0, mx.y, max(mx.z, 5.0))
            tag = b["spec"]["file"]
            view = (0.95, 1.25, 0.6)
        p = V.render_views(root, sc, fmn, fmx, [("v", view, 50)], os.path.join(MDIR, f"props_tmp_{tag}"),
                           res=(520, 380), samples=24, zoom=1.12)
        tiles.append(p[0])
    imgs = [load_rgba(p) for p in tiles]
    h, w = imgs[0].shape[:2]
    cols_n, gap = 5, 6
    rows_n = (len(imgs) + cols_n - 1) // cols_n
    Wc, Hc = cols_n * w + (cols_n - 1) * gap, rows_n * h + (rows_n - 1) * gap
    canvas = np.ones((Hc, Wc, 4), dtype=np.float32)
    for i, im in enumerate(imgs):
        r_, c_ = divmod(i, cols_n)
        y0 = Hc - (r_ + 1) * h - r_ * gap
        x0 = c_ * (w + gap)
        canvas[y0:y0 + h, x0:x0 + w] = im
    out = os.path.join(MDIR, "kit_village_props_sheet.png")
    np_to_png(canvas, out)
    for p in tiles:
        try:
            os.remove(p)
        except OSError:
            pass
    for o in allobjs:
        o.hide_render = False
    for o in ref + sw:
        bpy.data.objects.remove(o, do_unlink=True)
    print(f"SHEET {out} {Wc}x{Hc} ordre : " + ", ".join(b["spec"]["name"] for b in built) + ", nuancier enduit + planches", flush=True)
    return ["assets/models/kit_village_props/kit_village_props_sheet.png"]


def patch_finish(path, entries):
    """Ajoute les cartes de l'atlas (4 images, IDs a remplir) et le MetalnessMap au script de finition genere."""
    with open(path, encoding="utf-8") as f:
        s = f.read()
    for key, line in entries.items():
        old = next(l for l in s.split("\n") if l.startswith(f"\t{key} = {{ \"rbxassetid://"))
        s = s.replace(old, line)
    s = s.replace("\t\t\tif ids and not part:FindFirstChildOfClass(\"SurfaceAppearance\") then",
                  "\t\t\tif ids and ids[1] == \"\" then\n"
                  "\t\t\t\twarn(`[MET] {part.Name} : images de la clé {key} pas encore envoyées (IDs vides dans MAPS)`)\n"
                  "\t\t\telseif ids and not part:FindFirstChildOfClass(\"SurfaceAppearance\") then")
    s = s.replace("\t\t\t\t\tsa.RoughnessMap = ids[3]\n",
                  "\t\t\t\t\tsa.RoughnessMap = ids[3]\n\t\t\t\t\tif ids[4] and ids[4] ~= \"\" then\n"
                  "\t\t\t\t\t\tsa.MetalnessMap = ids[4]\n\t\t\t\t\tend\n")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(s)


def main():
    tex_info = convert_village_textures()
    atlas_info = build_atlas()
    sc = K.reset_scene()
    top = bpy.data.collections.new("MET_kit_village_props")
    sc.collection.children.link(top)
    built = build_all(top)
    for b in built:
        b["fbx_rel"] = f"assets/models/kit_village_props/{b['spec']['file']}.fbx"
        V.export_fbx(b["objs"], os.path.join(root, b["fbx_rel"]))
    renders = render_sheet(sc, built) if DO_RENDER else []
    blend_rel = "assets/blender/kit_village_props/kit_village_props.blend"
    V.save_blend(os.path.join(root, blend_rel))
    models, ok_all = [], True
    for b in built:
        s = b["spec"]
        rr = V.reread(os.path.join(root, b["fbx_rel"]))
        ok = rr["triangles"] == b["tris"] and rr["triangles"] <= s["budget"] and not rr["below_ground"]
        ok_all &= ok
        print(f"FBX_REREAD {s['name']} tris={rr['triangles']} parts={len(rr['parts'])} size_studio={rr['size_studio']} "
              f"budget={s['budget']} ok={ok}", flush=True)
        info = b["info"]
        models.append(dict(name=s["name"], folder=FOLDER, fbx=b["fbx_rel"], fbx_kb=os.path.getsize(os.path.join(root, b["fbx_rel"])) // 1024,
                           budget=s["budget"], rr=rr, cols=info.get("cols", V.Cols()), markers={}, hidden_groups=[], attrs={},
                           groups_doc=info.get("groups_doc", []), size=rr["size_studio"], parts=len(rr["parts"]),
                           sleep_glass=False, transp={}))
        with open(os.path.join(MDIR, f"{s['file']}_parts.json"), "w", encoding="utf-8") as f:
            json.dump(dict(name=s["name"], triangles=rr["triangles"], parts=rr["parts"], size_studio=rr["size_studio"],
                           colliders=[c["name"] for c in info.get("cols", [])], date=V.TODAY), f, indent=1, ensure_ascii=False)
    finish = "finish_kit_village_props_studio.luau"
    fpath = os.path.join(root, "tools", "blender", finish)
    V.write_finish(fpath, "kit village, accessoires de rue", models, SCRIPT)
    patch_finish(fpath, {"Scan": "\tScan = { \"\", \"\", \"\", \"\" }, -- met_props_atlas (couleur, normale OpenGL, rugosité, "
                                 "métal) : coller ici les 4 IDs après l'envoi des images"})
    # --- fiche d'import ---------------------------------------------------------------------------------------
    secs = []
    L = ["| Accessoire | Source | Auteur(s) | Licence | Triangles d'origine → livrés |", "|---|---|---|---|---|"]
    src_of = {"MET_Prop_Barrel_A": ["barrel"], "MET_Prop_Crate_A": ["crate1"], "MET_Prop_Crate_B": ["crate2"],
              "MET_Prop_Bucket_A": ["bucket"], "MET_Prop_CheeseBoxes_A": ["cheese"], "MET_Prop_CrateStack_A": ["crate2", "crate1", "barrel", "bucket"]}
    authors = {}
    for k, v in SCANS.items():
        with open(os.path.join(TP, "polyhaven", v["id"], "polyhaven_info.json"), encoding="utf-8") as f:
            authors[k] = ", ".join(json.load(f).get("authors", {}).keys())
    for m in models:
        if m["name"] in src_of:
            ks = src_of[m["name"]]
            src = " + ".join(f"Poly Haven [`{SCANS[k]['id']}`](https://polyhaven.com/a/{SCANS[k]['id']})" for k in ks)
            au = " ; ".join(authors[k] for k in ks)
            orig = " + ".join(str(SCANS[k].get("src_tris")) for k in ks)
            L.append(f"| `{m['name']}` | {src} | {au} | CC0 | {orig} → {m['rr']['triangles']} |")
        elif m["name"] == "MET_Prop_Sled_A":
            L.append(f"| `{m['name']}` | Kenney [Holiday Kit](https://kenney.nl/assets/holiday-kit) (`sled.glb`) | Kenney | CC0 | 236 → {m['rr']['triangles']} |")
        else:
            L.append(f"| `{m['name']}` | modélisé par le script (aucune ressource CC0 légère) | MET | — | — → {m['rr']['triangles']} |")
    L += ["", "Licences et tailles réelles des téléchargements : `assets/thirdparty/LICENSES.md`. Marquages effacés des scans (DEC-050) : "
          f"monogramme de `wooden_crate_02` ({SCANS['crate2'].get('marks_px', 0)} px), tampons et nom rouges de `CheeseBox_01` "
          f"({SCANS['cheese'].get('marks_px', 0)} px) ; aucun texte ni marque ne reste."]
    secs.append(("Sources et licences", L))
    L = ["Une seule SurfaceAppearance partagée par toutes les pièces `_Scan` (5 scans dans un atlas 1024 px, régions 512 × 512 et "
         "512 × 256, marge de 4 px) : **4 images à envoyer une fois** pour tout le lot, puis coller les IDs dans `MAPS.Scan` du "
         "script de finition (laissé vide : la finition avertit au lieu de poser une image absente).", "",
         "| Carte | Fichier | Réglage |", "|---|---|---|",
         f"| ColorMap | `{os.path.relpath(ATLAS['color'], root).replace(os.sep, '/')}` | sRGB ; teinte rapprochée de `WoodLight` "
         f"(gain par canal, luminosité gardée) ; **{int(AO_IN_COLOR * 100)} % de l'occlusion du scan multipliée dans la couleur** "
         "(Roblox n'a pas de carte AO, adaptations-roblox-realisme §2) |",
         f"| NormalMap | `{os.path.relpath(ATLAS['normal'], root).replace(os.sep, '/')}` | OpenGL (convention du projet) |",
         f"| RoughnessMap | `{os.path.relpath(ATLAS['roughness'], root).replace(os.sep, '/')}` | canal G de l'ARM du scan |",
         f"| MetalnessMap | `{os.path.relpath(ATLAS['metalness'], root).replace(os.sep, '/')}` | canal B de l'ARM (cercles de fer "
         "du tonneau et du seau, ferrures des caisses) |", "",
         "Les autres pièces (`_Snow`, `_WoodLight`, `_Timber`, `_Iron`, `_Steel`, `_Bark`, `_Red`) suivent la palette ; "
         "`_WoodLight` reçoit `rough_wood` déjà envoyé (aucun nouvel envoi)."]
    secs.append(("Atlas des scans (SurfaceAppearance)", L))
    L = ["Copies prêtes pour Roblox (1024 px, RVB 8 bits, sans alpha), originaux dans `assets/thirdparty/polyhaven/<id>/` :", "",
         "| Texture | Clé visée | Taille réelle d'une image | Couleur moyenne (scan → copie) | Fichiers | Usage |", "|---|---|---|---|---|---|"]
    for t in tex_info:
        L.append(f"| `{t['id']}` | `{t['key']}` | {V.fr(t['real'])} m = {t['real'] / U:.1f} studs | #{t['src_mean']} → #{t['out_mean']} | "
                 + ", ".join(f"`{x.rsplit('/', 1)[-1]}`" for x in t["files"]) + f" | {t['use']} |")
    L += ["", "**3 envois d'images par texture** (type Image). Branchement dans le kit village (`model_kit_village.py`, table `TEX` "
          "de `village_kit.py`) : ajouter `Plaster` → `white_stucco_02` (UV à 1,8 m) et une clé de sous-face de toit → "
          "`dark_planks` (UV à 2,0 m, planches le long du faîtage), puis régénérer : prochaine passe du kit, non faite ici."]
    secs.append(("Textures du village (enduit, planches de toit)", L))
    L = ["Les accessoires se combinent sans nouveau maillage (DEC-084) : ils partagent l'atlas, se posent au sol (pivot au centre de "
         "la boîte, au sol) et se tournent librement.",
         "- **Étal de la fromagerie** : `CheeseBoxes_A` sur `Crate_B` (dessus à 1,66 stud) devant une vitrine `MET_KitV_Wall_*_Shop`.",
         "- **Cour de ferme / bûcher** : `LogHorse_A` + `HandCart_A` (bidons) + `Bucket_A` contre un mur `MET_KitV_Wall_Stone_*`.",
         "- **Livraison de l'auberge** : `CrateStack_A`, ou `Barrel_A` + 2 `Crate_A` tournées de 90° l'une sur l'autre.",
         "- **Fête d'hiver** : `Sled_A` + `Barrel_A` (mange-debout) + guirlande `MET_KitV_*Garland*`.",
         "- Chaque accessoire seul : 1 à 5 MeshParts (Art Bible §23)."]
    secs.append(("Combinaisons proposées", L))
    d = dict(title="Kit village n° 1 bis : accessoires de rue (ressources CC0)", script=SCRIPT, blend=blend_rel, models=models,
             renders=renders, finish=finish,
             intro=["Commande du Studio Director (2026-12-09, DEC-083, DEC-085) : ressources CC0 validées par le créateur, premier "
                    "lot utile pour le village : textures d'enduit et de toit converties pour Roblox, 9 accessoires de rue "
                    "(tonneau, caisses, seau, boîtes à fromage, luge, charrette, bûches, pile de caisses) recolorés, décimés, "
                    "exportés. Planche : silhouette d'avatar de 5 studs à côté de chaque accessoire, et nuancier enduit + planches.",
                    "", "Statut honnête : **généré + exporté + FBX relu dans Blender** (exécuté localement). Rien n'est importé, rien "
                    "n'est vérifié en jeu. Le pack Quaternius n'a **pas** été téléchargé (voir LICENSES.md)."],
             sections=secs,
             limits=["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
                     "Décimation forte des scans (×10 à ×20) : silhouettes gardées, petits détails (anse du seau, chevalet du "
                     "tonneau) un peu facettés de près ; la normale du scan garde le relief.",
                     "Atlas : 512 px par scan (256 en hauteur pour le seau et les boîtes à fromage) : assez pour des objets de 0,2 à "
                     "1,2 m vus à hauteur d'avatar ; à monter à 1 024 seulement si un gros plan l'exige.",
                     "Les textures `white_stucco_02` et `dark_planks` sont prêtes mais pas encore branchées dans les murs et toits du "
                     "kit village (passe suivante, accord du Studio Director).",
                     "Charrette et bûches modélisées : le Medieval Village MegaKit de Quaternius aurait pu les fournir, mais son "
                     "téléchargement passe par itch.io (fenêtre d'achat « prix libre »)."])
    V.write_fiche(os.path.join(root, "docs", "reports", f"import-kit-village-props-{V.TODAY}.md"), d)
    summary = dict(date=V.TODAY, textures=tex_info, atlas=atlas_info, scans={k: dict(id=v["id"], src_tris=v.get("src_tris"),
                   dims_m=v.get("dims_m")) for k, v in SCANS.items()},
                   models=[dict(name=m["name"], tris=m["rr"]["triangles"], parts=len(m["rr"]["parts"]), size_studio=m["rr"]["size_studio"],
                                fbx=m["fbx"], fbx_kb=m["fbx_kb"]) for m in models], renders=renders, blend=blend_rel, finish=finish)
    with open(os.path.join(MDIR, "kit_village_props_summary.json"), "w", encoding="utf-8") as f:
        json.dump(summary, f, indent=1, ensure_ascii=False)
    print(f"PIPELINE_DONE kit_village_props ok={ok_all} total_tris={sum(m['rr']['triangles'] for m in models)}", flush=True)


main()
