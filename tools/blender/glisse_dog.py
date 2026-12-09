# glisse_dog.py : chien de traineau ANIME pour l'attelage du traineau a chiens (lot A de la glisse, DEC-097 point 15).
# Proprietaire : art-blender-artist (DEC-088). Appele par tools/blender/model_glisse.py (ne se lance pas seul).
# Geometrie : EXACTEMENT celle de MET_Animal_SledDog_Standing (model_sled_dogs.py + dog_kit.py), harnais visible. Les
# fonctions de pose sont lues dans model_sled_dogs.py (ce fichier n'a pas de garde __main__ : l'importer relancerait tout
# son lot et reecrirait sa fiche) : seul le bloc « Regles de robe ... POSES = » est execute ici.
# Ajouts : squelette de 17 os (colonne, cou, tete, 4 pattes, queue) poids calcules par zones, et 3 animations en boucle
# (Idle 2 s, Walk 1 s, Run = galop 0,53 s), une par FBX, comme les animaux de decor (Art Bible §57, skill import §2 bis).
# Sorties : assets/models/animals/sled_dog_run.fbx, anim_sled_dog_{idle,walk,run}.fbx, assets/blender/glisse/glisse_dog.blend,
#   planches assets/models/glisse/glisse_attelage.png et glisse_dog_poses.png, tools/blender/finish_glisse_dog_studio.luau
import bpy, os, sys, math, json
import numpy as np
from mathutils import Vector, Matrix

import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import chalet_kit as C
import tex_tools as T
import dog_kit as D
import model_animals as A
import rig_finish as RF
from dog_kit import COAT, LIGHT

U = V.U
FPS = 30
NAME = "MET_Animal_SledDog_Run"
DOG_KEYS = {
    "DogCoat": ("5A6068", "Fabric", 0.95, 0.0, False, "robe du chien (dos, tete, queue) : gris husky ; autres robes par le code"),
    "DogLight": ("EEE9E0", "Fabric", 0.95, 0.0, False, "masque, ventre, pattes, interieur des oreilles : creme"),
    "DogNose": ("1E1B1A", "SmoothPlastic", 0.30, 0.0, False, "truffe et yeux"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "anneau de trait du harnais"),
}


def load_poses(root):
    src = open(os.path.join(root, "tools", "blender", "model_sled_dogs.py"), encoding="utf-8").read()
    i0 = src.index("# Regles de robe")
    i1 = src.index("POSES = ")
    ns = dict(D=D, COAT=COAT, LIGHT=LIGHT, Vector=Vector, Matrix=Matrix, R=R, math=math)
    exec(src[i0:i1], ns)
    return ns


# Os (studs, chien tourne vers +Y, pattes au sol) : nom, tete, queue, parent
BONES = [("Root", (0, 0, 0), (0, 0.3, 0), None),
         ("Hips", (0, -0.70, 1.30), (0, -0.05, 1.32), "Root"),
         ("Spine", (0, -0.05, 1.32), (0, 0.62, 1.30), "Hips"),
         ("Neck", (0, 0.70, 1.45), (0, 1.02, 1.90), "Spine"),
         ("Head", (0, 1.02, 1.95), (0, 1.55, 1.98), "Neck"),
         ("Tail1", (0, -0.95, 1.50), (0, -1.15, 1.95), "Hips"),
         ("Tail2", (0, -1.15, 1.95), (0, -0.70, 2.05), "Tail1")]
for sd, s in (("L", -1), ("R", 1)):
    BONES += [(f"LegF1.{sd}", (s * 0.20, 0.62, 1.05), (s * 0.21, 0.66, 0.58), "Spine"),
              (f"LegF2.{sd}", (s * 0.21, 0.66, 0.58), (s * 0.21, 0.70, 0.05), f"LegF1.{sd}"),
              (f"LegB1.{sd}", (s * 0.22, -0.60, 1.05), (s * 0.23, -0.50, 0.66), "Hips"),
              (f"LegB2.{sd}", (s * 0.23, -0.50, 0.66), (s * 0.22, -0.86, 0.36), f"LegB1.{sd}"),
              (f"LegB3.{sd}", (s * 0.22, -0.86, 0.36), (s * 0.22, -0.78, 0.04), f"LegB2.{sd}")]
BONES_M = [(n, tuple(Vector(h) * U), tuple(Vector(t) * U), p) for n, h, t, p in BONES]


def candidates(p):
    """Os candidats d'un sommet (studs) selon sa zone ; None = rigide sur la tete."""
    x, y, z = p
    sd = "L" if x < 0 else "R"
    if y > 1.08 or (z > 1.95 and y > 0.75):
        return ["Head"]
    if y < -0.92 and z > 1.38:
        return ["Hips", "Tail1", "Tail2"]
    if z < 0.98 and y > 0.2 and not (abs(x) < 0.10 and z > 0.66):
        return ["Spine", f"LegF1.{sd}", f"LegF2.{sd}"]
    if z < 1.0 and y < -0.2 and not (abs(x) < 0.10 and z > 0.72):
        return ["Hips", f"LegB1.{sd}", f"LegB2.{sd}", f"LegB3.{sd}"]
    if y > 0.62 and z > 1.3:
        return ["Spine", "Neck", "Head"]
    return ["Hips", "Spine", "Neck"]


def weigh(ob):
    bd = {n: (np.array(h, np.float32) / U, np.array(t, np.float32) / U) for n, h, t, p in BONES_M}
    groups = {n: ob.vertex_groups.new(name=n) for n, *_ in BONES_M}
    for v in ob.data.vertices:
        p = np.array(v.co[:], np.float32) / U
        cand = candidates(p)
        if len(cand) == 1:
            groups[cand[0]].add([v.index], 1.0, "REPLACE")
            continue
        d = np.array([A.seg_dist(p[None, :], *bd[b])[0] for b in cand])
        w = 1.0 / (d + 0.06) ** 4
        order = np.argsort(-w)[:3]
        ws = w[order] / w[order].sum()
        tot = 0.0
        keep = [(cand[k], wv) for k, wv in zip(order, ws) if wv > 0.05]
        tot = sum(wv for _, wv in keep)
        for b, wv in keep:
            groups[b].add([v.index], float(wv / tot), "REPLACE")


# =========================================================================================================
# Animations (rotations dans le repere de l'armature : X lateral, Y avant, Z haut ; + autour de X = patte vers l'avant)
def leg_cycle(phi, amp, flex, stance=0.4):
    phi %= 1.0
    if phi < stance:
        return amp * math.cos(math.pi * phi / stance), 0.0
    t = (phi - stance) / (1 - stance)
    return -amp * math.cos(math.pi * t), flex * math.sin(math.pi * t)


def gait(L_, phases, ampF, ampB, flexF, flexB, stance, step=1):
    tr = {}
    for leg, ph in phases.items():
        front = leg.startswith("F")
        sd = leg[-1]
        k1, k2, k3 = [], [], []
        for f in range(0, L_ + 1, step):
            a, fl = leg_cycle(f / L_ + ph, ampF if front else ampB, flexF if front else flexB, stance)
            fr = f + 1
            if front:
                k1.append((fr, [("X", a)], None))
                k2.append((fr, [("X", -fl)], None))
            else:
                k1.append((fr, [("X", a)], None))
                k2.append((fr, [("X", -fl * 0.5)], None))
                k3.append((fr, [("X", fl * 0.9)], None))
        if front:
            tr[f"LegF1.{sd}"], tr[f"LegF2.{sd}"] = k1, k2
        else:
            tr[f"LegB1.{sd}"], tr[f"LegB2.{sd}"], tr[f"LegB3.{sd}"] = k1, k2, k3
    return tr


def osc(L_, amp, axis, cycles=1, phase=0.0, step=1, off=None):
    out = []
    for f in range(0, L_ + 1, step):
        a = amp * math.sin(2 * math.pi * (cycles * f / L_ + phase))
        o = None if off is None else tuple(c * math.sin(2 * math.pi * (cycles * f / L_ + phase)) for c in off)
        out.append((f + 1, [(axis, a)], o))
    return out


def anims():
    # Galop (rotatif) : 16 images ; posterieurs puis anterieurs, colonne qui se plie et s'etend, corps qui rebondit
    Lr = 16
    run = gait(Lr, {"BL": 0.0, "BR": 0.08, "FL": 0.48, "FR": 0.56}, 40, 34, 70, 60, 0.38)
    run["Hips"] = osc(Lr, 7, "X", 1, 0.25)
    run["Spine"] = osc(Lr, -6, "X", 1, 0.25)
    run["Neck"] = osc(Lr, 6, "X", 1, 0.0)
    run["Head"] = osc(Lr, -5, "X", 1, 0.0)
    # rebond : 0 a 0,06 m (jamais sous le sol), deux fois par foulee
    run["Root"] = [(f, [("X", 0)], (0, 0, 0.03 * (1 + math.sin(2 * math.pi * 2 * (f - 1) / Lr)))) for f in range(1, Lr + 2)]
    run["Tail1"] = [(f, [("X", -28 + 4 * math.sin(2 * math.pi * (f - 1) / Lr)), ("Z", 6 * math.sin(2 * math.pi * (f - 1) / Lr))], None)
                    for f in range(1, Lr + 2)]
    run["Tail2"] = osc(Lr, -12, "X", 1, 0.3)
    # Pas : 30 images, sequence laterale (posterieur gauche, anterieur gauche, posterieur droit, anterieur droit)
    Lw = 30
    walk = gait(Lw, {"BL": 0.0, "FL": 0.25, "BR": 0.5, "FR": 0.75}, 20, 18, 38, 34, 0.6, step=2)
    walk["Hips"] = osc(Lw, 2.5, "Y", 1, 0.0, step=2)
    walk["Spine"] = osc(Lw, -2.0, "Y", 1, 0.0, step=2)
    walk["Neck"] = osc(Lw, 3.0, "X", 2, 0.1, step=2)
    walk["Head"] = osc(Lw, -2.0, "X", 2, 0.1, step=2)
    walk["Tail1"] = osc(Lw, 10, "Z", 1, 0.0, step=2)
    walk["Tail2"] = osc(Lw, 12, "Z", 1, 0.2, step=2)
    # Attente : 60 images, halete (cou et tete), queue qui fouette, poids qui change d'appui
    Li = 60
    idle = {"Spine": osc(Li, 1.5, "X", 3, 0.0, step=2), "Hips": osc(Li, -0.8, "X", 3, 0.0, step=2),
            "Neck": osc(Li, 2.5, "X", 3, 0.2, step=2), "Head": osc(Li, 4.0, "Z", 1, 0.0, step=2),
            "Tail1": osc(Li, 16, "Z", 4, 0.0, step=2), "Tail2": osc(Li, 18, "Z", 4, 0.15, step=2),
            "LegF1.L": osc(Li, 2.0, "X", 1, 0.0, step=4), "LegF1.R": osc(Li, -2.0, "X", 1, 0.0, step=4)}
    return [(f"MET_Anim_SledDog_Idle", Li, idle), (f"MET_Anim_SledDog_Walk", Lw, walk), (f"MET_Anim_SledDog_Run", Lr, run)]


# =========================================================================================================
def build(root, coll):
    ns = load_poses(root)
    S.register_keys(DOG_KEYS)
    T.add_uv_hook(D.normals_hook(U))
    a = V.VAsset(NAME)
    d = ns["dog_standing"]()
    info = D.build(a, d, res=0.05, tris=560, harness=True)
    S.center_box(a)
    head_c = Vector(d.head["c"])
    ring = Vector(d.harness["ring"]) + Vector((0, 0, 0.12))
    V.to_metres(a)
    objs = V.build_objects(a, coll)
    arm = A.make_armature(NAME, BONES_M, Vector((0, 0, 0)), coll)
    skinned = []
    for ob in objs:
        if T.key_of(ob) == "Anchor":
            continue
        ob.parent = arm
        m = ob.modifiers.new("Armature", "ARMATURE")
        m.object = arm
        weigh(ob)
        skinned.append(ob)
    acts = [(n, Ln, A.make_action(arm, n, Ln, tr)) for n, Ln, tr in anims()]
    arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.rotation_quaternion, pb.location = (1, 0, 0, 0), (0, 0, 0)
    marks = {"Head": (tuple(head_c), (0, 1, 0)), "Tug": (tuple(ring), (0, -1, 0))}
    return dict(objs=objs, rig=arm, skinned=skinned, acts=acts, info=info, marks=marks)


def max_infl(objs):
    return max((len(v.groups) for o in objs for v in o.data.vertices), default=0)


def run(root, do_render, sled_fbx, luge_fbx, board_fbx, board_png, dog_marks):
    sc = K.reset_scene()
    sc.render.fps = FPS
    coll = bpy.data.collections.new("Dog")
    sc.collection.children.link(coll)
    b = build(root, coll)
    mdir = os.path.join(root, "assets", "models", "animals")
    fbx = os.path.join(mdir, "sled_dog_run.fbx")
    anchor = [o for o in b["objs"] if T.key_of(o) == "Anchor"]
    A.export_fbx(fbx, [b["rig"]] + b["skinned"] + anchor, False)
    coat = next(o for o in b["skinned"] if T.key_of(o) == "DogCoat")
    anim_files = []
    for n, Ln, act in b["acts"]:
        b["rig"].animation_data.action = act
        sc.frame_start, sc.frame_end = 1, Ln + 1
        p = os.path.join(mdir, f"anim_sled_dog_{n.rsplit('_', 1)[-1].lower()}.fbx")
        A.export_fbx(p, [b["rig"], coat], True)
        anim_files.append((n, Ln, p))
    b["rig"].animation_data.action = None
    sc.frame_set(1)
    infl = max_infl(b["skinned"])
    renders = []
    if do_render:
        renders = render(root, sc, b, sled_fbx, luge_fbx, board_fbx, board_png, dog_marks)
    blend = os.path.join(root, "assets", "blender", "glisse", "glisse_dog.blend")
    V.save_blend(blend)
    # relecture
    rr = A.reread(fbx)
    body = {k: t for k, t in rr["parts"].items() if not k.endswith("_Anchor")}
    mn_ok = not rr["below_ground"] and rr["max_influences"] <= 4
    print(f"FBX_REREAD {NAME} tris={rr['triangles']} parts={len(rr['parts'])} bones={rr['bones']} skinned={len(rr['skinned'])} "
          f"maxinf={rr['max_influences']} size_studio={rr['size_studio']} below={rr['below_ground']} ok={mn_ok}", flush=True)
    an = []
    for n, Ln, p in anim_files:
        ra = A.reread(p)
        fr = list(ra["frames"].values())
        print(f"ANIM_REREAD {n} file={os.path.basename(p)} actions={len(ra['actions'])} frames={fr} bones={ra['bones']}", flush=True)
        an.append(dict(name=n, file=os.path.relpath(p, root).replace(os.sep, "/"), length=Ln, frames=fr,
                       seconds=round(Ln / FPS, 2), bones=ra["bones"]))
    # taille sans le repere `_Anchor` (MeshParts du chien seulement), mesuree sur le FBX relu
    K.reset_scene()
    bpy.ops.import_scene.fbx(filepath=fbx, axis_forward="-Z", axis_up="Y")
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.name.split(".")[0].endswith("_Anchor")]
    mn, mx = K.world_bbox(meshes)
    dd = (mx - mn) / U
    body_size = [round(dd.x, 2), round(dd.z, 2), round(dd.y, 2)]
    print(f"DOG_BODY_SIZE {body_size} (sans _Anchor)", flush=True)
    write_finish(root, b, an)
    return dict(ok=mn_ok, rr=rr, anims=an, renders=renders, fbx=os.path.relpath(fbx, root).replace(os.sep, "/"),
                fbx_kb=os.path.getsize(fbx) // 1024, marks=b["marks"], body_size=body_size, max_infl=infl,
                bones=[n for n, *_ in BONES], blend=os.path.relpath(blend, root).replace(os.sep, "/"))


# =========================================================================================================
def dog_copy(b, coll, loc, frame_act=None):
    """Copie (rendu) du chien anime : rig + maillages, deformation reaffectee au nouveau rig."""
    rig = b["rig"].copy()
    coll.objects.link(rig)
    rig.location = Vector(loc) * U
    if frame_act is not None:
        rig.animation_data_create()
        rig.animation_data.action = frame_act
    out = [rig]
    for o in b["skinned"]:
        c = o.copy()
        coll.objects.link(c)
        c.parent = rig
        c.matrix_parent_inverse = Matrix.Identity(4)
        for m in c.modifiers:
            if m.type == "ARMATURE":
                m.object = rig
        out.append(c)
    return out


def render(root, sc, b, sled_fbx, luge_fbx, board_fbx, board_png, dog_marks):
    out = []
    S._TXT_MAT[:] = []          # materiau d'etiquette d'une scene precedente (supprime par reset_scene)
    mdir_g = os.path.join(root, "assets", "models", "glisse")
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    S.preview_materials(root, b["objs"])
    run_act = b["acts"][2][2]
    walk_act = b["acts"][1][2]
    # 1. attelage complet : traineau + 4 chiens au galop + meneur et passager (silhouettes de 5 studs)
    sled = S.import_fbx_piece(root, sled_fbx, prev)
    glow = {"Ember": V.simple_mat("M_Ember_glow", "E8343F", 0.3, emit=3.0)}
    for o in sled:
        k = T.key_of(o)
        if k in glow:
            o.data.materials[0] = glow[k]
    dogs = []
    for nm, (x, y) in dog_marks.items():
        dogs += dog_copy(b, prev, (x, y, 0), run_act)
    for o in b["objs"] + [b["rig"]]:
        o.hide_render = True
    sc.frame_set(5)
    drv = V.person(prev, 0.0, -3.55)
    for o in drv:
        o.location.z += 0.36 * U
    pas = V.person(prev, 0.0, -1.3)
    for o in pas:
        o.scale.z = 0.62
        o.location.z += 0.9 * U
    out_p = []
    out_p.append(C.shot(sc, (-3.0, -5.0, 0), (3.0, 15.0, 6.0), os.path.join(mdir_g, "gd_tmp_a.png"),
                        label="Attelage : traîneau Mythique + 4 MET_Animal_SledDog_Run (galop) · meneur et passager de 5 studs",
                        res=(1400, 620), samples=48, direction=(1.0, 0.55, 0.42), lens=45, zoom=1.05))
    out_p.append(C.shot(sc, (-1.6, -5.0, 0), (1.6, 3.2, 4.0), os.path.join(mdir_g, "gd_tmp_b.png"),
                        label="Traîneau : liseré braise, lanternes, fourrure, ligatures de cuir", res=(1400, 620), samples=48,
                        direction=(-0.9, -1.0, 0.7), lens=45, zoom=1.15))
    for o in drv + pas:
        bpy.data.objects.remove(o)
    for o in sled + dogs:
        bpy.data.objects.remove(o)
    # 2. luge et snowboard avec un avatar (assis / debout de profil)
    luge = S.import_fbx_piece(root, luge_fbx, prev)
    board = S.import_fbx_piece(root, board_fbx, prev)
    m = T.image_mat("M_BoardTop", board_png, rough=0.4)
    for o in board:
        o.location.x += 4.0 * U
        if T.key_of(o) == "BoardTop":
            o.data.materials[0] = m
        if T.key_of(o) == "Light":
            o.data.materials[0] = V.simple_mat("M_Light_glow", "FFB65C", 0.3, emit=2.2)
    sit = V.person(prev, 0.0, -0.4)
    for o in sit:
        o.scale.z = 0.62
        o.location.z += 1.14 * U
    stand = V.person(prev, 4.0, 0.0)
    for o in stand:
        o.location.z += 0.12 * U
    out_p.append(C.shot(sc, (-1.2, -2.6, 0), (5.4, 2.8, 5.4), os.path.join(mdir_g, "gd_tmp_c.png"),
                        label="Luge (avatar assis au repère Seat) et snowboard (avatar au repère Seat, de profil)",
                        res=(1400, 620), samples=48, direction=(1.0, 0.9, 0.45), lens=45, zoom=1.05))
    for o in luge + board + sit + stand:
        bpy.data.objects.remove(o)
    S.save_grid(out_p, 1, os.path.join(mdir_g, "glisse_attelage.png"))
    print("SHEET glisse_attelage.png", flush=True)
    out.append("assets/models/glisse/glisse_attelage.png")
    # 3. poses du chien anime (profil) : galop x 4, pas x 2, attente
    for o in b["objs"]:
        o.hide_render = T.key_of(o) == "Anchor"
    tiles = []
    for act, frames_, tag in ((run_act, (1, 5, 9, 13), "Run"), (walk_act, (1, 9, 17, 23), "Walk"), (b["acts"][0][2], (1, 31), "Idle")):
        b["rig"].animation_data.action = act
        for f in frames_:
            sc.frame_set(f)
            tiles.append(C.shot(sc, (-0.6, -2.0, 0), (0.6, 2.0, 2.8), os.path.join(mdir_g, f"gd_tmp_p_{tag}_{f}.png"),
                                label=f"MET_Anim_SledDog_{tag} · image {f}", res=(480, 380), samples=32,
                                direction=(1.0, 0.12, 0.18), lens=55, zoom=1.0))
    b["rig"].animation_data.action = None
    sc.frame_set(1)
    S.save_grid(tiles, 5, os.path.join(mdir_g, "glisse_dog_poses.png"))
    print("SHEET glisse_dog_poses.png", flush=True)
    out.append("assets/models/glisse/glisse_dog_poses.png")
    return out


# =========================================================================================================
def num(v):
    return f"{v:.3f}".rstrip("0").rstrip(".") if abs(v) > 1e-9 else "0"


def write_finish(root, b, anims_):
    rb = lambda p: (p[0], p[2], -p[1])
    L_ = ["--!strict",
          "-- finish_glisse_dog_studio.luau : GÉNÉRÉ par tools/blender/model_glisse.py (glisse_dog.py), ne pas éditer à la main.",
          "-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu.",
          "-- MET_Animal_SledDog_Run (chien de l'attelage, squelette de 17 os). Skill import-blender-roblox §2 bis : PAS de",
          "-- FinishImport (la RootPart du squelette fausse la mesure). Avant ce script : Model:ScaleTo(1 / 0.28) si le modèle",
          "-- arrive à 1 m = 1 stud, puis le sélectionner et coller ce fichier. Pose : demi-tour AUTOMATIQUE si la tête arrive",
          "-- vers +Z (mesuré sur l'os FRONT ; constaté le 2026-12-09), pivot au sol au milieu du corps (LookVector = avant),",
          "-- couleurs et matières par clé, tout ancré et sans collision, `_Anchor` invisible, harnais VISIBLE,",
          "-- AnimationController + Animator (ajouté même si l'AnimationController existe déjà), dossier `Animations` (IDs à",
          "-- remplir après l'envoi), repères `Head` et `Tug`.",
          "local Selection = game:GetService(\"Selection\")",
          "local COLORS: { [string]: { color: string, material: Enum.Material } } = {"]
    for k, v in DOG_KEYS.items():
        L_.append(f"\t{k} = {{ color = \"{v[0]}\", material = Enum.Material.{v[1]} }},")
    L_ += ["\tFabric = { color = \"C8282E\", material = Enum.Material.Fabric },", "}",
           "local ANIMS: { [string]: string } = {"]
    for a in anims_:
        L_.append(f"\t{a['name'].rsplit('_', 1)[-1]} = \"\", -- rbxassetid:// de {a['file']}")
    L_ += ["}", "local MARKERS: { [string]: CFrame } = {"]
    for n, (p, look) in b["marks"].items():
        q = rb(p)
        d = rb(look)
        L_.append(f"\t{n} = CFrame.lookAt(Vector3.new({num(q[0])}, {num(q[1])}, {num(q[2])}), "
                  f"Vector3.new({num(q[0] + d[0])}, {num(q[1] + d[1])}, {num(q[2] + d[2])})),")
    fb, fz = RF.front_bone(BONES_M)
    L_ += ["}",
           f"local FRONT = {{ bone = \"{fb}\", z = {num(fz)} }} -- os de repère du sens et son Z attendu (studs, tête vers −Z)"]
    L_ += RF.luau_orient_fn() + [
           "for _, model in Selection:Get() do",
           f"\tif not (model:IsA(\"Model\") and model.Name == \"{NAME}\") then",
           "\t\tcontinue",
           "\tend",
           ] + RF.luau_anchor_origin() + [
           "\tlocal orient = orientHead(model, FRONT.bone, FRONT.z, origin)",
           "\tlocal pivot = model:GetPivot() -- repères : origine au sol, au milieu du corps, −Z = avant",
           "\tfor _, p in model:GetDescendants() do",
           "\t\tif p:IsA(\"BasePart\") then",
           "\t\t\tp.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false",
           "\t\t\tlocal key = string.match(p.Name, \"_(%a+)$\") or \"\"",
           "\t\t\tlocal c = COLORS[key]",
           "\t\t\tif c then",
           "\t\t\t\tp.Color = Color3.fromHex(c.color)",
           "\t\t\t\tp.Material = c.material",
           "\t\t\tend",
           "\t\t\tif key == \"Anchor\" then",
           "\t\t\t\tp.Transparency = 1",
           "\t\t\t\tp.CastShadow = false",
           "\t\t\tend",
           "\t\tend",
           "\tend",
           ] + RF.luau_animator() + [
           "\tlocal folder = model:FindFirstChild(\"Animations\") or Instance.new(\"Folder\")",
           "\tfolder.Name = \"Animations\"",
           "\tfolder.Parent = model",
           "\tfor n, id in ANIMS do",
           "\t\tif id ~= \"\" and not folder:FindFirstChild(n) then",
           "\t\t\tlocal an = Instance.new(\"Animation\")",
           "\t\t\tan.Name = n",
           "\t\t\tan.AnimationId = id",
           "\t\t\tan.Parent = folder",
           "\t\tend",
           "\tend",
           "\tif not model:FindFirstChild(\"Markers\") then",
           "\t\tlocal host = Instance.new(\"Part\")",
           "\t\thost.Name = \"Markers\"",
           "\t\thost.Size = Vector3.new(0.2, 0.2, 0.2)",
           "\t\thost.Transparency = 1",
           "\t\thost.Anchored, host.CanCollide, host.CanTouch, host.CanQuery, host.CastShadow = true, false, false, false, false",
           "\t\thost.CFrame = pivot",
           "\t\tfor n, cf in MARKERS do",
           "\t\t\tlocal att = Instance.new(\"Attachment\")",
           "\t\t\tatt.Name = n",
           "\t\t\tatt.CFrame = cf",
           "\t\t\tatt.Parent = host",
           "\t\tend",
           "\t\thost.Parent = model",
           "\tend",
           "\tlocal bones = 0",
           "\tfor _, d in model:GetDescendants() do",
           "\t\tif d:IsA(\"Bone\") then",
           "\t\t\tbones += 1",
           "\t\tend",
           "\tend",
           "\tprint(`[MET] {model.Name} : {bones} os, {#folder:GetChildren()} animations, sens : {orient}`)",
           "end"]
    p = os.path.join(root, "tools", "blender", "finish_glisse_dog_studio.luau")
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L_) + "\n")
    print("FINISH", os.path.relpath(p, root), flush=True)


# =========================================================================================================
def write_fiche(root, models, dog, role):
    import kit_lot_common as L
    fr = V.fr
    rr = dog["rr"]
    x, y, z = dog["body_size"]
    intro = [
        "Échelle de la glisse (DEC-097 points 14, 15 et 20, liste validée par le créateur le 2026-12-09 à 12:02 UTC) : "
        "**luge en bois (Rare, +5 %)**, **snowboard (Épique, +10 %)**, **traîneau à chiens (Mythique, +20 %, capacité "
        "*Passager*)**. Vitesse et capacités en mode libre seulement, égalité en course (point 14) : rien dans les modèles.",
        "**Déjà au projet, non refaits** : skis (Légendaire : skis d'Émile et kit doré), motoneige (Divine : "
        "`MET_Vehicle_Snowmobile`), chiens de traîneau statiques du chenil (`MET_Animal_SledDog_*`).",
        "**Chiens de l'attelage** : les modèles `MET_Animal_SledDog_*` existants sont **statiques** (aucun os, aucune "
        "animation, vérifié dans `model_sled_dogs.py` et leur fiche). Un chien qui glisse sans bouger les pattes se verrait : "
        f"**nouveau modèle `{NAME}`** = géométrie identique au chien debout (harnais visible), squelette de 17 os, 3 "
        "animations (`Idle`, `Walk`, `Run`).",
        "Aucune marque, aucun logo, aucun texte (DEC-050). Modélisé par l'Art, aucune ressource extérieure ; l'image du "
        "dessus du snowboard est dessinée par le script.",
        "Prestige (Art Bible §55, catégorie « Glisse ») : luge 1/3/0/0/0/0 = **4** (Rare 4–6) ; snowboard 2/3/2/1/0/0 = **8** "
        "(Épique 8–10 ; P = gerbe de neige ambrée posée par le code) ; skis existants **12** ; traîneau 4/3/3/3/2/1 = **16** "
        "(Mythique 15–17 : forme unique, liseré braise et lanternes, braises, chiens qui courent, crépitement) ; motoneige "
        "Divine à relever (§62)."]
    dog_lines = [
        f"| Mesure (FBX relu) | Valeur |", "|---|---|",
        f"| Triangles | **{rr['triangles']}** (corps 560 + yeux, truffe, oreilles, collier, harnais ; `_Anchor` 8) |",
        f"| MeshParts | {len(rr['parts'])} ({', '.join('`' + k + '`' for k in rr['parts'])}) |",
        f"| Os | {rr['bones']} : {', '.join('`' + n + '`' for n in dog['bones'])} |",
        f"| Influences par sommet | {rr['max_influences']} au plus (limite Roblox 4) |",
        f"| Size du chien (MeshParts seules, sans `_Anchor`) | **{fr(x)} × {fr(y)} × {fr(z)} studs** (même géométrie que le chien "
        "debout, dont la fiche donne 3,59 en Z boîte `_Anchor` symétrique comprise) |",
        f"| Size avec `_Anchor` (boîte symétrique, pivot au sol au centre) | {fr(rr['size_studio'][0])} × {fr(rr['size_studio'][1])} × "
        f"{fr(rr['size_studio'][2])} studs |",
        f"| Fichier | `{dog['fbx']}` ({dog['fbx_kb']} Ko) |", "",
        "| Animation | Fichier | Durée | Images relues | Os animés relus |", "|---|---|---|---|---|"]
    for a in dog["anims"]:
        dog_lines.append(f"| `{a['name']}` | `{a['file']}` | {fr(a['seconds'])} s ({a['length']} images à 30 i/s) | {a['frames']} | "
                         f"{a['bones']} |")
    dog_lines += [
        "", "- `Run` : **galop rotatif** (postérieurs puis antérieurs, colonne qui se plie et s'étend, corps qui rebondit de "
        "0,12 stud, queue tendue) ; `Walk` : pas en séquence latérale ; `Idle` : halètement, queue qui fouette, appui qui "
        "change. Toutes en boucle, rotations d'os seulement (plus la hauteur de `Root` pour le galop).",
        "- Le code (Lead) joue `Run` pendant la descente (vitesse de lecture proportionnelle à la vitesse du traîneau), `Walk` "
        "au départ, `Idle` à l'arrêt ; les 4 chiens sont posés aux repères `Dog_*` du traîneau et déplacés avec lui (aucune "
        "physique propre). Décaler un peu la lecture entre les deux paires (0,1 s) pour casser la symétrie.",
        "- Robes : même règle que le chenil (couleur de `DogCoat`, 4 robes ; harnais rouge `Harness_Fabric`).",
        "- Repères (sous `Markers`, posés par `finish_glisse_dog_studio.luau`) : `Head` (crâne, regard −Z) et `Tug` (anneau "
        "de trait, au repos ; le trait du traîneau y arrive).",
        "", "**Import du chien animé (Studio Director, après le « oui »)**, skill `import-blender-roblox` §2 bis :",
        f"1. Envoyer `{dog['fbx']}` (type Model) et les 3 `anim_sled_dog_*.fbx` (type **Animation**, directement par Open Cloud).",
        "2. **Pas de `FinishImport`** (la RootPart du squelette fausse la mesure) : `ScaleTo(1 / 0,28)` si le modèle arrive à "
        f"1 m = 1 stud, mesure sur les MeshParts seules : **{fr(x)} × {fr(y)} × {fr(z)} studs** attendus.",
        "3. **Pas de demi-tour à la main** : la finition mesure le sens sur l'os de repère et fait le demi-tour si la tête "
        "arrive côté +Z (cas constaté le 2026-12-09) ; contrôle visuel obligatoire. Le modèle a une pièce fixe "
        "(`_Anchor`) : la RootPart du squelette doit exister ; sinon, translation seule puis rotation autour d'un point choisi.",
        "4. Coller les IDs d'animation dans `tools/blender/finish_glisse_dog_studio.luau` (table `ANIMS`), sélectionner le "
        "modèle, coller le script : sortie `[MET] MET_Animal_SledDog_Run : 17 os, 3 animations, sens : …`.",
        "5. Contrôle : `KeyframeSequenceProvider:GetKeyframeSequenceAsync` (noms des Poses = noms des os), puis "
        "`Animator:LoadAnimation` + `Animator:StepAnimations` en Édition (`Length > 0`), et capture de l'attelage."]
    sections = [("Synthèse (mesurée sur les FBX relus)", L.summary_rows(models, role)),
                (f"Chien de l'attelage animé `{NAME}` (squelette, 3 animations)", dog_lines),
                ("Prestige et capacités (pour l'économie et le Lead)", [
                    "| Objet | Rareté | S/D/L/P/M/Son | Total | Palier | Vitesse (mode libre) | Capacité |",
                    "|---|---|---|---|---|---|---|",
                    "| Luge en bois | Rare | 1/3/0/0/0/0 | 4 | 4–6 | +5 % | — (Rare : aucune) |",
                    "| Snowboard artisan | Épique | 2/3/2/1/0/0 | 8 | 8–10 | +10 % | à définir par l'économie (DEC-097 point 20) |",
                    "| Skis (existants) | Légendaire | 3/4/2/2/1/0 | 12 | 12–14 | +15 % | à définir |",
                    "| Traîneau à chiens | Mythique | 4/3/3/3/2/1 | 16 | 15–17 | +20 % | *Passager* (repère `Passenger`) |",
                    "| Motoneige (existante) | Divine | — | — | 18–22 | +25 % | *Passager*, *Grimpe* |",
                    "",
                    "Ordre tenu : 4 < 8 < 12 < 16. **Motoneige** : le modèle existant (`MET_Vehicle_Snowmobile`, motoneige de service "
                    "rouge) n'a pas la signature Divine (pièce `_Aurora`, poussière de cristal) : à habiller dans un lot suivant "
                    "(« Motoneige de l'aurore »), non demandé ici.",
                    "Le M du traîneau (2) vient des chiens qui courent et des lanternes de braise (flamme qui respire, code) ; le "
                    "son (1) est le crépitement proposé à ui-ux et au son (§55.6)."]),
                ("Image envoyée avec le lot", [
                    "- `assets/textures/glisse/MET_BoardTop_Artisan.png` (512 × 128, type Image) : dessus du snowboard, posé en "
                    "`TextureID` sur `MET_Glisse_Snowboard_A_BoardTop` (ou `SurfaceAppearance.ColorMap`). Sans elle, la pièce "
                    "garde la couleur noyer #7A5234 et reste juste.",
                    "- Aucune autre image : le bois des fixations et du traîneau (`WoodLight`) réutilise la texture déjà envoyée."])]
    limits = [
        "Rien n'est importé ; aucune capture Studio (qualité haute et basse à faire à l'import, DEC-025).",
        "Animations du chien vérifiées seulement dans Blender (planche `glisse_dog_poses.png`) ; la déformation de 6 MeshParts "
        "skinnées sur un même squelette est une première pour le projet (les animaux de décor n'avaient qu'une MeshPart "
        "skinnée) : à vérifier sur ce modèle à l'import.",
        "Normales personnalisées du chien (ombrage continu robe / masque) : présentes dans le FBX, prise en compte par "
        "l'importeur non vérifiée (déjà signalé pour le chenil).",
        "Lignes de l'attelage statiques : elles suivent le traîneau, pas le rebond des chiens (écart de quelques centièmes de "
        "stud au galop). Pas de physique des chiens : posés par le code.",
        "Particules (braises, gerbe de neige), lueur animée et sons : à la charge du code (Lead, ui-ux, son) ; repères fournis.",
        "Snowboard : pose de l'avatar (de profil, genoux fléchis) à faire par le code ou une animation dédiée (DEC-094, "
        "animations gratuites d'abord)."]
    d = dict(title="Échelle de la glisse, lot A (luge, snowboard, traîneau à chiens)", script="model_glisse.py",
             blend="assets/blender/glisse/glisse.blend (et glisse_dog.blend pour le chien animé)", models=models,
             renders=["assets/models/glisse/glisse_sheet.png", "assets/models/glisse/glisse_board_top.png",
                      "assets/models/glisse/glisse_attelage.png", "assets/models/glisse/glisse_dog_poses.png"],
             finish="finish_glisse_studio.luau", intro=intro, sections=sections, limits=limits)
    V.write_fiche(os.path.join(root, "docs", "reports", f"import-glisse-{V.TODAY}.md"), d)
    print("FICHE docs/reports/import-glisse-" + V.TODAY + ".md", flush=True)
