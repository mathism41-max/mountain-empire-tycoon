# anim_r15_basics.py : animations R15 de base des visiteurs et du joueur (DEC-115, DEC-117), meme chaine que Run_R15 :
# rig R15 de r15_rig.py, outils de r15_anim.py, export par export_r15_animation.py (.model.json puis rojo build .rbxm).
# Proprietaire : art-blender-artist. Rien a la main, rien de copie d'un autre jeu.
#
# Usage : blender --background --factory-startup --python tools/blender/anim_r15_basics.py -- <racine> <Clip> [--preview]
#   <Clip> : Ski | Queue | Idle | Walk | Wave | Sit, et gestes : MarcelPoint | MarcelOffer | MarcelClap | SteveLeanRise
# Sorties : assets/blender/characters/anim_<clip>_r15.blend (armature « R15 » avec met_anim_*), et avec --preview :
#   assets/animations/r15/preview/<Clip>_R15.mp4 (480 x 270) et <Clip>_R15_planche.png.
# Export : blender --background --factory-startup <blend> --python tools/blender/export_r15_animation.py -- <racine>
#
# Methode : chaque image du cycle est calculee (fonctions periodiques ou courbes d'Hermite sur des poses cles), donc la
# boucle est exacte (image N+1 = image 1). Jambes : IK analytique cle image par image (r15_anim.bake_two_bone, genou vers
# l'avant), pieds a plat par Copy Rotation des cibles (repos du pied compense : l'os du pied penche de ~11 degres au repos).
# Bras : FK (balancements) ou meme IK analytique quand la main vise un point (batons, mains frottees, salut, cuisses) ;
# les cibles des mains suivent le buste (point defini dans le repere du buste au repos, transporte a chaque image).
# Axes (studs) : x = droite du personnage, y = AVANT, z = haut. Rotations (degres) : voir r15_anim.py.
import bpy, sys, os, math
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import r15_rig as RIG
import r15_anim as A

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
pos = [a for a in argv if not a.startswith("--")]
root = os.path.abspath(pos[0] if pos else os.getcwd())
CLIP = pos[1] if len(pos) > 1 else "Ski"
U = A.U
TAU = 2 * math.pi


# ------------------------------------------------------------------------------------------------- petits outils
def smooth(u):
    u = min(max(u, 0.0), 1.0)
    return u * u * (3 - 2 * u)


def bump(t, t0, t1):
    """0 hors de [t0, t1], cloche douce (sin^2) dedans."""
    if t <= t0 or t >= t1:
        return 0.0
    return math.sin(math.pi * (t - t0) / (t1 - t0)) ** 2


def hermite(keys, t, period=None):
    """Courbe lisse passant par les cles (t, valeur) ; tangentes par differences finies (non uniformes), plates aux
    extremites si pas de periode. Valeur scalaire ou tuple."""
    ks = sorted(keys)
    if period:
        t = t % period
        ks = [(ks[-2][0] - period, ks[-2][1])] + ks + [(ks[1][0] + period, ks[1][1])] if ks[-1][0] >= period - 1e-9 else \
            [(ks[-1][0] - period, ks[-1][1])] + ks + [(ks[0][0] + period, ks[0][1])]
    else:
        if t <= ks[0][0]:
            return ks[0][1]
        if t >= ks[-1][0]:
            return ks[-1][1]
    i = max(j for j in range(len(ks) - 1) if ks[j][0] <= t)
    i = min(i, len(ks) - 2)
    (t1, v1), (t2, v2) = ks[i], ks[i + 1]
    scalar = not isinstance(v1, (tuple, list))
    V = lambda v: (v,) if scalar else tuple(v)
    v1, v2 = V(v1), V(v2)
    v0 = V(ks[i - 1][1]) if i > 0 else None
    v3 = V(ks[i + 2][1]) if i + 2 < len(ks) else None
    t0 = ks[i - 1][0] if i > 0 else None
    t3 = ks[i + 2][0] if i + 2 < len(ks) else None
    h = t2 - t1
    u = (t - t1) / h if h > 0 else 0.0
    out = []
    for c in range(len(v1)):
        m1 = (v2[c] - v0[c]) / (t2 - t0) * h if v0 is not None else 0.0
        m2 = (v3[c] - v1[c]) / (t3 - t1) * h if v3 is not None else 0.0
        # pas de depassement sur une tenue (cle egale a sa voisine)
        if v0 is not None and abs(v1[c] - v0[c]) < 1e-9:
            m1 = 0.0
        if v3 is not None and abs(v3[c] - v2[c]) < 1e-9:
            m2 = 0.0
        h00, h10, h01, h11 = 2 * u ** 3 - 3 * u ** 2 + 1, u ** 3 - 2 * u ** 2 + u, -2 * u ** 3 + 3 * u ** 2, u ** 3 - u ** 2
        out.append(h00 * v1[c] + h10 * m1 + h01 * v2[c] + h11 * m2)
    return out[0] if scalar else tuple(out)


def key_world(ob, f, loc_studs, rot_matrix=None):
    ob.location = Vector(loc_studs) * U
    ob.keyframe_insert("location", frame=f)
    if rot_matrix is not None:
        ob.rotation_mode = "XYZ"
        e = rot_matrix.to_euler("XYZ", ob.rotation_euler)
        ob.rotation_euler = e
        ob.keyframe_insert("rotation_euler", frame=f)


def deform(arm, bone):
    pb = arm.pose.bones[bone]
    return pb.matrix @ pb.bone.matrix_local.inverted()


def follow(arm, bone, pt):
    """Point defini dans le repere du personnage au repos (studs), transporte par l'os (image courante) -> studs."""
    return (deform(arm, bone) @ (Vector(pt) * U)) / U


def rot_deg(rx=0.0, ry=0.0, rz=0.0):
    return Euler((math.radians(rx), math.radians(ry), math.radians(rz)), "XYZ").to_matrix()


SIDES = ((-1, "Left"), (1, "Right"))


# ------------------------------------------------------------------------------------------------- scene commune
sc = A.new_scene(root)
arm, parts = RIG.build("R15")
J = {k: Vector((v.x, -v.z, v.y)) for k, v in RIG.joints().items()}      # articulations au repos, (x, avant, haut) studs
ANKLE_Z = J["RightFoot"].z
FOOT_REST = {s: arm.data.bones[f"{side}Foot"].matrix_local.to_3x3() for s, side in SIDES}
print(f"FOOT_REST_PITCH {math.degrees(FOOT_REST[1].to_euler().x):.2f} deg (compense dans les cibles des pieds)", flush=True)


def foot_rot(s, pitch=0.0, roll=0.0, yaw=0.0):
    """Orientation monde de l'os du pied : a plat (repos) puis bascule pitch (>0 pointe en l'air), roulis, lacet."""
    return rot_deg(pitch, roll, yaw) @ FOOT_REST[s]


def make_leg_ik(pole_y=4.0, pole_z=1.6):
    ft, kp = {}, {}
    for s, side in SIDES:
        ft[s] = A.empty(f"IK_Foot{side}", (s * 0.5, 0, ANKLE_Z))
        kp[s] = A.empty(f"Pole_Knee{side}", (s * 0.55, pole_y, pole_z))
        A.ik(arm, f"{side}LowerLeg", ft[s], kp[s])
        A.copy_rot(arm, f"{side}Foot", ft[s])
    return ft, kp


def make_arm_targets():
    ht, ep = {}, {}
    for s, side in SIDES:
        ht[s] = A.empty(f"IK_Hand{side}", (J[f"{side}Hand"].x, J[f"{side}Hand"].y, J[f"{side}Hand"].z))
        ep[s] = A.empty(f"Pole_Elbow{side}", (s * 2.6, -1.0, 2.6))
    return ht, ep


def bake_legs(ft, kp, frames):
    for s, side in SIDES:
        miss = A.bake_two_bone(arm, f"{side}UpperLeg", f"{side}LowerLeg", ft[s], kp[s], frames)
        print(f"LEG_IK {side} ecart_max_cheville_cible={miss:.3f} studs", flush=True)


def bake_arms(ht, ep, frames, sides=(-1, 1)):
    for s, side in SIDES:
        if s in sides:
            miss = A.bake_two_bone(arm, f"{side}UpperArm", f"{side}LowerArm", ht[s], ep[s], frames)
            print(f"ARM_IK {side} ecart_max_poignet_cible={miss:.3f} studs", flush=True)


def key_hand_targets(ht, ep, frames, t_of, hand_fn, bone="UpperTorso", sides=(-1, 1)):
    """hand_fn(s, t) -> (point poignet, point coude-pole), dans le repere de `bone` au repos (studs)."""
    for f in frames:
        sc.frame_set(f)
        t = t_of(f)
        for s in sides:
            w, e = hand_fn(s, t)
            b = bone(s) if callable(bone) else bone
            key_world(ht[s], f, follow(arm, b, w))
            key_world(ep[s], f, follow(arm, b, e))


def finish(name, n_end, loop, priority, objs):
    A.make_cyclic(objs) if loop else None
    arm["met_anim_name"] = name
    arm["met_anim_start"], arm["met_anim_end"] = 1, n_end
    arm["met_anim_loop"] = loop
    arm["met_anim_priority"] = priority
    sc.frame_start, sc.frame_end = 1, n_end


def prop_box(name, size, color, coll):
    me = bpy.data.meshes.new(name)
    sx, sy, sz = (v * U / 2 for v in size)
    me.from_pydata([(x, y, z) for x in (-sx, sx) for y in (-sy, sy) for z in (-sz, sz)], [],
                   [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
    m = bpy.data.materials.new("M_" + name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = color
    b.inputs["Roughness"].default_value = 0.5
    me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    return ob


def attach(ob, bone, world_matrix):
    """Pose l'objet a sa place monde (image courante) puis le rattache a l'os en gardant la place."""
    ob.matrix_world = world_matrix
    bpy.context.view_layer.update()
    mw = ob.matrix_world.copy()
    ob.parent = arm
    ob.parent_type = "BONE"
    ob.parent_bone = bone
    bpy.context.view_layer.update()
    ob.matrix_world = mw


# ================================================================================================= SKI
def clip_ski():
    """Position de glisse : genoux flechis, buste penche, mains devant (batons), leger balancement lateral avec prise de
    carres, petit pompage. Boucle 2 s (60 images), Movement. Pieds fixes (les skis du jeu sont sous les pieds)."""
    N = 60
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ft, kp = make_leg_ik(pole_y=4.0, pole_z=2.0)
    ht, ep = make_arm_targets()
    for f in frames:
        w = TAU * (f - 1) / N
        sway, pump = math.sin(w), math.sin(2 * w + 0.6)
        A.key_loc(arm, "LowerTorso", t_of(f), 0.11 * sway, -0.16, -0.34 + 0.05 * pump)
        A.key_rot(arm, "LowerTorso", t_of(f), -17, -2.5 * sway, 4 * math.sin(w + 1.2))
        A.key_rot(arm, "UpperTorso", t_of(f), -13 + 1.5 * pump, 4.5 * sway, -3.2 * math.sin(w + 1.2))
        A.key_rot(arm, "Head", t_of(f), 24 - 1.5 * pump, -2 * sway, -1.0 * math.sin(w + 1.2))
        for s, side in SIDES:
            # carres : les deux skis basculent du cote ou partent les hanches
            key_world(ft[s], f, (s * 0.55, 0.05, ANKLE_Z), foot_rot(s, 0, 6 * sway, 0))
            A.key_rot(arm, f"{side}Hand", t_of(f), -12, 0, s * -6)

    def hands(s, t):
        w = TAU * t * A.FPS / N
        sw = math.sin(w)
        # mains devant, un peu ecartees ; le baton du cote exterieur avance un peu (petit planter de baton)
        return ((s * 1.55, 1.0 + 0.10 * s * sw, 2.95 - 0.05 * s * sw), (s * 3.0, -1.0, 2.6))

    key_hand_targets(ht, ep, frames, t_of, hands)
    A.make_cyclic([arm] + list(ft.values()) + list(kp.values()) + list(ht.values()) + list(ep.values()))
    bake_legs(ft, kp, frames)
    bake_arms(ht, ep, frames)
    finish("Ski_R15", N + 1, True, "Movement", [arm])
    return N, t_of


def preview_ski(N, t_of):
    props = bpy.data.collections.new("Props")
    sc.collection.children.link(props)
    sc.frame_set(1)
    for s, side in SIDES:
        ski = prop_box(f"Ski{side}", (0.35, 5.2, 0.12), (0.75, 0.12, 0.1, 1), props)
        fm = arm.matrix_world @ arm.pose.bones[f"{side}Foot"].matrix
        c = (fm @ Vector((0, 0, 0)))
        attach(ski, f"{side}Foot", Matrix.Translation(Vector((c.x, (0.05 + 0.6) * U, -0.06 * U))))
        # baton : de la main vers le sol, en arriere
        pole = prop_box(f"Pole{side}", (0.09, 0.09, 3.4), (0.15, 0.15, 0.17, 1), props)
        hm = arm.matrix_world @ arm.pose.bones[f"{side}Hand"].matrix
        hc = hm @ Vector((0, 0.15 * U, 0))
        d = Vector((s * 0.12, -0.45, -1.0)).normalized()
        R = d.to_track_quat("-Z", "Y").to_matrix().to_4x4()
        attach(pole, f"{side}Hand", Matrix.Translation(hc + d * (1.6 * U)) @ R)
    mapping = A.preview_stage(sc, floor_checker=True)
    bpy.data.objects["Floor"].location.z = -0.12 * U
    return mapping, 14.0, (-9.5, 7.5, 4.6), (0, 0.6, 2.0), (0, 10, 20, 30, 40, 50)


# ================================================================================================= QUEUE
def clip_queue():
    """Pietinement dans la file : il a froid, tape des pieds (gauche, droite, gauche, droite), se frotte les mains devant
    le ventre, puis regarde vers l'avant de la file. Boucle 3 s (90 images), Idle."""
    N = 90
    T = N / A.FPS
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ft, kp = make_leg_ik()
    ht, ep = make_arm_targets()
    LIFTS = {-1: ((0.10, 0.48), (1.00, 1.38)), 1: ((0.55, 0.93), (1.45, 1.83))}
    YAW = [(0.0, 0.0), (1.85, 0.0), (2.2, 22.0), (2.65, 22.0), (3.0, 0.0)]
    for f in frames:
        t = t_of(f)
        lift = {s: sum(bump(t, a, b) for a, b in LIFTS[s]) for s in (-1, 1)}
        # poids sur le pied d'appui : hanches vers le pied qui reste au sol
        shift = 0.09 * (lift[-1] - lift[1])
        stamp = sum(bump(t, b - 0.06, b + 0.12) for s in (-1, 1) for _, b in LIFTS[s])
        A.key_loc(arm, "LowerTorso", t, shift, 0, -0.05 - 0.04 * stamp)
        A.key_rot(arm, "LowerTorso", t, -2, 2.5 * (lift[1] - lift[-1]), 0)
        breath = math.sin(TAU * 2 * t / T)
        A.key_rot(arm, "UpperTorso", t, -5 + 1.0 * breath, -2.0 * (lift[1] - lift[-1]), 0)
        yaw = hermite(YAW, t)
        look_down = 8 * (1 - smooth((t - 1.8) / 0.4)) + 8 * smooth((t - 2.75) / 0.25)   # regarde ses pieds, puis la file
        A.key_rot(arm, "Head", t, -look_down + 2, 0.15 * yaw, yaw)
        for s, side in SIDES:
            l = lift[s]
            key_world(ft[s], f, (s * 0.5, 0.02 + 0.06 * l, ANKLE_Z + 0.24 * l), foot_rot(s, -12 * l, 0, -s * 5))
            A.key_rot(arm, f"{side}Hand", t, 0, 0, 0)

    def hands(s, t):
        rub = 0.13 * math.sin(TAU * 3.0 * t / T * 2) * (0.35 + 0.65 * smooth((t - 1.75) / 0.2) * (1 - smooth((t - 2.6) / 0.25)))
        # mains devant le ventre, un peu ecartees, qui se frottent (montee / descente alternee)
        return ((s * 0.86, 1.12, 2.62 + s * rub), (s * 2.3, -0.6, 1.9))

    key_hand_targets(ht, ep, frames, t_of, hands)
    A.make_cyclic([arm] + list(ft.values()) + list(kp.values()) + list(ht.values()) + list(ep.values()))
    bake_legs(ft, kp, frames)
    bake_arms(ht, ep, frames)
    finish("Queue_R15", N + 1, True, "Idle", [arm])
    return N, t_of


def preview_static(cam, look, sheet_frames):
    def f(N=None, t_of=None):
        A.preview_stage(sc, floor_checker=False)
        return None, 0.0, cam, look, sheet_frames
    return f


# ================================================================================================= IDLE
def clip_idle():
    """Attente debout, au style des autres : respiration, transfert de poids d'une jambe a l'autre, un regard sur le cote
    puis de l'autre. Boucle 4 s (120 images), Idle. Pieds fixes, legere ouverture des pointes."""
    N = 120
    T = N / A.FPS
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ft, kp = make_leg_ik()
    YAW = [(0.0, 0.0), (0.8, 0.0), (1.3, 18.0), (2.0, 18.0), (2.5, 0.0), (3.0, -7.0), (3.5, -7.0), (4.0, 0.0)]
    for f in frames:
        t = t_of(f)
        w = TAU * t / T
        sway, breath = math.sin(w), math.sin(2 * w)
        A.key_loc(arm, "LowerTorso", t, 0.06 * sway, 0, -0.05 + 0.012 * breath)
        A.key_rot(arm, "LowerTorso", t, -1, 2.0 * sway, 2.0 * math.sin(w + 0.6))
        A.key_rot(arm, "UpperTorso", t, -1.5 + 1.3 * breath, -2.2 * sway, -1.2 * math.sin(w + 0.6))
        yaw = hermite(YAW, t)
        A.key_rot(arm, "Head", t, 1.5 - 0.8 * breath, 0.12 * yaw - 0.5 * sway, yaw)
        for s, side in SIDES:
            key_world(ft[s], f, (s * 0.5, 0.0, ANKLE_Z), foot_rot(s, 0, 0, -s * 6))
            A.key_rot(arm, f"{side}UpperArm", t, 2.5 + 1.5 * math.sin(w + 0.9 + s * 0.4), -s * (4.0 + 1.0 * breath), 0)
            A.key_rot(arm, f"{side}LowerArm", t, 11 + 1.5 * math.sin(w + 1.4), 0, 0)
            A.key_rot(arm, f"{side}Hand", t, 6, 0, 0)
    A.make_cyclic([arm] + list(ft.values()) + list(kp.values()))
    bake_legs(ft, kp, frames)
    finish("Idle_R15", N + 1, True, "Idle", [arm])
    return N, t_of


# ================================================================================================= WALK
WALK_N = 26
WALK_STANCE = 0.58
WALK_HALF = 1.0          # studs : la cheville va de +1,0 (contact) a -1,0 (decollage) pendant l'appui


def clip_walk():
    """Marche au style de la course (lisible, un peu rebondie) : contact du talon, pied a plat, deroule, genou qui passe,
    bras opposes, bassin et epaules en contre-rotation. Boucle 26 images (0,867 s), Movement, sur place.
    Vitesse au sol : 2 x WALK_HALF / (STANCE x 0,867 s) = 3,98 studs/s."""
    N = WALK_N
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ft, kp = make_leg_ik()

    def foot(p):
        p %= 1.0
        if p < WALK_STANCE:
            y = WALK_HALF - 2 * WALK_HALF * p / WALK_STANCE
            if p < 0.12:
                e, pitch = 0.12 * (1 - smooth(p / 0.12)), 15 * (1 - smooth(p / 0.12))
            elif p < 0.34:
                e, pitch = 0.0, 0.0
            else:
                k = smooth((p - 0.34) / (WALK_STANCE - 0.34))
                e, pitch = 0.22 * k, -35 * k
        else:
            u = (p - WALK_STANCE) / (1 - WALK_STANCE)
            y = -WALK_HALF + 2 * WALK_HALF * (u * u * (3 - 2 * u) * 0.85 + 0.15 * u)
            e = 0.22 * (1 - u) + 0.12 * u + 0.30 * math.sin(math.pi * u)
            pitch = -35 + 50 * smooth(u)
        return y, e, pitch

    for f in frames:
        p = (f - 1) / N
        t = t_of(f)
        c1 = math.cos(TAU * p)
        mid = math.cos(2 * TAU * (p - 0.29))         # haut au milieu de l'appui, bas aux contacts
        A.key_loc(arm, "LowerTorso", t, 0.05 * math.cos(TAU * (p - 0.29)), 0.04, -0.10 + 0.06 * mid)
        A.key_rot(arm, "LowerTorso", t, -3, -2.5 * math.cos(TAU * (p - 0.29)), 7 * c1)
        A.key_rot(arm, "UpperTorso", t, -3 - 1.2 * mid, 2.0 * math.cos(TAU * (p - 0.29)), -11 * math.cos(TAU * (p - 0.04)))
        A.key_rot(arm, "Head", t, 4 + 1.0 * mid, 0.5 * math.cos(TAU * (p - 0.29)), 4 * math.cos(TAU * (p - 0.04)))
        for s, side in SIDES:
            y, e, pitch = foot(p if s > 0 else p + 0.5)
            key_world(ft[s], f, (s * 0.5, y, ANKLE_Z + e), foot_rot(s, pitch, 0, -s * 4))
            swing = -s * math.cos(TAU * (p - 0.07))   # bras droit en arriere quand le pied droit est devant
            A.key_rot(arm, f"{side}UpperArm", t, 24 * swing, -s * 6, 0)
            A.key_rot(arm, f"{side}LowerArm", t, 16 + 14 * max(0.0, swing), 0, 0)
            A.key_rot(arm, f"{side}Hand", t, 6, 0, 0)
    A.make_cyclic([arm] + list(ft.values()) + list(kp.values()))
    bake_legs(ft, kp, frames)
    finish("Walk_R15", N + 1, True, "Movement", [arm])
    return N, t_of


def preview_walk(N, t_of):
    mapping = A.preview_stage(sc, floor_checker=True)
    return mapping, 2 * WALK_HALF / (WALK_STANCE * N / A.FPS), (-10.0, 4.5, 4.2), (0, 0.4, 2.4), (0, 4, 7, 10, 13, 17)


# ================================================================================================= WAVE
def clip_wave():
    """Salut de la main droite : petite anticipation, bras leve sur le cote (coude dehors, avant-bras vertical), trois
    balancements de l'avant-bras, retour au repos. 2 s (60 images), sans boucle, Action ; finit a la pose de repos."""
    N = 60
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ft, kp = make_leg_ik()
    ht, ep = make_arm_targets()
    REST_W = (J["RightHand"].x, J["RightHand"].y, J["RightHand"].z)
    RAISE = [(0.0, 0.0), (0.12, -0.15), (0.42, 1.08), (0.50, 1.0), (1.52, 1.0), (1.86, 0.0), (2.0, 0.0)]
    BODY = [(0.0, 0.0), (0.12, -0.3), (0.45, 1.0), (1.55, 1.0), (1.9, 0.0), (2.0, 0.0)]
    for f in frames:
        t = t_of(f)
        b = hermite(BODY, t)
        A.key_loc(arm, "LowerTorso", t, -0.05 * b, 0, -0.04 * abs(b))
        A.key_rot(arm, "LowerTorso", t, 0, 1.5 * b, 0)
        A.key_rot(arm, "UpperTorso", t, 2 * b, -4 * b, 5 * b)
        A.key_rot(arm, "Head", t, 3 * b, -6 * b, -2 * b)
        for s, side in SIDES:
            key_world(ft[s], f, (s * 0.5, 0.0, ANKLE_Z), foot_rot(s, 0, 0, -s * 5))
        A.key_rot(arm, "LeftUpperArm", t, 3 * b, 4 + 2 * b, 0)
        A.key_rot(arm, "LeftLowerArm", t, 10 + 5 * b, 0, 0)
        A.key_rot(arm, "LeftHand", t, 5, 0, 0)
        A.key_rot(arm, "RightHand", t, 0, 0, 0)

    def hands(s, t):
        r = max(-0.2, hermite(RAISE, t))
        r_up = smooth(r) if r >= 0 else r
        env = smooth((t - 0.42) / 0.12) * (1 - smooth((t - 1.40) / 0.14))
        osc = math.sin(TAU * 2.5 * (t - 0.47)) * env                 # 2,5 aller-retour en ~1 s
        up = (1.72 + 0.36 * osc, 0.38, 4.88 - 0.10 * osc * osc)
        anti = (REST_W[0] + 0.15, REST_W[1] - 0.25, REST_W[2] + 0.05)
        if r < 0:
            k = -r / 0.15
            w = tuple(REST_W[i] + (anti[i] - REST_W[i]) * k for i in range(3))
        else:
            w = tuple(REST_W[i] + (up[i] - REST_W[i]) * r_up for i in range(3))
            w = (w[0] + 0.72 * math.sin(math.pi * min(r_up, 1.0)), w[1], w[2])   # le bras monte et descend par le cote (arc)
        return (w, (3.0 * r_up + 2.0 * (1 - r_up), 0.2 * r_up - 1.0 * (1 - r_up), 3.3))

    key_hand_targets(ht, ep, frames, t_of, hands, sides=(1,))
    bake_legs(ft, kp, frames)
    bake_arms(ht, ep, frames, sides=(1,))
    finish("Wave_R15", N + 1, False, "Action", [arm])
    return N, t_of


# ================================================================================================= SIT
def clip_sit():
    """Assis (banc ou telesiege) : cuisses a l'horizontale, jambes qui pendent et se balancent un peu (decalees), mains
    sur les cuisses, respiration, regard qui se promene. Boucle 4 s (120 images), Idle. Pas de translation du bassin
    (convention de l'assise Roblox) : articulation de la hanche a 2,0 studs au-dessus du sol de reference, dessus du
    siege a environ 1,5 stud."""
    N = 120
    T = N / A.FPS
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ht, ep = make_arm_targets()
    YAW = [(0.0, 0.0), (0.6, 0.0), (1.1, 20.0), (1.9, 20.0), (2.4, 0.0), (3.0, -12.0), (3.5, -12.0), (4.0, 0.0)]
    for f in frames:
        t = t_of(f)
        w = TAU * t / T
        breath = math.sin(2 * w)
        A.key_rot(arm, "LowerTorso", t, 3, 0, 0)
        A.key_rot(arm, "UpperTorso", t, 2 + 1.2 * breath, 0, 0)
        yaw = hermite(YAW, t)
        A.key_rot(arm, "Head", t, 2 - 0.6 * breath + 4 * bump(t, 0.9, 2.2), 0.1 * yaw, yaw)
        for s, side in SIDES:
            ph = 0.0 if s > 0 else 2.2
            A.key_rot(arm, f"{side}UpperLeg", t, 85, -s * 5, 0)
            A.key_rot(arm, f"{side}LowerLeg", t, -82 + 7 * math.sin(2 * w + ph), s * 4, 0)
            A.key_rot(arm, f"{side}Foot", t, 4 - 4 * math.sin(2 * w + ph - 0.6), 0, 0)
            A.key_rot(arm, f"{side}Hand", t, -20, 0, 0)

    def hands(s, t):
        # poignet au-dessus du milieu de la cuisse (point de la cuisse au repos, transporte par l'os de la cuisse)
        return ((s * 0.6, 0.74, 1.42), (s * 2.4, -1.4, 1.6))

    key_hand_targets(ht, ep, frames, t_of, hands, bone=lambda s: ("Left" if s < 0 else "Right") + "UpperLeg")
    A.make_cyclic([arm] + list(ht.values()) + list(ep.values()))
    bake_arms(ht, ep, frames)
    finish("Sit_R15", N + 1, True, "Idle", [arm])
    return N, t_of


def preview_sit(N, t_of):
    props = bpy.data.collections.new("Props")
    sc.collection.children.link(props)
    seat = prop_box("BenchSeat", (3.6, 1.35, 0.3), (0.45, 0.30, 0.18, 1), props)
    seat.location = Vector((0, -0.22, 1.35)) * U
    back = prop_box("BenchBack", (3.6, 0.25, 1.8), (0.45, 0.30, 0.18, 1), props)
    back.location = Vector((0, -1.0, 2.4)) * U
    for x in (-1.6, 1.6):
        leg = prop_box(f"BenchLeg{x}", (0.25, 1.1, 1.2), (0.2, 0.2, 0.22, 1), props)
        leg.location = Vector((x, -0.22, 0.6)) * U
    A.preview_stage(sc, floor_checker=False)
    return None, 0.0, (-9.0, 11.0, 4.2), (0, 0.2, 2.6), (0, 20, 40, 60, 80, 100)


# ================================================================================================= GESTES (point 5)
def stand_feet(ft, f, yaw=5):
    for s, _ in SIDES:
        key_world(ft[s], f, (s * 0.5, 0.0, ANKLE_Z), foot_rot(s, 0, 0, -s * yaw))


def lerp3(a, b, k):
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def clip_marcel_point():
    """Marcel montre une direction du bras droit : anticipation, bras tendu devant lui un peu a droite et vers le haut
    (« la-bas »), buste et tete qui suivent, tenue, retour au repos. 2,4 s (72 images), sans boucle, Action.
    Direction montree (repere du personnage) : ~25 degres a droite de l'avant (-Z) (bras a 14 degres + buste tourne de 11),
    10 degres au-dessus de l'horizontale."""
    N = 72
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ft, kp = make_leg_ik()
    ht, ep = make_arm_targets()
    REST_W = tuple(J["RightHand"])
    RAISE = [(0.0, 0.0), (0.14, -0.12), (0.5, 1.06), (0.62, 1.0), (1.85, 1.0), (2.28, 0.0), (2.4, 0.0)]
    sh = J["RightUpperArm"]
    d = Vector((0.25, 1.0, 0.18)).normalized()
    POINT = tuple(sh + d * 1.46)
    for f in frames:
        t = t_of(f)
        r = hermite(RAISE, t)
        b = max(r, 0.0)
        A.key_loc(arm, "LowerTorso", t, -0.04 * b, 0.06 * b, -0.03 * b)
        A.key_rot(arm, "LowerTorso", t, -1, 0, -4 * b)            # buste qui tourne vers la droite (rz < 0)
        A.key_rot(arm, "UpperTorso", t, -3 * b - 2 * min(r, 0), 0, -7 * b + 4 * min(r, 0))
        A.key_rot(arm, "Head", t, 5 * b, -2 * b, -5 * b)
        stand_feet(ft, f)
        A.key_rot(arm, "LeftUpperArm", t, -4 * b, 5 + 3 * b, 0)
        A.key_rot(arm, "LeftLowerArm", t, 10 + 8 * b, 0, 0)
        A.key_rot(arm, "LeftHand", t, 5, 0, 0)
        A.key_rot(arm, "RightHand", t, -6 * b, 0, 0)

    def hands(s, t):
        r = hermite(RAISE, t)
        if r < 0:
            w = lerp3(REST_W, (REST_W[0] + 0.1, REST_W[1] - 0.25, REST_W[2] + 0.1), -r / 0.12)
        else:
            w = lerp3(REST_W, POINT, smooth(r) if r <= 1 else r)
            w = (w[0] + 0.3 * math.sin(math.pi * min(r, 1.0)), w[1], w[2] - 0.15 * math.sin(math.pi * min(r, 1.0)))
        return (w, (2.2, -0.6, 2.6))

    key_hand_targets(ht, ep, frames, t_of, hands, sides=(1,))
    bake_legs(ft, kp, frames)
    bake_arms(ht, ep, frames, sides=(1,))
    finish("Marcel_Point", N + 1, False, "Action", [arm])
    return N, t_of


OFFER_CHEST = (1.6, 1.1, 1.1)      # studs : coffre de l'apercu (largeur, profondeur, hauteur)


def clip_marcel_offer():
    """Marcel tend un coffre a deux mains : il le prend contre lui (0,5 s), le tend vers l'avant en s'inclinant un peu
    (1,1 s), le tient tendu (1,2 a 2,4 s, a geler ici par le code si besoin : TimePosition 1,8 s), puis ramene les mains
    au repos (le coffre a ete donne). 3 s (90 images), sans boucle, Action. Mains de part et d'autre du coffre."""
    N = 90
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ft, kp = make_leg_ik()
    ht, ep = make_arm_targets()
    hw = OFFER_CHEST[0] / 2 + 0.25
    K = [(0.0, 0.0), (0.5, 1.0), (1.05, 2.05), (1.2, 2.0), (2.4, 2.0), (2.75, 1.0), (3.0, 0.0)]
    for f in frames:
        t = t_of(f)
        k = hermite(K, t)
        e = max(0.0, min(k - 1.0, 1.1))
        A.key_loc(arm, "LowerTorso", t, 0, 0.10 * e, -0.05 * e)
        A.key_rot(arm, "LowerTorso", t, -3 * e, 0, 0)
        A.key_rot(arm, "UpperTorso", t, -7 * e + 1.0 * math.sin(TAU * t / 1.5) * (1 if 1.2 < t < 2.4 else 0), 0, 0)
        A.key_rot(arm, "Head", t, 6 * e - 4 * bump(t, 0.2, 0.8), 0, 0)
        stand_feet(ft, f)
        for s, side in SIDES:
            A.key_rot(arm, f"{side}Hand", t, -10 * min(k, 1.0), 0, 0)

    def hands(s, t):
        k = hermite(K, t)
        rest = tuple(J[("Left" if s < 0 else "Right") + "Hand"])
        a = (s * hw, 0.95, 2.75)
        b = (s * hw, 1.27, 3.05)
        w = lerp3(rest, a, smooth(k)) if k <= 1 else lerp3(a, b, k - 1.0)
        return (w, (s * 2.3, -0.6, 2.0))

    key_hand_targets(ht, ep, frames, t_of, hands)
    bake_legs(ft, kp, frames)
    bake_arms(ht, ep, frames)
    finish("Marcel_OfferChest", N + 1, False, "Action", [arm])
    return N, t_of


def preview_offer(N, t_of):
    """Coffre de l'apercu : entre les deux mains, oriente comme le buste ; visible quand les mains le tiennent."""
    props = bpy.data.collections.new("Props")
    sc.collection.children.link(props)
    chest = prop_box("Chest", OFFER_CHEST, (0.55, 0.33, 0.15, 1), props)
    band = prop_box("ChestBand", (OFFER_CHEST[0] + 0.04, 0.2, OFFER_CHEST[2] + 0.04), (0.85, 0.65, 0.2, 1), props)
    band.parent = chest
    K = [(0.0, 0.0), (0.5, 1.0), (1.05, 2.05), (1.2, 2.0), (2.4, 2.0), (2.75, 1.0), (3.0, 0.0)]
    for f in range(1, N + 2):
        sc.frame_set(f)
        hc = [arm.matrix_world @ arm.pose.bones[f"{side}Hand"].matrix @ Vector((0, 0.15 * U, 0)) for _, side in SIDES]
        mid = (hc[0] + hc[1]) / 2 + Vector((0, 0, 0.2 * U))
        R = deform(arm, "UpperTorso").to_3x3().normalized()
        k = hermite(K, t_of(f))
        held = k >= 0.97 and t_of(f) < 2.6
        chest.location = mid
        chest.rotation_mode = "XYZ"
        chest.rotation_euler = R.to_euler()
        chest.scale = (1, 1, 1) if held else (0.001, 0.001, 0.001)
        for path in ("location", "rotation_euler", "scale"):
            chest.keyframe_insert(path, frame=f)
    for fc in A.fcurves(chest):
        if fc.data_path == "scale":
            for kp_ in fc.keyframe_points:
                kp_.interpolation = "CONSTANT"
    A.preview_stage(sc, floor_checker=False)
    sc.frame_set(1)
    return None, 0.0, (-6.5, 9.5, 4.8), (0, 0.8, 2.8), (0, 15, 32, 54, 80, 88)


def clip_marcel_clap():
    """Marcel applaudit : deux claquements par boucle (3 par seconde), mains a hauteur de poitrine, petit rebond du
    corps et de la tete a chaque claquement. Boucle 0,667 s (20 images), Action."""
    N = 20
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ft, kp = make_leg_ik()
    ht, ep = make_arm_targets()
    for f in frames:
        p = (f - 1) / N
        t = t_of(f)
        d = abs(math.sin(TAU * p))          # 0 au claquement (impact franc), 1 mains ecartees
        A.key_loc(arm, "LowerTorso", t, 0, 0, -0.03 - 0.03 * (1 - d))
        A.key_rot(arm, "LowerTorso", t, -1, 0, 0)
        A.key_rot(arm, "UpperTorso", t, -3 - 2 * (1 - d), 0, 0)
        A.key_rot(arm, "Head", t, 6 - 3 * (1 - d), 0, 0)
        stand_feet(ft, f)
        for s, side in SIDES:
            A.key_rot(arm, f"{side}Hand", t, 0, 0, 0)

    def hands(s, t):
        d = abs(math.sin(TAU * t * A.FPS / N))
        return ((s * (0.61 + 0.57 * d), 1.25 - 0.1 * d, 3.15 + 0.08 * d), (s * 2.4, -0.4, 2.4))

    key_hand_targets(ht, ep, frames, t_of, hands)
    A.make_cyclic([arm] + list(ft.values()) + list(kp.values()) + list(ht.values()) + list(ep.values()))
    bake_legs(ft, kp, frames)
    bake_arms(ht, ep, frames)
    finish("Marcel_Clap", N + 1, True, "Action", [arm])
    return N, t_of


def clip_steve_lean_rise():
    """Steve (cinematique de l'heritage) se penche (mains sur les genoux, il regarde le sol devant lui), tient, puis se
    releve en tournant le buste et la tete vers le haut a droite : il regarde la ligne du teleski. Finit sur ce regard
    (tenu 0,8 s) : pose a garder par le code (TimePosition 4,0 s ou AdjustSpeed(0)). 4 s (120 images), sans boucle,
    Action. Direction du regard final (repere du personnage) : ~35 degres a droite de l'avant, ~20 degres vers le haut."""
    N = 120
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ft, kp = make_leg_ik()
    LEAN = [(0.0, 0.0), (0.25, -0.08), (1.1, 1.0), (1.9, 1.0), (2.75, 0.0), (4.0, 0.0)]
    LOOK = [(0.0, 0.0), (2.2, 0.0), (3.05, 1.06), (3.2, 1.0), (4.0, 1.0)]
    for f in frames:
        t = t_of(f)
        ln, lk = hermite(LEAN, t), hermite(LOOK, t)
        ln_p = max(ln, 0.0)
        A.key_loc(arm, "LowerTorso", t, -0.05 * lk, -0.30 * ln_p, -0.32 * ln_p + 0.04 * min(ln, 0) * -1)
        A.key_rot(arm, "LowerTorso", t, -24 * ln_p + 2 * lk, 0, -5 * lk)
        A.key_rot(arm, "UpperTorso", t, -26 * ln_p + 3 * lk - 10 * min(ln, 0), -2 * lk, -14 * lk)
        A.key_rot(arm, "Head", t, 22 * ln_p - 8 * ln_p * (1 - bump(t, 1.1, 1.9)) + 20 * lk, -3 * lk, -18 * lk)
        stand_feet(ft, f, yaw=7)
        for s, side in SIDES:
            # penche : bras qui pendent vers les genoux ; releve : bras relaches, la main gauche un peu en arriere
            A.key_rot(arm, f"{side}UpperArm", t, 38 * ln_p + (-6 if s < 0 else 4) * lk, -s * (6 + 4 * ln_p), 0)
            A.key_rot(arm, f"{side}LowerArm", t, 14 + 12 * ln_p, 0, 0)
            A.key_rot(arm, f"{side}Hand", t, 8 + 10 * ln_p, 0, 0)
    bake_legs(ft, kp, frames)
    finish("EmileYoung_LeanRiseLookLine", N + 1, False, "Action", [arm])
    return N, t_of


# ================================================================================================= lancement
CLIPS = {
    "Ski": (clip_ski, preview_ski),
    "Queue": (clip_queue, preview_static((-7.5, 8.5, 5.2), (0, 0.4, 2.6), (0, 9, 23, 36, 50, 66))),
    "Idle": (clip_idle, preview_static((-7.5, 8.5, 5.2), (0, 0.2, 2.6), (0, 20, 40, 60, 80, 100))),
    "Walk": (clip_walk, preview_walk),
    "Wave": (clip_wave, preview_static((-5.5, 10.0, 5.0), (0, 0.2, 3.0), (0, 4, 13, 20, 28, 50))),
    "Sit": (clip_sit, preview_sit),
    "MarcelPoint": (lambda: clip_marcel_point(), preview_static((-11.0, 5.5, 4.6), (0.6, 1.3, 3.1), (0, 6, 15, 30, 60, 70))),
    "MarcelOffer": (lambda: clip_marcel_offer(), lambda N, t_of: preview_offer(N, t_of)),
    "MarcelClap": (lambda: clip_marcel_clap(), preview_static((-5.5, 10.0, 4.8), (0, 0.4, 3.0), (0, 3, 5, 8, 10, 13))),
    "SteveLeanRise": (lambda: clip_steve_lean_rise(), preview_static((-8.5, 8.0, 4.6), (0, 0.2, 2.4), (0, 20, 45, 70, 90, 115))),
}
build, prev = CLIPS[CLIP]
N, t_of = build()
loop = bool(arm["met_anim_loop"])
print(f"ANIM {arm['met_anim_name']} images=1..{N + 1} duree={N / A.FPS:.3f}s loop={loop} priority={arm['met_anim_priority']}",
      flush=True)

out = os.path.join(root, "assets", "blender", "characters", f"anim_{CLIP.lower()}_r15.blend")
bpy.ops.wm.save_as_mainfile(filepath=out, compress=True)
print("ANIM_SAVED", os.path.relpath(out, root), flush=True)

if "--preview" in argv:
    mapping, speed, cam, look, sheet = prev(N, t_of)
    sc.render.resolution_x, sc.render.resolution_y = 480, 270
    n = (2 * N + 1) if loop and N <= 60 else N + 1
    if CLIP == "Walk":
        n = 3 * N + 1
    if mapping is not None and speed > 0:
        for f, off in ((1, 0.0), (n, speed * (n - 1) / A.FPS)):
            mapping.inputs["Location"].default_value[1] = off / 2.0
            mapping.inputs["Location"].keyframe_insert("default_value", frame=f)
        for fc in A.fcurves(mapping.id_data):
            for kp_ in fc.keyframe_points:
                kp_.interpolation = "LINEAR"
    A.camera(sc, cam, look, lens=40)
    name = arm["met_anim_name"]
    pdir = os.path.join(root, "assets", "animations", "r15", "preview")
    tmp = os.path.join(os.environ.get("TEMP", root), f"met_r15_{CLIP.lower()}_frames")
    A.render_preview(sc, os.path.join(pdir, f"{name}.mp4"), 1, n, tuple(f / A.FPS for f in sheet),
                     os.path.join(pdir, f"{name}_planche.png"), tmp)
    sc.frame_start, sc.frame_end = 1, N + 1
    print("PREVIEW_DONE", flush=True)
