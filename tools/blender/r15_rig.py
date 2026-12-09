# r15_rig.py : rig R15 standard de Roblox dans Blender (DEC-115 : vrais personnages R15, animes dans Blender).
# Proprietaire : art-blender-artist. Module partage (animations) + script autonome :
#   blender --background --factory-startup --python tools/blender/r15_rig.py -- <racine>
#   -> assets/blender/characters/r15_rig.blend (rig au repos, corps en blocs R15 « classique ») et r15_rig_values.json.
#
# Le rig : une armature « R15 » dont les 16 os portent les NOMS DES PIECES ROBLOX (HumanoidRootPart + les 15 parties du
# corps). Un os = la piece Part1 d'un Motor6D ; sa tete = la position de l'articulation (C0 de Part0 = C1 de Part1, a
# l'epaule, au coude, etc.), sa hierarchie = celle des Motor6D (Root, Waist, Neck, Shoulder, Elbow, Wrist, Hip, Knee, Ankle).
# Les Poses d'une animation Roblox sont nommees comme Part1 et imbriquees comme ces os (doc officielle Pose, voir la fiche).
#
# Valeurs (TAILLES et ATTACHMENTS ci-dessous) : rig R15 « bloc » classique (echelle 1, corps Classic). La documentation
# officielle (specifications du corps) ne donne pas les positions du rig par defaut ; les CENTRES DES PIECES sont recales
# sur TemplateR15.rbxm (releve livre avec l'add-on RBXMonkey 3.1.3, template_r15_bones.json : ecart <= 0,001 stud) ; le
# partage C0 / C1 de chaque articulation reste a CONFIRMER par le releve Studio (docs/reports/anim-r15-pipeline-2026-12-10.md).
# Pour les animations exportees, seules comptent les ROTATIONS aux articulations (les C0/C1 du R15 sont sans rotation) et la
# translation de la Pose LowerTorso : une erreur de quelques centiemes de stud sur ces positions ne change que l'apercu.
#
# Reperes : Roblox (X droite, Y haut, -Z = avant du personnage), studs -> Blender (x, y, z) = (X, -Z, Y) * 0,28 m :
# le personnage regarde +Y dans Blender (convention du projet : facade +Y Blender = -Z Roblox).
import bpy, os, sys, json, math
from mathutils import Vector, Matrix

STUD = 0.28

# Pieces : taille (studs, Roblox) ; attachments de rig (position dans la piece, studs, Roblox, sans rotation).
SIZES = {
    "HumanoidRootPart": (2.0, 2.0, 1.0), "LowerTorso": (2.0, 0.4, 1.0), "UpperTorso": (2.0, 1.6, 1.0), "Head": (1.2, 1.2, 1.2),
    "LeftUpperArm": (1.0, 1.169, 1.0), "LeftLowerArm": (1.0, 1.052, 1.0), "LeftHand": (1.0, 0.3, 1.0),
    "RightUpperArm": (1.0, 1.169, 1.0), "RightLowerArm": (1.0, 1.052, 1.0), "RightHand": (1.0, 0.3, 1.0),
    "LeftUpperLeg": (1.0, 1.217, 1.0), "LeftLowerLeg": (1.0, 1.193, 1.0), "LeftFoot": (1.0, 0.3, 1.0),
    "RightUpperLeg": (1.0, 1.217, 1.0), "RightLowerLeg": (1.0, 1.193, 1.0), "RightFoot": (1.0, 0.3, 1.0),
}
# (Motor6D, Part0, Part1, attachment dans Part0 (= C0), attachment dans Part1 (= C1))
MOTORS = [
    ("Root", "HumanoidRootPart", "LowerTorso", (0, -1.0, 0), (0, -0.2, 0)),
    ("Waist", "LowerTorso", "UpperTorso", (0, 0.2, 0), (0, -0.8, 0)),
    ("Neck", "UpperTorso", "Head", (0, 0.8, 0), (0, -0.5, 0)),
    ("LeftShoulder", "UpperTorso", "LeftUpperArm", (-1.0, 0.563, 0), (0.5, 0.394, 0)),
    ("LeftElbow", "LeftUpperArm", "LeftLowerArm", (0, -0.334, 0), (0, 0.2589, 0)),
    ("LeftWrist", "LeftLowerArm", "LeftHand", (0, -0.501, 0), (0, 0.125, 0)),
    ("RightShoulder", "UpperTorso", "RightUpperArm", (1.0, 0.563, 0), (-0.5, 0.394, 0)),
    ("RightElbow", "RightUpperArm", "RightLowerArm", (0, -0.334, 0), (0, 0.2589, 0)),
    ("RightWrist", "RightLowerArm", "RightHand", (0, -0.501, 0), (0, 0.125, 0)),
    ("LeftHip", "LowerTorso", "LeftUpperLeg", (-0.5, -0.2, 0), (0, 0.421, 0)),
    ("LeftKnee", "LeftUpperLeg", "LeftLowerLeg", (0, -0.408, 0), (0, 0.3721, 0)),
    ("LeftAnkle", "LeftLowerLeg", "LeftFoot", (0, -0.547, 0), (0, 0.1021, 0)),
    ("RightHip", "LowerTorso", "RightUpperLeg", (0.5, -0.2, 0), (0, 0.421, 0)),
    ("RightKnee", "RightUpperLeg", "RightLowerLeg", (0, -0.408, 0), (0, 0.3721, 0)),
    ("RightAnkle", "RightLowerLeg", "RightFoot", (0, -0.547, 0), (0, 0.1021, 0)),
]
HRP_CENTER = (0.0, 3.0, 0.0)          # HipHeight 2 + moitie de la HumanoidRootPart : pieds au sol (y = 0)
SOURCE = ("rig R15 « bloc » classique (echelle 1) : centres des pieces = TemplateR15.rbxm (releve publie avec l'add-on "
          "RBXMonkey 3.1.3, operators/template_r15_bones.json, ecart <= 0,001 stud) ; partage C0 / C1 des articulations = "
          "attachments R15 classiques, non publies dans la doc officielle : a confirmer par le releve Studio")


def load_values(path=None):
    """Remplace SIZES / MOTORS / HRP_CENTER par un releve Studio (JSON au format de save_values) s'il existe."""
    global SIZES, MOTORS, HRP_CENTER, SOURCE
    if path and os.path.exists(path):
        d = json.load(open(path, encoding="utf-8"))
        if d.get("measured"):
            SIZES = {k: tuple(v) for k, v in d["sizes"].items()}
            MOTORS = [(m["motor"], m["part0"], m["part1"], tuple(m["c0"]), tuple(m["c1"])) for m in d["motors"]]
            HRP_CENTER = tuple(d["hrp_center"])
            SOURCE = d.get("source", "releve Studio")


def centers():
    """Centre de chaque piece au repos (studs, Roblox, origine au sol sous le personnage)."""
    c = {"HumanoidRootPart": Vector(HRP_CENTER)}
    for _, p0, p1, a0, a1 in MOTORS:
        c[p1] = c[p0] + Vector(a0) - Vector(a1)
    return c


def joints():
    """Position de chaque articulation (studs, Roblox), par nom de Part1."""
    c = centers()
    return {p1: c[p0] + Vector(a0) for _, p0, p1, a0, _ in MOTORS}


def rb(v):
    """Roblox (studs) -> Blender (metres)."""
    return Vector((v[0], -v[2], v[1])) * STUD


def save_values(path):
    d = {"measured": False, "source": SOURCE, "units": "studs, repere Roblox (Y haut, -Z avant)", "hrp_center": list(HRP_CENTER),
         "sizes": {k: list(v) for k, v in SIZES.items()},
         "motors": [{"motor": m, "part0": p0, "part1": p1, "c0": list(a0), "c1": list(a1)} for m, p0, p1, a0, a1 in MOTORS]}
    os.makedirs(os.path.dirname(path), exist_ok=True)
    json.dump(d, open(path, "w", encoding="utf-8"), indent=1, ensure_ascii=False)


PALETTE = {"Skin": "F2C9A0", "Jacket": "C8282E", "JacketLight": "F2F2EE", "Pants": "2E3A5C", "Boot": "3A2A1E", "Eye": "1A1A20",
           "Hair": "4A2E1E"}
LOOK = {"Head": "Skin", "UpperTorso": "Jacket", "LowerTorso": "Pants", "LeftUpperArm": "Jacket", "RightUpperArm": "Jacket",
        "LeftLowerArm": "Jacket", "RightLowerArm": "Jacket", "LeftHand": "Skin", "RightHand": "Skin", "LeftUpperLeg": "Pants",
        "RightUpperLeg": "Pants", "LeftLowerLeg": "Pants", "RightLowerLeg": "Pants", "LeftFoot": "Boot", "RightFoot": "Boot"}


def _mat(key, cache={}):
    if key in cache and cache[key].name in bpy.data.materials:
        return cache[key]
    h = PALETTE[key]
    m = bpy.data.materials.new("M_R15_" + key)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = tuple(((int(h[i:i + 2], 16) / 255) ** 2.2) for i in (0, 2, 4)) + (1,)
    b.inputs["Roughness"].default_value = 0.6
    cache[key] = m
    return m


def _block(name, size, coll, key, bevel=0.06):
    sx, sy, sz = (s * STUD / 2 for s in (size[0], size[2], size[1]))   # Roblox (X, Y, Z) -> Blender (x, y=Z, z=Y)
    me = bpy.data.meshes.new(name)
    v = [(x, y, z) for x in (-sx, sx) for y in (-sy, sy) for z in (-sz, sz)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    me.from_pydata(v, [], f)
    me.materials.append(_mat(key))
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    if bevel:
        mod = ob.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel * STUD
        mod.segments = 2
    return ob


def build(name="R15", coll=None, look=None, body=True):
    """Armature R15 (os = pieces Roblox) + corps en blocs relies aux os. Renvoie (armature, {piece: objet})."""
    sc = bpy.context.scene
    coll = coll or sc.collection
    look = {**LOOK, **(look or {})}
    J = joints()
    C = centers()
    ad = bpy.data.armatures.new(name)
    arm = bpy.data.objects.new(name, ad)
    coll.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    eb = {}
    hb = ad.edit_bones.new("HumanoidRootPart")
    hb.head = rb(C["HumanoidRootPart"])
    hb.tail = rb(C["HumanoidRootPart"] + Vector((0, 0, 1.0)))   # vers l'arriere (+Z Roblox) : os de base, jamais anime
    eb["HumanoidRootPart"] = hb
    child_of = {}
    for _, p0, p1, _, _ in MOTORS:
        child_of.setdefault(p0, []).append(p1)
    for _, p0, p1, _, _ in MOTORS:
        b = ad.edit_bones.new(p1)
        b.head = rb(J[p1])
        kids = [k for k in child_of.get(p1, []) if not k.endswith(("Arm", "Leg")) or p1.endswith(("Arm", "Leg"))]
        if p1 == "LowerTorso":
            tail = J["UpperTorso"]
        elif p1 == "UpperTorso":
            tail = J["Head"]
        elif kids:
            tail = J[kids[0]]
        elif p1.endswith("Foot"):
            tail = J[p1] + Vector((0, -0.101, -0.5))          # vers l'avant (-Z Roblox), a plat
        elif p1.endswith("Hand"):
            tail = J[p1] + Vector((0, -0.3, 0))
        else:   # Head
            tail = J[p1] + Vector((0, 1.0, 0))
        b.tail = rb(tail)
        b.roll = 0.0
        b.parent = eb[p0]
        b.use_connect = False
        b.use_deform = False
        eb[p1] = b
    bpy.ops.object.mode_set(mode="OBJECT")
    parts = {}
    if body:
        bpy.context.view_layer.update()
        for p, size in SIZES.items():
            if p == "HumanoidRootPart":
                continue
            ob = _block(f"{name}_{p}", size, coll, look[p], bevel=0.05 if p != "Head" else 0.18)
            ob.parent = arm
            ob.parent_type = "BONE"
            ob.parent_bone = p
            bpy.context.view_layer.update()
            ob.matrix_world = Matrix.Translation(rb(C[p]))
            parts[p] = ob
        # yeux et cheveux (lecture du regard) : sur la face avant de la tete (+Y Blender)
        hc = C["Head"]
        hs = SIZES["Head"]
        for s in (-1, 1):
            e = _block(f"{name}_Eye{'L' if s < 0 else 'R'}", (0.14, 0.22, 0.04), coll, "Eye", bevel=0)
            e.parent, e.parent_type, e.parent_bone = arm, "BONE", "Head"
            bpy.context.view_layer.update()
            e.matrix_world = Matrix.Translation(rb(hc + Vector((s * 0.25, 0.08, -hs[2] / 2 - 0.01))))
            parts[f"Eye{s}"] = e
        hair = _block(f"{name}_Hair", (hs[0] + 0.08, 0.35, hs[2] + 0.08), coll, "Hair", bevel=0.1)
        hair.parent, hair.parent_type, hair.parent_bone = arm, "BONE", "Head"
        bpy.context.view_layer.update()
        hair.matrix_world = Matrix.Translation(rb(hc + Vector((0, hs[1] / 2 - 0.1, 0.03))))
        parts["Hair"] = hair
        stripe = _block(f"{name}_Stripe", (2.04, 0.3, 1.04), coll, "JacketLight", bevel=0)
        stripe.parent, stripe.parent_type, stripe.parent_bone = arm, "BONE", "UpperTorso"
        bpy.context.view_layer.update()
        stripe.matrix_world = Matrix.Translation(rb(C["UpperTorso"] + Vector((0, 0.35, 0))))
        parts["Stripe"] = stripe
    arm["met_r15_source"] = SOURCE
    return arm, parts


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    root = os.path.abspath(argv[0] if argv else os.getcwd())
    vals = os.path.join(root, "assets", "blender", "characters", "r15_rig_values.json")
    load_values(vals)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    arm, parts = build("R15")
    save_values(vals)
    out = os.path.join(root, "assets", "blender", "characters", "r15_rig.blend")
    bpy.ops.wm.save_as_mainfile(filepath=out, compress=True)
    J = joints()
    top = max(centers()[p].y + SIZES[p][1] / 2 for p in SIZES if p != "HumanoidRootPart")
    print(f"R15_RIG bones={len(arm.data.bones)} parts={len(parts)} height={top:.3f} studs "
          f"shoulderL={tuple(round(c, 3) for c in J['LeftUpperArm'])} hipL={tuple(round(c, 3) for c in J['LeftUpperLeg'])}", flush=True)
    print("R15_SAVED", os.path.relpath(out, root), os.path.relpath(vals, root), flush=True)
