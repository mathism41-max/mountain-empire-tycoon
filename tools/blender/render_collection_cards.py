# render_collection_cards.py : CARTES 512 x 512 (fond transparent, cadrage 3/4) des objets de collection qui ont DEJA un
# modele dans le depot (FBX relus, rien n'est remodele), pour la future bande d'ouverture des coffres.
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien telecharge.
# Usage : blender --background --factory-startup --python tools/blender/render_collection_cards.py -- <racine> [Id ...]
# Produit : assets/icons/collection/<Id>.png (meme cadrage et meme eclairage que les cartes du lot M1,
#   tools/blender/model_collection_lotM1.py). Les objets nouvellement modelises ont leur carte dans leur script de lot.
#
# Materiaux d'apercu : couleur de la cle de palette (fin du nom de la piece), peau peinte des compagnons (image du depot),
# Neon en emission (Ember, Aurora, Light) ; sur la carte, la piece `_Aurora` des Divins montre les 7 cles de l'arc-en-ciel
# dore (instantane de l'animation, Art Bible §47.2). Le loup de l'aurore est translucide (Glass 0,35 dans le jeu).
import bpy, sys, os, math
from mathutils import Vector, Matrix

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

# Cles absentes de met_kit.PALETTE (couleurs des scripts d'origine : model_sled_dogs.py, model_glisse.py, model_companions.py)
COLORS = {"DogCoat": "5A6068", "DogLight": "EEE9E0", "DogNose": "1E1B1A", "Brass": "B08D57", "Fur": "6E5A46",
          "LeatherDark": "3E2C22", "Rope": "9C8560", "Gold": "E2B03C"}
EMIT = {"Ember": ("E8343F", 1.3), "Aurora": ("59E8B5", 1.4), "Light": ("FFB65C", 1.3), "GoldLight": ("FFD27A", 1.3)}
RAINBOW = ["F0C85A", "F6C3A0", "EFB3C8", "CDB8EE", "A9D3F2", "B5E8CF", "F0C85A"]

DOGS = [(-0.85, 8.30), (0.85, 8.30), (-0.85, 12.60), (0.85, 12.60)]   # reperes Dog_* du traineau (fiche glisse, Blender)
ITEMS = [
    dict(id="PalChamoisEmber", fbx=[("assets/models/companions/ember_chamois.fbx", (0, 0, 0))],
         skin="assets/textures/companions/MET_Companion_EmberChamois_Color.png", direction=(1.15, 1.0, 0.45)),
    dict(id="PalAuroraSpirit", fbx=[("assets/models/companions/aurora_wolf.fbx", (0, 0, 0))],
         skin="assets/textures/companions/MET_Companion_AuroraWolf_Color.png", alpha=0.72, direction=(1.15, 1.0, 0.45)),
    dict(id="RideDogSled", fbx=[("assets/models/glisse/dogsled_a.fbx", (0, 0, 0))]
         + [("assets/models/animals/sled_dog_standing.fbx", (x, y, 0)) for x, y in DOGS], direction=(0.75, 1.1, 0.6)),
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


def card(item):
    sc = K.reset_scene()
    K.setup_render(sc, res=(512, 512), samples=64)
    sc.render.film_transparent = True
    sc.render.image_settings.color_mode = "RGBA"
    rb = rainbow_mat()
    skin = None
    if item.get("skin"):
        skin = T.image_mat("M_skin", os.path.join(root, item["skin"]), rough=0.85, alpha=item.get("alpha", 1.0) < 1)
        if item.get("alpha", 1.0) < 1:
            b = next(n for n in skin.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            for lk in list(skin.node_tree.links):
                if lk.to_socket == b.inputs["Alpha"]:
                    skin.node_tree.links.remove(lk)
            b.inputs["Alpha"].default_value = item["alpha"]
    meshes = []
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
            o.data.materials.clear()
            if k == "Aurora":
                o.data.materials.append(rb)
            elif k in EMIT:
                o.data.materials.append(V.simple_mat(f"M_{k}_emit", EMIT[k][0], 0.3, emit=EMIT[k][1]))
            elif k == "Skin" and skin is not None:
                o.data.materials.append(skin)
            elif k in V.TEX:
                o.data.materials.append(V.make_pbr(root, k))
            else:
                hx = COLORS.get(k) or K.PALETTE.get(k, ("C8C8C8",))[0]
                o.data.materials.append(V.simple_mat(f"M_{k}", hx, 0.7))
            meshes.append(o)
    bpy.context.view_layer.update()
    fit_camera(sc, meshes, item["direction"])
    out = os.path.join(root, "assets", "icons", "collection", f"{item['id']}.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    K.render_to(sc, out)
    print(f"CARD {os.path.relpath(out, root)} parts={len(meshes)}", flush=True)


for it in ITEMS:
    if not ONLY or it["id"] in ONLY:
        card(it)
print("CARDS_DONE", flush=True)
