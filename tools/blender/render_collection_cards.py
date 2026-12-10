# render_collection_cards.py : CARTES 512 x 512 (fond transparent, cadrage 3/4) des objets de collection qui ont DEJA un
# modele dans le depot (FBX relus, rien n'est remodele), pour la future bande d'ouverture des coffres : les 21 objets
# importes des lots 1 et 2 de la collection et les 3 Mythiques et Divins deja modelises (compagnons, traineau).
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien telecharge.
# Usage : blender --background --factory-startup --python tools/blender/render_collection_cards.py -- <racine> [Id ...]
# Produit : assets/icons/collection/<Id>.png (meme cadrage et meme eclairage que les cartes du lot M1,
#   tools/blender/model_collection_lotM1.py). Les objets nouvellement modelises ont leur carte dans leur script de lot.
#
# Materiaux d'apercu : couleur de la cle de palette (fin du nom de la piece), recoltee dans les tables de palette des
# scripts du depot ; peau peinte des compagnons (image du depot) ; Neon en emission ; Ice/Glass translucides ; textures
# deja envoyees (WoodDark, WoodLight, Stone). Sur la carte, la piece `_Aurora` des Divins montre les 7 cles de
# l'arc-en-ciel dore (instantane de l'animation, Art Bible §47.2). Facades : l'habillage est montre sur son batiment.
import bpy, sys, os, math, ast, re
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
import village_kit as V
import tex_tools as T

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
ONLY = set(argv[1:])
U = V.U

# --- couleurs des cles : recoltees (ast, sans executer) dans les tables de palette des scripts du depot ; priorite :
# scripts propres a l'objet (`keys_from`), lots de la collection, met_kit.PALETTE, puis tous les autres scripts.
HEX = re.compile(r"^[0-9A-Fa-f]{6}$")
LOTS = ["model_collection_lot1.py", "model_collection_lot2.py", "model_collection_lot3.py", "model_collection_lotM1.py",
        "model_collection_lotM2.py"]
_HARV = {}
_CACHE = {}


def harvest(fname):
    if fname in _HARV:
        return _HARV[fname]
    out = {}
    path = os.path.join(HERE, fname)
    try:
        tree = ast.parse(open(path, encoding="utf-8").read())
    except (OSError, SyntaxError, UnicodeDecodeError):
        _HARV[fname] = out
        return out
    for node in ast.walk(tree):
        if not isinstance(node, ast.Dict):
            continue
        for k, v in zip(node.keys, node.values):
            if (isinstance(k, ast.Constant) and isinstance(k.value, str) and isinstance(v, ast.Tuple) and len(v.elts) >= 2
                    and all(isinstance(e, ast.Constant) for e in v.elts[:2]) and isinstance(v.elts[0].value, str)
                    and HEX.match(v.elts[0].value) and isinstance(v.elts[1].value, str)):
                out.setdefault(k.value, (v.elts[0].value, v.elts[1].value))
    _HARV[fname] = out
    return out


def colours(first=()):
    key = tuple(first)
    if key in _CACHE:
        return _CACHE[key]
    m = {}
    for f in list(first) + LOTS:
        for k, v in harvest(f).items():
            m.setdefault(k, v)
    for k, v in K.PALETTE.items():
        m.setdefault(k, (v[0], v[1]))
    for f in sorted(os.listdir(HERE)):
        if f.endswith(".py"):
            for k, v in harvest(f).items():
                m.setdefault(k, v)
    _CACHE[key] = m
    return m


EMIT_STRENGTH = 1.3
TRANSP = {"Crystal"}                                         # Transparency 0,25 posee par les finitions
RAINBOW = ["F0C85A", "F6C3A0", "EFB3C8", "CDB8EE", "A9D3F2", "B5E8CF", "F0C85A"]

DOGS = [(-0.85, 8.30), (0.85, 8.30), (-0.85, 12.60), (0.85, 12.60)]   # reperes Dog_* du traineau (fiche glisse, Blender)
C3 = "assets/models/collection/"


def one(cid, fname=None, **kw):
    return dict(id=cid, fbx=[(C3 + (fname or cid.lower()) + ".fbx", (0, 0, 0))], **kw)


ITEMS = [
    # Mythiques et Divins deja modelises (hors dossier collection)
    dict(id="PalChamoisEmber", fbx=[("assets/models/companions/ember_chamois.fbx", (0, 0, 0))],
         skin="assets/textures/companions/MET_Companion_EmberChamois_Color.png", direction=(1.15, 1.0, 0.45),
         keys_from=["model_companions.py"]),
    dict(id="PalAuroraSpirit", fbx=[("assets/models/companions/aurora_wolf.fbx", (0, 0, 0))],
         skin="assets/textures/companions/MET_Companion_AuroraWolf_Color.png", alpha=0.72, direction=(1.15, 1.0, 0.45),
         keys_from=["model_companions.py"]),
    dict(id="RideDogSled", fbx=[("assets/models/glisse/dogsled_a.fbx", (0, 0, 0))]
         + [("assets/models/animals/sled_dog_standing.fbx", (x, y, 0)) for x, y in DOGS], direction=(0.75, 1.1, 0.6),
         keys_from=["model_glisse.py", "model_sled_dogs.py"]),
    # Collection, lot 1 (importe, MET_Sandbox v392) : 12 objets
    one("PathLightLantern"), one("ParasolStripe"), one("SkiRackPainted"), one("LampCrown"),
    one("LightsGolden", direction=(0.5, 1.3, 0.55)), one("FlagGold"), one("ArchLantern", direction=(0.55, 1.3, 0.5)),
    # facades : habillage pose sur son batiment (meme repere, comme la planche du lot)
    dict(id="InnGoldSign", fbx=[("assets/models/village/inn_1.fbx", (0, 0, 0)), (C3 + "inngoldsign.fbx", (0, 0, 0))],
         direction=(0.75, 1.3, 0.55)),
    dict(id="RestoChalet", fbx=[("assets/models/village/resto_1.fbx", (0, 0, 0)), (C3 + "restochalet.fbx", (0, 0, 0))],
         direction=(0.75, 1.3, 0.55), extra={"Slate": ("3B3F46", "Slate")}),   # cle de model_village_resto.py
    one("SnowmanSkier"), one("SnowmanFamily"), one("BigFirWool"),
    # Collection, lot 2 (importe, MET_Sandbox v395) : 9 objets
    one("DeckchairPlaid"),
    dict(id="RentalShutRed", fbx=[("assets/models/buildings/rental_l1_v3.fbx", (0, 0, 0)),
                                  (C3 + "rentalshutred_l1.fbx", (0, 0, 0))], direction=(0.75, 1.3, 0.55)),
    one("IglooLantern", direction=(0.6, 1.3, 0.5)), one("IglooForged", direction=(0.6, 1.3, 0.5)), one("BigFirLantern"),
    one("LtdNoelSleigh"), one("StatueChamois"), one("ClockAutomaton", direction=(0.6, 1.3, 0.5)), one("Carousel"),
]


def rainbow_mat():
    m = bpy.data.materials.new("M_Aurora_card")
    nt = m.node_tree
    for nd in list(nt.nodes):
        if nd.type != "OUTPUT_MATERIAL":
            nt.nodes.remove(nd)
    out = next(nd for nd in nt.nodes if nd.type == "OUTPUT_MATERIAL")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    add = nt.nodes.new("ShaderNodeMath")
    add.operation = "ADD"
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
    L(sep.outputs[2], add.inputs[0])
    L(sep.outputs[1], add.inputs[1])
    L(add.outputs[0], mul.inputs[0])
    L(mul.outputs[0], frc.inputs[0])
    L(frc.outputs[0], ramp.inputs[0])
    L(ramp.outputs["Color"], em.inputs["Color"])
    L(em.outputs[0], out.inputs["Surface"])
    return m


def fit_camera(sc, objs, direction, lens=50, fill=0.86):
    """Meme cadrage que model_collection_lotM1.fit_camera : sommets visibles (deformes) cadres dans un carre."""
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


def material_for(k, col, rb, skin):
    hx, mtl = col.get(k, ("C8C8C8", "SmoothPlastic"))
    if k == "Aurora":
        return rb
    if k == "Skin" and skin is not None:
        return skin
    if mtl == "Neon":
        return V.simple_mat(f"M_{k}_emit", hx, 0.3, emit=EMIT_STRENGTH)
    if k in V.TEX:
        return V.make_pbr(root, k)
    if mtl in ("Ice", "Glass") or k in TRANSP:
        return V.simple_mat(f"M_{k}_ice", hx, 0.05, alpha=0.75)
    m = V.simple_mat(f"M_{k}", hx, 0.35 if mtl in ("Metal", "Foil") else 0.7)
    if mtl in ("Metal", "Foil"):
        next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Metallic"].default_value = 0.8
    return m


def card(item):
    sc = K.reset_scene()
    K.setup_render(sc, res=(512, 512), samples=64)
    sc.render.film_transparent = True
    sc.render.image_settings.color_mode = "RGBA"
    rb = rainbow_mat()
    col = dict(colours(item.get("keys_from", ())))
    col.update(item.get("extra", {}))
    skin = None
    if item.get("skin"):
        skin = T.image_mat("M_skin", os.path.join(root, item["skin"]), rough=0.85, alpha=item.get("alpha", 1.0) < 1)
        if item.get("alpha", 1.0) < 1:
            b = next(n for n in skin.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            for lk in list(skin.node_tree.links):
                if lk.to_socket == b.inputs["Alpha"]:
                    skin.node_tree.links.remove(lk)
            b.inputs["Alpha"].default_value = item["alpha"]
    meshes, unknown = [], set()
    for rel, off in item["fbx"]:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.fbx(filepath=os.path.join(root, rel), axis_forward="-Z", axis_up="Y")
        new = [o for o in bpy.data.objects if o not in before]
        for o in new:
            if o.parent is None:
                o.location += Vector(off) * U
        for o in new:
            if o.type != "MESH":
                continue
            k = T.key_of(o)
            if k == "Anchor":
                o.hide_render = True
                continue
            if k not in col and k not in ("Aurora", "Skin"):
                unknown.add(k)
            o.data.materials.clear()
            o.data.materials.append(material_for(k, col, rb, skin))
            meshes.append(o)
    bpy.context.view_layer.update()
    fit_camera(sc, meshes, item.get("direction", (0.95, 1.3, 0.62)))
    out = os.path.join(root, "assets", "icons", "collection", f"{item['id']}.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    K.render_to(sc, out)
    print(f"CARD {os.path.relpath(out, root)} parts={len(meshes)} unknown_keys={sorted(unknown)}", flush=True)


for it in ITEMS:
    if not ONLY or it["id"] in ONLY:
        card(it)
print("CARDS_DONE", flush=True)
