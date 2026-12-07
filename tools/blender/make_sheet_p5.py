# make_sheet_p5.py : planche de controle du lot P5 (plaques d'Emile, guidage, couvre-chefs). Proprietaire : art-blender-artist.
# Usage : blender --background --factory-startup --python tools/blender/make_sheet_p5.py -- <racine> [sortie.png]
# Sortie par defaut : docs/reports/art-plaques-tenues-2026-12-07.png (4 vues EEVEE assemblees 2 x 2, rien n'est exporte).
# Les couleurs d'etat sont celles de l'Art Bible §29 (posees ici sur des copies de rendu, comme le fera le code).
import bpy, sys, os, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import met_kit as K
import assets_p5  # noqa: F401 (enregistrement)
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv else os.getcwd())
out = argv[1] if len(argv) > 1 else os.path.join(root, "docs", "reports", "art-plaques-tenues-2026-12-07.png")
tmp_dir = os.path.join(os.environ.get("TEMP", root), "met_sheet_p5")
os.makedirs(tmp_dir, exist_ok=True)
U = K.STUD
PW, PH = 1200, 750


def mat(name, hx, emit=0.0, rough=0.6, metal=0.0, alpha=1.0):
    mt = bpy.data.materials.new(name)
    try:
        mt.use_nodes = True
    except Exception:
        pass
    b = mt.node_tree.nodes.get("Principled BSDF")
    col = (*K.hex_rgb(hx), 1.0)
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit > 0:
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = emit
    if alpha < 1.0:
        b.inputs["Alpha"].default_value = alpha
        try:
            mt.surface_render_method = "BLENDED"
        except Exception:
            pass
    mt.diffuse_color = col
    return mt


def build(aid, loc=(0, 0, 0), rotz=0.0, over=None, hide=()):
    """Construit un asset du registre ; over = {cle: materiau} ; hide = cles non montrees."""
    info = K.REGISTRY[aid]
    a = K.Asset(info["name"])
    info["fn"](a)
    objs = a.build_objects()
    keep = []
    for o in objs:
        key = o.name.split(".")[0].rsplit("_", 1)[1]
        if key in hide:
            bpy.data.objects.remove(o)
            continue
        if over and key in over:
            o.data.materials[0] = over[key]
        o.location = loc
        o.rotation_euler = (0, 0, rotz)
        keep.append(o)
    return keep


def label(text, loc, size, vertical=True, rotz=math.pi, color="1B2A4E"):
    cu = bpy.data.curves.new("T", "FONT")
    cu.body = text
    cu.size = size
    cu.align_x = "CENTER"
    ob = bpy.data.objects.new("Label", cu)
    ob.location = loc
    ob.rotation_euler = (math.pi / 2 if vertical else 0, 0, rotz)
    cu.materials.append(mat("M_Label", color, rough=0.9))
    ob.visible_shadow = False
    bpy.context.scene.collection.objects.link(ob)
    return ob


def camera(loc, target, lens=40, ortho=None):
    cd = bpy.data.cameras.new("Cam")
    cd.lens = lens
    cd.clip_start = 0.05
    cd.clip_end = 500
    if ortho:
        cd.type = "ORTHO"
        cd.ortho_scale = ortho
    cam = bpy.data.objects.new("Cam", cd)
    cam.location = loc
    cam.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(cam)
    bpy.context.scene.camera = cam
    return cam


def title(cam, text):
    """Titre colle au coin haut gauche de l'image (texte enfant de la camera)."""
    cd = cam.data
    d = 0.3
    hw = (cd.ortho_scale / 2) if cd.type == "ORTHO" else d * 18 / cd.lens
    hh = hw * PH / PW
    cu = bpy.data.curves.new("Title", "FONT")
    cu.body = text
    cu.size = hw * 0.055
    ob = bpy.data.objects.new("Title", cu)
    ob.parent = cam
    ob.location = (-hw * 0.96, hh * 0.86, -d)
    cu.materials.append(mat("M_Title", "1B2A4E", emit=0.0, rough=1.0))
    bpy.context.scene.collection.objects.link(ob)


def mannequin(x, y, rotz=0.0):
    a = K.Asset("Scale")
    s = U
    a.box("Concrete", (2 * s, 1 * s, 2 * s), (0, 0, 1 * s))
    a.box("Concrete", (2 * s, 1 * s, 2 * s), (0, 0, 3 * s))
    a.box("Concrete", (1 * s, 1 * s, 2 * s), (-1.5 * s, 0, 3 * s))
    a.box("Concrete", (1 * s, 1 * s, 2 * s), (1.5 * s, 0, 3 * s))
    a.box("Concrete", (1.2 * s, 1.2 * s, 1.2 * s), (0, 0, 4.6 * s), bevel=0.2 * s)
    for o in a.build_objects():
        o.location = (x, y, 0)
        o.rotation_euler = (0, 0, rotz)


def point_light(loc, energy=25.0, hx="FFB65C", radius=0.05):
    ld = bpy.data.lights.new("Lamp", "POINT")
    ld.energy = energy
    ld.color = K.hex_rgb(hx)
    ld.shadow_soft_size = radius
    ob = bpy.data.objects.new("Lamp", ld)
    ob.location = loc
    bpy.context.scene.collection.objects.link(ob)


def scene_base(ground=200.0):
    sc = K.reset_scene()
    K.setup_render(sc, res=(PW, PH), samples=32)
    g = K.add_ground(sc, ground)
    g.data.materials[0] = mat("M_Snow", "F4F7FB", rough=0.9)
    return sc


# Etats de la plaque (Art Bible §29)
def states():
    return {
        "Locked": dict(over={"WoodLight": mat("Wl", "7C879B", rough=0.8), "Light": mat("Lo", "2B3A4F", rough=0.1)},
                       hide=("Ring",), lamp=False),
        "TooExpensive": dict(over={"Ring": mat("Rg", "FFC857", emit=0.8, alpha=0.45),
                                   "Light": mat("Lo2", "2B3A4F", rough=0.1)}, hide=(), lamp=False),
        "Ready": dict(over={"Ring": mat("Rr", "6EE09A", emit=1.0)}, hide=(), lamp=True),
        "Holding": dict(over={"Ring": mat("Rh", "FFB65C", emit=1.0)}, hide=(), lamp=True),
    }


SINK = -0.25 * U  # bas de la dalle 0,25 stud sous la neige
LANTERN_Z = 4.71 * U + SINK


def pad(aid, x, y, state, rotz=0.0):
    st = states()[state]
    build(aid, (x, y, SINK), rotz, st["over"], st["hide"])
    if st["lamp"]:
        h = (3.0 if aid == "pad_small" else 4.0) + 0.8 / math.sqrt(2)
        corners = [(-1, -1)] if aid == "pad_small" else [(-1, -1), (1, -1)]
        for sx, sy in corners:
            point_light((x + sx * h * U, y + sy * h * U, LANTERN_Z), energy=18)


def render(sc, name):
    p = os.path.join(tmp_dir, name + ".png")
    K.render_to(sc, p)
    return p


panels = []

# ---- A. Les etats de la plaque, vue 3/4 ------------------------------------------------------------------
sc = scene_base()
xs = [0.0, -9.0, -18.0, -27.0, -37.5]  # camera cote +Y : l'image va vers -X
for x, stt in zip(xs[:4], ("Locked", "TooExpensive", "Ready", "Holding")):
    pad("pad_small", x * U, 0, stt)
pad("pad_work", xs[4] * U, 0, "Ready")
mannequin(-22.5 * U, 1.0 * U, rotz=math.radians(-20))
for x, t in zip(xs, ("Verrouillée", "Trop cher", "Disponible", "Achat en cours", "Chantier 8 × 8")):
    label(t, (x * U, 5.6 * U, 0.02), 0.95 * U, vertical=False)
cam = camera((-18.75 * U, 29 * U, 23 * U), (-18.75 * U, 0.5 * U, 0.0), lens=24)
title(cam, "A. Plaque d'Émile : les états (petit plus 6 × 6, chantier 8 × 8)")
panels.append(render(sc, "A"))

# ---- B. Vue de dessus a l'echelle ------------------------------------------------------------------------
sc = scene_base()
pad("pad_small", -6.5 * U, 0, "Ready")
pad("pad_work", 6.5 * U, 0, "Ready")
build("pad_footprint", (-1.4 * U, 7.6 * U, 0.05 * U), math.pi, {"Glow": mat("G", "6FD0FF", emit=1.0),
                                                                    "Night": mat("N", "1B2A4E", alpha=0.6)})
build("pad_footprint", (0.2 * U, 9.2 * U, 0.05 * U), math.pi, {"Glow": mat("G2", "6FD0FF", emit=1.0),
                                                                   "Night": mat("N2", "1B2A4E", alpha=0.6)})
build("pad_guide_arrow", (2.6 * U, 8.4 * U, 0.05 * U), math.pi, {"Glow": mat("G3", "6FD0FF", emit=1.0),
                                                                     "Night": mat("N3", "1B2A4E", alpha=0.6)})
label("6 × 6 studs", (-6.5 * U, 5.3 * U, 0.02), 0.8 * U, vertical=False)
label("8 × 8 studs", (6.5 * U, 6.0 * U, 0.02), 0.8 * U, vertical=False)
label("empreintes 1,1 × 1,8 + contour Nuit, flèche de fin", (0.6 * U, 11.6 * U, 0.02), 0.6 * U, vertical=False)
cam = camera((0.5 * U, 2.0 * U, 60 * U), (0.5 * U, 2.0 * U, 0), ortho=27 * U)
cam.rotation_euler = (0, 0, math.pi)
title(cam, "B. Vue de dessus, même échelle (avant des plaques en bas)")
panels.append(render(sc, "B"))

# ---- C. Le chemin d'empreintes vers la plaque disponible --------------------------------------------------
sc = scene_base()
pad("pad_small", 0, 0, "Ready")
n = 7
y0 = 3.0 + 2.4
for k in range(n):
    y = y0 + 3.5 * k
    x = 0.6 * (1 if k % 2 else -1) + 0.25 * k
    t = 0.3 + 0.2 * math.sin(2 * math.pi * (0.35 / 1.2 - (n - 1 - k) / 6))
    if k >= n - 2:
        t += 0.3
    over = {"Glow": mat(f"Gk{k}", "6FD0FF", emit=1.0, alpha=max(0.05, 1 - t)), "Night": mat(f"Nk{k}", "1B2A4E", alpha=0.6)}
    rot = math.pi + math.atan2(0.25, 3.5)
    if k == 0:
        build("pad_guide_arrow", (x * U, y * U, 0.05 * U), rot, over)
    else:
        build("pad_footprint", (x * U, y * U, 0.05 * U), rot, over)
mannequin((0.25 * n + 0.6) * U, (y0 + 3.5 * n + 0.5) * U, rotz=math.pi + 0.1)
cam = camera((7 * U, (y0 + 3.5 * n + 12) * U, 15 * U), (0.5 * U, 12 * U, 0.0), lens=28)
title(cam, "C. Guidage : empreintes Lueur + contour Nuit, flèche de fin")
panels.append(render(sc, "C"))

# ---- D. Couvre-chefs sur des bustes R15 (tete 1,2 stud) ---------------------------------------------------
sc = scene_base()
Z0 = assets_p5.Z0 * U


def head_proxy(x, y, hc, skin, rotz):
    bm_me = bpy.data.meshes.new("Head")
    import bmesh
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=14, radius=1.0)
    for v in bm.verts:
        c = v.co
        s = (abs(c.x) ** 3 + abs(c.y) ** 3 + abs(c.z) ** 3) ** (1 / 3)
        v.co = c / s * 0.6 * U
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(bm_me)
    ob = bpy.data.objects.new("Head", bm_me)
    bm_me.materials.append(mat("Skin", skin, rough=0.55))
    ob.location = (x, y, hc)
    ob.rotation_euler = (0, 0, rotz)
    sc.collection.objects.link(ob)
    a = K.Asset("Face")
    for sx in (-1, 1):
        a.box("PisteBlack", (0.1 * U, 0.04 * U, 0.16 * U), (sx * 0.2 * U, 0.6 * U, 0.08 * U))
    for o in a.build_objects():
        o.location = (x, y, hc)
        o.rotation_euler = (0, 0, rotz)


busts = [
    ("Pisteur", "C8282E", "E0B48C", [("char_helmet", {"Red": mat("h1", "C8282E", rough=0.35)})]),
    ("Moniteur", "2F6FD6", "8D5A3B", [("char_helmet", {"Red": mat("h2", "2F6FD6", rough=0.35)}),
                                      ("char_goggles", {"GlassDark": mat("l2", "2F6FD6", rough=0.05, metal=0.6)})]),
    ("Dameuse", "8E959C", "C68E63", [("char_helmet", {"Red": mat("h3", "3B3F46", rough=0.4)}), ("char_goggles", {})]),
    ("Perchman", "E8772E", "F1C9A5", [("char_beanie", {"Fabric": mat("b4", "E8772E", rough=0.95)}, ("Yellow",))]),
    ("Léa (guichet)", "1B2A4E", "B57A50", [("char_beanie", {"Fabric": mat("b5", "C8282E", rough=0.95)})]),
    ("Location", "1B2A4E", "6B4430", [("char_beanie", {"Fabric": mat("b6", "2F6FD6", rough=0.95)}, ("Yellow",))]),
]
sp = 2.9
for i, (name, jacket, skin, wear) in enumerate(busts):
    x = -(i - 2.5) * sp * U
    rotz = math.radians(28)
    torso_top = 2.0 * U
    a = K.Asset("Bust")
    a.box("Concrete", (2 * U, 1 * U, 2 * U), (0, 0, 1 * U), bevel=0.05 * U)
    a.box("Concrete", (2.4 * U, 1.05 * U, 0.25 * U), (0, 0, 1.95 * U), bevel=0.05 * U)
    for o in a.build_objects():
        o.data.materials[0] = mat("J" + str(i), jacket, rough=0.8)
        o.location = (x, 0, 0)
        o.rotation_euler = (0, 0, rotz)
    hc = torso_top + 0.65 * U
    head_proxy(x, 0, hc, skin, rotz)
    for item in wear:
        aid, over = item[0], item[1]
        hide = item[2] if len(item) > 2 else ()
        build(aid, (x, 0, hc - Z0), rotz, over, hide)
    label(name, (x, 1.4 * U, 0.02), 0.5 * U, vertical=False)
cam = camera((-1.0 * U, 20 * U, 7.0 * U), (0.0, 0, 2.2 * U), lens=40)
title(cam, "D. Couvre-chefs : casque, masque, bonnet (crayon de Léa)")
panels.append(render(sc, "D"))

# ---- Assemblage 2 x 2 ------------------------------------------------------------------------------------
W, H = PW * 2, PH * 2
sheet = np.ones((H, W, 4), dtype=np.float32)
order = [(0, 1), (1, 1), (0, 0), (1, 0)]  # (colonne, rangee depuis le bas) : A en haut a gauche
for p, (cx, ry) in zip(panels, order):
    img = bpy.data.images.load(p)
    px = np.empty(PW * PH * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    sheet[ry * PH:(ry + 1) * PH, cx * PW:(cx + 1) * PW, :] = px.reshape(PH, PW, 4)
# filets de separation (Nuit)
night = np.array([*[int("1B2A4E"[i:i + 2], 16) / 255 for i in (0, 2, 4)], 1.0], dtype=np.float32)
sheet[PH - 2:PH + 2, :, :] = night
sheet[:, PW - 2:PW + 2, :] = night
res = bpy.data.images.new("Sheet", W, H, alpha=False)
res.pixels.foreach_set(sheet.ravel())
os.makedirs(os.path.dirname(out), exist_ok=True)
res.filepath_raw = out
res.file_format = "PNG"
res.save()
print("SHEET_P5 " + out, flush=True)
