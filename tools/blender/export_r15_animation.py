# export_r15_animation.py : exporteur maison Blender (rig R15 de tools/blender/r15_rig.py) -> KeyframeSequence Roblox.
# Proprietaire : art-blender-artist. Aucun outil payant ni a installer : Blender 5.3 + Rojo 7 (deja installe).
#
# Usage : blender --background --factory-startup <animation.blend> --python tools/blender/export_r15_animation.py -- <racine>
#           [--armature R15] [--rate 30] [--out-dir assets/animations/r15]
# L'armature porte : met_anim_name (nom du KeyframeSequence et des fichiers), met_anim_start / met_anim_end (images),
# met_anim_loop (bool), met_anim_priority (Idle, Movement, Action, Action2, Action3, Action4, Core), et, facultatif,
# met_anim_parts (pieces clees, separees par des virgules : animation partielle, voir plus bas).
# Sorties : <out-dir>/<nom>.model.json (fichier Rojo : KeyframeSequence > Keyframe > Poses imbriquees) puis
#           `rojo build` -> <out-dir>/<nom>.rbxm (a publier par Open Cloud, type Animation).
#
# Methode (doc officielle Pose / Motor6D) : la Pose d'une piece porte le CFrame applique a Motor6D.Transform de
# l'articulation qui la relie a sa piece parente : Part1 = Part0 * C0 * Transform * C1^-1. Les C0 / C1 du R15 n'ont pas de
# rotation : Transform s'exprime dans les axes du personnage, autour du point d'articulation. Pour chaque os (= piece) et
# chaque image echantillonnee, apres IK et contraintes (depsgraph evalue) :
#   D_os = pose_bone.matrix @ bone.matrix_local^-1          (deplacement de l'os, repere de l'armature)
#   T = J^-1 @ D_parent^-1 @ D_os @ J                        (J = translation au point d'articulation au repos)
#   Roblox : rotation C @ R @ C^T, translation C @ t / 0,28  (C : Blender (x, y, z) -> Roblox (x, z, -y))
# Toutes les images sont des Keyframes (echantillonnage a `rate` images/s, easing Linear) : le mouvement des courbes de
# Blender (poignees, IK) est reproduit tel quel, sans dependre des styles d'easing de Roblox.
import bpy, sys, os, json, math, shutil, subprocess, tempfile
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import r15_rig as RIG

STUD = RIG.STUD
C3 = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))
PRIORITY = {"Idle": 0, "Movement": 1, "Action": 2, "Action2": 3, "Action3": 4, "Action4": 5, "Core": 1000}   # enum AnimationPriority
EASING_LINEAR, DIRECTION_IN = 0, 0                                                                             # PoseEasingStyle / Direction

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())


def opt(name, default):
    return argv[argv.index(name) + 1] if name in argv else default


RIG.load_values(os.path.join(root, "assets", "blender", "characters", "r15_rig_values.json"))
sc = bpy.context.scene
arm = bpy.data.objects[opt("--armature", "R15")]
name = arm["met_anim_name"]
f0, f1 = int(arm["met_anim_start"]), int(arm["met_anim_end"])
loop = bool(arm["met_anim_loop"])
priority = str(arm["met_anim_priority"])
fps = sc.render.fps / sc.render.fps_base
rate = float(opt("--rate", "30"))
out_dir = os.path.join(root, opt("--out-dir", "assets/animations/r15"))
os.makedirs(out_dir, exist_ok=True)

PARENT = {p1: p0 for _, p0, p1, _, _ in RIG.MOTORS}
ORDER = [p1 for _, _, p1, _, _ in RIG.MOTORS]
CHILDREN = {}
for _, p0, p1, _, _ in RIG.MOTORS:
    CHILDREN.setdefault(p0, []).append(p1)
bones = arm.data.bones
missing = [p for p in ["HumanoidRootPart"] + ORDER if p not in bones]
if missing:
    raise SystemExit(f"os manquants : {missing}")

# Animation partielle (ajout du 2026-12-17, geste « servir un client ») : propriete facultative met_anim_parts sur
# l'armature = pieces clees, separees par des virgules (ex. « UpperTorso,RightUpperArm,RightLowerArm,RightHand »).
# Seules ces pieces recoivent une Pose de poids 1 ; leurs ancetres non cles gardent une Pose de poids 0 (necessaire a
# l'imbrication, comme HumanoidRootPart : c'est ce que fait l'editeur d'animation de Roblox pour une piece non animee) ;
# les autres pieces n'ont AUCUNE Pose : l'animation du dessous (marche, attente) continue de les piloter.
# Sans cette propriete : toutes les pieces sont clees, comme avant.
_parts_opt = str(arm.get("met_anim_parts", "") or "")
KEYED = [p for p in ORDER if p in {q.strip() for q in _parts_opt.split(",") if q.strip()}] if _parts_opt.strip() else list(ORDER)
unknown = [q.strip() for q in _parts_opt.split(",") if q.strip() and q.strip() not in ORDER]
if unknown:
    raise SystemExit(f"met_anim_parts : pieces inconnues {unknown}")
NEEDED = set(KEYED)
for p in KEYED:
    q = PARENT[p]
    while q in PARENT:
        NEEDED.add(q)
        q = PARENT[q]


def r3(v, d=5):
    x = round(v, d)
    return 0.0 if x == 0 else x


def sample(frame_float):
    """Transform de chaque articulation (repere Roblox) a l'image donnee, plus les centres des pieces (controle)."""
    sc.frame_set(int(math.floor(frame_float)), subframe=frame_float - math.floor(frame_float))
    dg = bpy.context.evaluated_depsgraph_get()
    pe = arm.evaluated_get(dg).pose.bones
    D = {p: pe[p].matrix @ bones[p].matrix_local.inverted() for p in ["HumanoidRootPart"] + ORDER}
    T = {}
    for p in ORDER:
        J = Matrix.Translation(bones[p].head_local)
        M = J.inverted() @ D[PARENT[p]].inverted() @ D[p] @ J
        R = C3 @ M.to_3x3().normalized() @ C3.transposed()
        t = C3 @ M.translation / STUD
        T[p] = (t, R)
    cen = RIG.centers()
    world = {p: D[p] @ RIG.rb(cen[p]) for p in ORDER}          # centres des pieces dans Blender (metres)
    return T, {p: C3 @ v / STUD for p, v in world.items()}     # -> Roblox (studs)


step = fps / rate
times = []
k = 0
while f0 + k * step <= f1 + 1e-6:
    times.append(f0 + k * step)
    k += 1
if abs(times[-1] - f1) > 1e-6:
    times.append(float(f1))

frames = []
for fr in times:
    T, cen = sample(fr)
    frames.append(((fr - f0) / fps, T, cen))


def pose_json(part, T, weight=1):
    if part == "HumanoidRootPart":
        pos, rows, w = [0, 0, 0], [[1, 0, 0], [0, 1, 0], [0, 0, 1]], 0
    else:
        t, R = T[part]
        pos = [r3(t.x), r3(t.y), r3(t.z)]
        rows = [[r3(R[i][j], 6) for j in range(3)] for i in range(3)]
        w = weight if part in KEYED else 0
    node = {"name": part, "className": "Pose",
            "properties": {"CFrame": {"CFrame": {"position": pos, "orientation": rows}}, "Weight": w,
                           "EasingStyle": {"Enum": EASING_LINEAR}, "EasingDirection": {"Enum": DIRECTION_IN}}}
    kids = [pose_json(c, T) for c in CHILDREN.get(part, []) if c in NEEDED]
    if kids:
        node["children"] = kids
    return node


model = {"className": "KeyframeSequence",
         "properties": {"Loop": loop, "Priority": {"Enum": PRIORITY[priority]}},
         "children": [{"name": "Keyframe", "className": "Keyframe", "properties": {"Time": r3(t, 4)},
                       "children": [pose_json("HumanoidRootPart", T)]} for t, T, _ in frames]}
mj = os.path.join(out_dir, f"{name}.model.json")
with open(mj, "w", encoding="utf-8", newline="\n") as fh:
    json.dump(model, fh, separators=(",", ":"))

# ---- relecture du fichier ecrit : cinematique directe Roblox (Part1 = Part0 * C0 * Transform * C1^-1) contre Blender
data = json.load(open(mj, encoding="utf-8"))
A0 = {p1: Vector(a0) for _, _, p1, a0, _ in RIG.MOTORS}
A1 = {p1: Vector(a1) for _, _, p1, _, a1 in RIG.MOTORS}


def walk(node, out):
    out[node["name"]] = node["properties"]["CFrame"]["CFrame"]
    for c in node.get("children", []):
        walk(c, out)


IDENT = {"position": [0, 0, 0], "orientation": [[1, 0, 0], [0, 1, 0], [0, 0, 1]]}
err = 0.0
for (t, _, cen), kf in zip(frames, data["children"]):
    poses = {}
    walk(kf["children"][0], poses)
    W = {"HumanoidRootPart": Matrix.Translation(Vector(RIG.HRP_CENTER))}
    for p in ORDER:
        cf = poses.get(p, IDENT)          # piece sans Pose (animation partielle) : au repos dans Blender aussi (controle)
        M = Matrix([list(cf["orientation"][0]) + [cf["position"][0]], list(cf["orientation"][1]) + [cf["position"][1]],
                    list(cf["orientation"][2]) + [cf["position"][2]], [0, 0, 0, 1]])
        W[p] = W[PARENT[p]] @ Matrix.Translation(A0[p]) @ M @ Matrix.Translation(A1[p]).inverted()
        err = max(err, (W[p].translation - cen[p]).length)

# ---- rojo build -> .rbxm (projet temporaire : Rojo exige un fichier de projet)
rojo = shutil.which("rojo") or os.path.join(os.environ.get("LOCALAPPDATA", ""), "RobloxTools", "bin", "rojo.exe")
rbxm = os.path.join(out_dir, f"{name}.rbxm")
tmp = tempfile.mkdtemp(prefix="met_anim_")
try:
    shutil.copy(mj, os.path.join(tmp, "Anim.model.json"))
    json.dump({"name": name, "tree": {"$path": "Anim.model.json"}}, open(os.path.join(tmp, "default.project.json"), "w"))
    res = subprocess.run([rojo, "build", os.path.join(tmp, "default.project.json"), "-o", rbxm], capture_output=True, text=True)
    print("ROJO", res.returncode, (res.stdout + res.stderr).strip().replace("\n", " | "), flush=True)
finally:
    shutil.rmtree(tmp, ignore_errors=True)

n_kf = len(frames)
print(f"EXPORT_R15 name={name} keyframes={n_kf} poses={n_kf * len(KEYED)} length={frames[-1][0]:.4f}s loop={loop} "
      f"priority={priority}({PRIORITY[priority]}) rate={rate:g} model_json={os.path.getsize(mj)}B "
      f"rbxm={os.path.getsize(rbxm) if os.path.exists(rbxm) else 0}B", flush=True)
if len(KEYED) < len(ORDER):
    # pieces non clees : elles doivent etre au repos dans Blender (sinon l'apercu montre un mouvement qui n'est pas exporte)
    stray = max(max(T[p][0].length, max(abs(T[p][1][i][j] - (1.0 if i == j else 0.0)) for i in range(3) for j in range(3)))
                for _, T, _ in frames for p in ORDER if p not in KEYED)
    print(f"PARTS keyed={','.join(KEYED)} | weight0={','.join(p for p in ORDER if p in NEEDED and p not in KEYED) or '-'} | "
          f"sans_pose={','.join(p for p in ORDER if p not in NEEDED) or '-'} | ecart_max_au_repos_des_non_clees={stray:.5f}",
          flush=True)
first, last = frames[0][1], frames[-1][1]
gap = max(max((first[p][0] - last[p][0]).length, max(abs(first[p][1][i][j] - last[p][1][i][j]) for i in range(3) for j in range(3)))
          for p in ORDER)
print(f"CHECK fk_reread_max_err={err:.5f} studs loop_gap_first_last={gap:.5f}", flush=True)
