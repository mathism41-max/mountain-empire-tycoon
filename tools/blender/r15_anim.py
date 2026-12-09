# r15_anim.py : outils communs des animations R15 (DEC-115) : IK, cles en axes du personnage, scene d'apercu neutre,
# video MP4 et planche. Proprietaire : art-blender-artist. Utilise par anim_r15_*.py ; rien a la main.
#
# Axes de travail (Blender, studs) : x = droite du personnage, y = AVANT (le personnage regarde +Y), z = haut.
# Rotations en degres autour de ces axes, appliquees dans le repere du parent (comme Motor6D.Transform dans Roblox) :
#   rx < 0 : buste penche en avant / bras vers l'arriere ; rx > 0 : bras vers l'avant, tete qui se releve.
#   rz > 0 : le cote droit (+x) avance (torsion) ; ry : inclinaison laterale.
import bpy, os, sys, math, subprocess, shutil
import numpy as np
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import r15_rig as RIG

U = RIG.STUD
FPS = 30


def fr(t):
    return 1 + t * FPS


def new_scene(root):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    RIG.load_values(os.path.join(root, "assets", "blender", "characters", "r15_rig_values.json"))
    sc = bpy.context.scene
    sc.render.fps, sc.render.fps_base = FPS, 1.0
    return sc


def empty(name, loc=(0, 0, 0), coll=None, size=0.3):
    e = bpy.data.objects.new(name, None)
    e.empty_display_size = size * U
    e.location = Vector(loc) * U
    (coll or bpy.context.scene.collection).objects.link(e)
    return e


def ik(arm, bone, target, pole):
    c = arm.pose.bones[bone].constraints.new("IK")
    c.target = target
    c.pole_target = pole
    c.chain_count = 2
    c.use_tail = True
    return c


def calibrate_pole(arm, con, bend_target):
    """Choisit pole_angle pour que le coude / genou aille vers le pole (essai de 4 angles sur une pose pliee)."""
    tgt = con.target
    keep = tgt.location.copy()
    tgt.location = Vector(bend_target) * U
    best = None
    owner = next(p for p in arm.pose.bones if con in p.constraints[:])
    upper = owner.parent
    for ang in (0, 90, -90, 180):
        con.pole_angle = math.radians(ang)
        bpy.context.view_layer.update()
        mid = (upper.head + owner.tail) / 2
        d = (owner.head - mid).normalized().dot((con.pole_target.matrix_world.translation - arm.matrix_world @ mid).normalized())
        if best is None or d > best[0]:
            best = (d, ang)
    con.pole_angle = math.radians(best[1])
    tgt.location = keep
    bpy.context.view_layer.update()
    return best[1]


def copy_rot(arm, bone, target):
    c = arm.pose.bones[bone].constraints.new("COPY_ROTATION")
    c.target = target
    return c


def copy_loc(target_empty, socket):
    c = target_empty.constraints.new("COPY_LOCATION")
    c.target = socket
    c.influence = 0.0
    return c


def _basis_rot(pb, rx, ry, rz):
    B = pb.bone.matrix_local.to_3x3()
    R = Euler((math.radians(rx), math.radians(ry), math.radians(rz)), "XYZ").to_matrix()
    return (B.inverted() @ R @ B).to_quaternion()


def key_rot(arm, bone, t, rx=0.0, ry=0.0, rz=0.0, interp=None):
    pb = arm.pose.bones[bone]
    pb.rotation_mode = "QUATERNION"
    q = _basis_rot(pb, rx, ry, rz)
    prev = pb.rotation_quaternion.copy()
    if q.dot(prev) < 0:
        q.negate()
    pb.rotation_quaternion = q
    pb.keyframe_insert("rotation_quaternion", frame=fr(t))
    _interp(arm, f'pose.bones["{bone}"].rotation_quaternion', t, interp)


def key_loc(arm, bone, t, x=0.0, y=0.0, z=0.0, interp=None):
    pb = arm.pose.bones[bone]
    pb.location = pb.bone.matrix_local.to_3x3().inverted() @ (Vector((x, y, z)) * U)
    pb.keyframe_insert("location", frame=fr(t))
    _interp(arm, f'pose.bones["{bone}"].location', t, interp)


def key_obj(ob, t, loc=None, rot=None, interp=None):
    if loc is not None:
        ob.location = Vector(loc) * U
        ob.keyframe_insert("location", frame=fr(t))
        _interp(ob, "location", t, interp)
    if rot is not None:
        ob.rotation_euler = Euler([math.radians(a) for a in rot], "XYZ")
        ob.keyframe_insert("rotation_euler", frame=fr(t))
        _interp(ob, "rotation_euler", t, interp)


def key_value(owner, path, t, value, interp=None):
    """Valeur animee quelconque (ex. influence d'une contrainte)."""
    obj, attr = owner
    setattr(obj, attr, value)
    obj.keyframe_insert(attr, frame=fr(t))


def fcurves(idb):
    ad = idb.animation_data
    if not ad or not ad.action:
        return []
    act = ad.action
    try:
        return list(act.fcurves)
    except AttributeError:
        return list(act.layers[0].strips[0].channelbag(ad.action_slot).fcurves)


def _interp(idb, path, t, interp):
    if not interp:
        return
    mode, easing = (interp + ":AUTO").split(":")[:2]
    for fc in fcurves(idb):
        if fc.data_path == path:
            for kp in fc.keyframe_points:
                if abs(kp.co.x - fr(t)) < 1e-3:
                    kp.interpolation = mode
                    kp.easing = easing


def make_cyclic(idbs):
    for idb in idbs:
        for fc in fcurves(idb):
            if not any(m.type == "CYCLES" for m in fc.modifiers):
                fc.modifiers.new("CYCLES")
            fc.update()


# ------------------------------------------------------------------------------------------------- apercu
def preview_stage(sc, floor_checker=False):
    sc.render.engine = "BLENDER_EEVEE"
    try:
        sc.eevee.taa_render_samples = 16
    except Exception:
        pass
    sc.render.resolution_x, sc.render.resolution_y = 640, 360
    try:
        sc.view_settings.view_transform = "AgX"
    except Exception:
        pass
    w = bpy.data.worlds.new("Neutral")
    sc.world = w
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.55, 0.58, 0.62, 1)
    bg.inputs["Strength"].default_value = 0.9
    sd = bpy.data.lights.new("Key", "SUN")
    sd.energy = 3.2
    sd.angle = math.radians(4)
    sun = bpy.data.objects.new("Key", sd)
    sun.rotation_euler = Euler((math.radians(48), 0, math.radians(-40)), "XYZ")
    sc.collection.objects.link(sun)
    me = bpy.data.meshes.new("Floor")
    s = 60 * U
    me.from_pydata([(-s, -s, 0), (s, -s, 0), (s, s, 0), (-s, s, 0)], [], [(0, 1, 2, 3)])
    me.uv_layers.new()
    m = bpy.data.materials.new("M_Floor")
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value = 0.9
    mapping = None
    if floor_checker:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        mapping = nt.nodes.new("ShaderNodeMapping")
        chk = nt.nodes.new("ShaderNodeTexChecker")
        chk.inputs["Scale"].default_value = 1.0
        chk.inputs["Color1"].default_value = (0.62, 0.64, 0.67, 1)
        chk.inputs["Color2"].default_value = (0.5, 0.52, 0.56, 1)
        nt.links.new(tc.outputs["Object"], mapping.inputs["Vector"])
        mapping.inputs["Scale"].default_value = (1 / (2 * U), 1 / (2 * U), 1)          # cases de 2 studs
        nt.links.new(mapping.outputs["Vector"], chk.inputs["Vector"])
        nt.links.new(chk.outputs["Color"], b.inputs["Base Color"])
    else:
        b.inputs["Base Color"].default_value = (0.6, 0.62, 0.65, 1)
    me.materials.append(m)
    fl = bpy.data.objects.new("Floor", me)
    sc.collection.objects.link(fl)
    return mapping


def camera(sc, loc, look, lens=40):
    cd = bpy.data.cameras.new("Cam")
    cd.lens = lens
    cam = bpy.data.objects.new("Cam", cd)
    sc.collection.objects.link(cam)
    cam.location = Vector(loc) * U
    d = (Vector(look) - Vector(loc))
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    return cam


def ffmpeg_exe():
    for p in (shutil.which("ffmpeg"), os.path.join(os.environ.get("LOCALAPPDATA", ""), "Microsoft", "WinGet", "Links", "ffmpeg.exe")):
        if p and os.path.exists(p):
            return p
    return None


def render_preview(sc, out_mp4, f_start, f_end, sheet_times, sheet_path, tmpdir, label=""):
    """Images PNG de f_start a f_end, puis MP4 H.264 (ffmpeg du poste, sinon FFMPEG de Blender) et planche 3 x 2."""
    os.makedirs(tmpdir, exist_ok=True)
    sc.frame_start, sc.frame_end = f_start, f_end
    sc.render.image_settings.file_format = "PNG"
    sc.render.filepath = os.path.join(tmpdir, "f_")
    bpy.ops.render.render(animation=True)
    ff = ffmpeg_exe()
    os.makedirs(os.path.dirname(out_mp4), exist_ok=True)
    if ff:
        cmd = [ff, "-y", "-loglevel", "error", "-framerate", str(FPS), "-start_number", str(f_start), "-i",
               os.path.join(tmpdir, "f_%04d.png"), "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "20", out_mp4]
        r = subprocess.run(cmd, capture_output=True, text=True)
        print("FFMPEG", r.returncode, r.stderr.strip()[:300], flush=True)
    else:
        print("FFMPEG absent : pas de MP4", flush=True)
    # planche
    tiles = []
    for t in sheet_times:
        f = int(round(fr(t)))
        p = os.path.join(tmpdir, f"f_{f:04d}.png")
        im = bpy.data.images.load(p)
        w, h = im.size
        a = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)
        tiles.append(a)
    cols, rows = 3, (len(tiles) + 2) // 3
    h, w = tiles[0].shape[:2]
    out = np.ones((h * rows + 6 * (rows - 1), w * cols + 6 * (cols - 1), 4), dtype=np.float32)
    for k, a in enumerate(tiles):
        r, c = divmod(k, cols)
        y0 = (rows - 1 - r) * (h + 6)
        out[y0:y0 + h, c * (w + 6):c * (w + 6) + w] = a
    img = bpy.data.images.new("sheet", out.shape[1], out.shape[0])
    img.pixels = out.ravel()
    img.filepath_raw = sheet_path
    img.file_format = "PNG"
    img.save()
    print(f"SHEET {os.path.basename(sheet_path)} {out.shape[1]}x{out.shape[0]} temps={list(sheet_times)}", flush=True)


# ------------------------------------------------------------------------------------------------- IK analytique
def bake_two_bone(arm, upper, lower, target, pole, frames):
    """IK a deux os calcule a la main puis cle en rotations (FK) a chaque image : sur un membre droit au repos (jambes R15),
    le solveur IK de Blender peut rester tendu ou plier a l'envers ; ici le genou va toujours vers le pole.
    Retire ensuite la contrainte IK de `lower`. La cheville vise target (Copy Rotation du pied conservee)."""
    pu, pl = arm.pose.bones[upper], arm.pose.bones[lower]
    for c in list(pl.constraints):
        if c.type == "IK":
            pl.constraints.remove(c)
    L1, L2 = pu.bone.length, pl.bone.length
    for pb in (pu, pl):
        pb.rotation_mode = "QUATERNION"
    sc = bpy.context.scene
    prev = {}
    miss = 0.0
    for f in frames:
        sc.frame_set(f)
        for pb in (pu, pl):
            pb.rotation_quaternion = (1, 0, 0, 0)
        bpy.context.view_layer.update()
        hip = pu.head.copy()
        tgt = arm.matrix_world.inverted() @ target.matrix_world.translation
        pol = arm.matrix_world.inverted() @ pole.matrix_world.translation
        v = tgt - hip
        d = min(max(v.length, 1e-4), (L1 + L2) * 0.9999)
        miss = max(miss, v.length - d)
        u = v.normalized()
        n = (pol - hip) - u * (pol - hip).dot(u)
        n = n.normalized() if n.length > 1e-6 else Vector((0, 1, 0))
        a = (L1 * L1 - L2 * L2 + d * d) / (2 * d)
        h = math.sqrt(max(L1 * L1 - a * a, 0.0))
        knee = hip + u * a + n * h
        ankle = hip + u * d
        for pb, aim in ((pu, knee), (pl, ankle)):
            bpy.context.view_layer.update()
            M = pb.matrix.copy()
            q = M.col[1].xyz.normalized().rotation_difference((aim - M.translation).normalized())
            pb.matrix = Matrix.Translation(M.translation) @ q.to_matrix().to_4x4() @ M.to_3x3().to_4x4()
            bpy.context.view_layer.update()
            cur = pb.rotation_quaternion.copy()
            if pb.name in prev and cur.dot(prev[pb.name]) < 0:
                cur.negate()
                pb.rotation_quaternion = cur
            prev[pb.name] = cur.copy()
            pb.keyframe_insert("rotation_quaternion", frame=f)
    return miss / U          # plus grand ecart cheville / cible (studs) quand la cible est hors de portee
