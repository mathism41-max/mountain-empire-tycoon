# anim_r15_basics.py : animations R15 de base des visiteurs et du joueur (DEC-115, DEC-117), meme chaine que Run_R15 :
# rig R15 de r15_rig.py, outils de r15_anim.py, export par export_r15_animation.py (.model.json puis rojo build .rbxm).
# Proprietaire : art-blender-artist. Rien a la main, rien de copie d'un autre jeu.
#
# Usage : blender --background --factory-startup --python tools/blender/anim_r15_basics.py -- <racine> <Clip> [--preview]
#   <Clip> : Ski | Queue | Idle | Walk | Wave | Sit, et gestes : MarcelPoint | MarcelOffer | MarcelClap | SteveLeanRise
#   lot du 2026-12-10 : FallGetUp | TBarRide | ColdRubHands | DrinkCocoa | TicketHandover (controle du sol `GROUND`,
#   reperes d'objets tenus `ATTACH`, perche `TBAR` ; fiche docs/reports/import-animations-r15-2026-12-10.md, lot 2)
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


# ================================================================================================= lot du 2026-12-10 (5 clips)
# Outils communs : controle du sol, mains orientees (Copy Rotation), reperes d'objets tenus (Attachment Roblox).
BODY = [p for p in RIG.SIZES if p != "HumanoidRootPart"]
HAND_REST = {s: arm.data.bones[f"{side}Hand"].matrix_local.to_3x3() for s, side in SIDES}
C3 = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))          # Blender (x, y, z) -> Roblox (x, z, -y)


def ground_check(frames, contact=0.06):
    """Plus bas coin de toutes les pieces du corps (studs, sol = 0) et planeite des pieds au contact : pour chaque image ou
    un pied touche (coin le plus bas < contact), ecart entre ses 4 coins du dessous (0 = pied a plat)."""
    low, low_at, flat = 1e9, None, {-1: 0.0, 1: 0.0}
    for f in frames:
        sc.frame_set(f)
        for p in BODY:
            ob = parts[p]
            M = ob.matrix_world
            z = min((M @ v.co).z for v in ob.data.vertices) / U
            if z < low:
                low, low_at = z, (p, f)
        for s, side in SIDES:
            ob = parts[f"{side}Foot"]
            zs = [(ob.matrix_world @ v.co).z / U for v in ob.data.vertices if v.co.z < 0]
            if min(zs) < contact:
                flat[s] = max(flat[s], max(zs) - min(zs))
    print(f"GROUND min_z={low:.3f} studs ({low_at[0]} image {low_at[1]}) ; pieds au contact : ecart des coins du dessous "
          f"gauche={flat[-1]:.3f} droit={flat[1]:.3f} studs", flush=True)
    return low


def hand_rot_targets(sides=(-1, 1)):
    hr = {}
    for s, side in SIDES:
        if s in sides:
            hr[s] = A.empty(f"Rot_Hand{side}")
            A.copy_rot(arm, f"{side}Hand", hr[s])
    return hr


def key_hand_pitch(hr, frames, t_of, extra=lambda s, t: 0.0, hold=None):
    """Main dans l'axe de l'avant-bras en tangage seulement (rotation autour de x du personnage : les faces laterales des
    mains restent paralleles, elles peuvent se toucher a plat), plus un tangage du poignet extra(s, t) en degres."""
    prev = {}
    for f in frames:
        sc.frame_set(f)
        t = t_of(f)
        for s, side in SIDES:
            if s not in hr:
                continue
            pb = arm.pose.bones[f"{side}LowerArm"]
            d = (pb.tail - pb.head)
            th = math.degrees(math.atan2(d.y, -d.z))
            if s in prev:                                   # pas de saut de 360 degres
                th += 360 * round((prev[s] - th) / 360)
            prev[s] = th
            a = th + extra(s, t)
            if hold is not None:                            # tangage absolu impose (poids w), ex. mains a plat, verticales
                w, ang = hold(s, t)
                a += (ang + 360 * round((a - ang) / 360) - a) * w
            key_world(hr[s], f, (0, 0, 0), rot_deg(a) @ HAND_REST[s])


def roblox_attachment(part_ob, prop_ob, label):
    """CFrame de l'objet tenu dans le repere de la piece Roblox (Attachment a creer dans la piece) ; image courante."""
    L = part_ob.matrix_world.inverted() @ prop_ob.matrix_world
    p = C3 @ L.translation / U
    R = C3 @ L.to_3x3().normalized() @ C3.transposed()
    v = [p.x, p.y, p.z] + [R[i][j] for i in range(3) for j in range(3)]
    v = [0.0 if abs(x) < 5e-4 else x for x in v]
    txt = "CFrame.new(" + ", ".join(f"{x:.3f}" for x in v) + ")"
    print(f"ATTACH {label} {txt}", flush=True)
    return txt


def add_skis(props):
    sc.frame_set(1)
    for s, side in SIDES:
        ski = prop_box(f"Ski{side}", (0.35, 5.2, 0.12), (0.75, 0.12, 0.1, 1), props)
        fm = arm.matrix_world @ arm.pose.bones[f"{side}Foot"].matrix
        c = fm @ Vector((0, 0, 0))
        attach(ski, f"{side}Foot", Matrix.Translation(Vector((c.x, c.y + 0.6 * U, -0.06 * U))))


def new_props():
    props = bpy.data.collections.new("Props")
    sc.collection.children.link(props)
    return props


def mix3(a, b, k):
    return a + (b - a) * k


def tv(keys, t, s=1):
    """Cles (t, (x, y, z)) avec x a multiplier par le cote s -> Vector."""
    v = hermite([(k, (p[0] * s, p[1], p[2])) for k, p in keys], t)
    return Vector(v)


def tr(keys, t):
    return hermite(keys, t)


# ------------------------------------------------------------------------------------------------- 1. Skier_FallGetUp
def clip_fall_getup():
    """Le skieur perd l'equilibre (skis qui partent devant, bras qui moulinent), tombe sur les fesses dans la neige (impact,
    petit rebond du buste), secoue la tete, puis se penche en avant, mains sur les genoux, se releve en accroupi et
    debout, et s'epoussette les cuisses (deux passages des deux mains). 3,2 s (96 images), sans boucle, Action ; finit a la
    pose de repos. Pieds a plat tout du long (skis du jeu sous les pieds, paralleles) : ils glissent devant puis reviennent."""
    N = 96
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ft, kp = make_leg_ik(pole_y=4.0, pole_z=2.4)
    ht, ep = make_arm_targets()
    # Blocs R15 : un tibia penche de plus de ~23 degres fait passer son arete avant-basse sous la neige (pieds a plat).
    # Chute donc « assise sur les talons » (tibias presque droits), le buste qui part en arriere donne la lecture.
    PEL = [(0.0, (0, 0, 0)), (0.12, (0, -0.06, -0.04)), (0.30, (0, -0.34, -0.80)), (0.47, (0, -0.16, -1.44)),
           (0.55, (0, -0.15, -1.39)), (0.65, (0, -0.16, -1.43)), (1.05, (0, -0.16, -1.43)), (1.25, (0, -0.15, -1.40)),
           (1.50, (0, -0.30, -1.10)), (1.62, (0, -0.34, -1.0)), (1.82, (0, -0.24, -0.52)), (2.00, (0, 0.0, -0.06)), (2.10, (0, 0, 0)),
           (2.27, (0, -0.06, -0.10)), (2.40, (0, -0.08, -0.14)), (2.52, (0, -0.06, -0.10)), (2.66, (0, -0.08, -0.14)),
           (2.88, (0, -0.02, -0.04)), (3.2, (0, 0, 0))]
    LROT = [(0.0, (0, 0, 0)), (0.12, (5, 0, 0)), (0.30, (14, -3, 0)), (0.47, (34, -4, 3)), (0.58, (24, -2, 2)),
            (0.70, (30, -1, 0)), (1.05, (30, 0, 0)), (1.22, (34, 0, 0)), (1.50, (-30, 0, 0)), (1.62, (-34, 0, 0)),
            (2.00, (-6, 0, 0)), (2.10, (0, 0, 0)), (2.27, (-16, 0, 0)), (2.40, (-24, 0, 0)), (2.52, (-15, 0, 0)),
            (2.66, (-24, 0, 0)), (2.88, (-8, 0, 0)), (3.05, (-1, 0, 0)), (3.2, (0, 0, 0))]
    UROT = [(0.0, (0, 0, 0)), (0.12, (6, 0, 0)), (0.47, (8, 0, 0)), (0.58, (-4, 0, 0)), (0.70, (2, 0, 0)),
            (1.05, (2, 0, 0)), (1.50, (-10, 0, 0)), (1.62, (-10, 0, 0)), (2.00, (-2, 0, 0)), (2.10, (0, 0, 0)),
            (2.40, (-10, 0, 0)), (2.52, (-5, 0, 0)), (2.66, (-10, 0, 0)), (2.88, (-3, 0, 0)), (3.2, (0, 0, 0))]
    HROT = [(0.0, (0, 0, 0)), (0.12, (-6, 0, 0)), (0.30, (-16, 0, 0)), (0.47, (-26, 0, 0)), (0.58, (-6, 0, 0)),
            (0.70, (-14, 0, 0)), (0.76, (-14, 0, 14)), (0.86, (-14, 0, -14)), (0.96, (-14, 0, 11)), (1.06, (-14, 0, 0)),
            (1.50, (18, 0, 0)), (1.62, (20, 0, 0)), (2.00, (4, 0, 0)), (2.25, (-18, 0, 0)), (2.85, (-14, 0, 0)),
            (3.2, (0, 0, 0))]
    FEET_Y = [(0.0, 0.0), (0.12, 0.12), (0.30, 0.28), (0.47, 0.30), (1.62, 0.30), (2.00, 0.05), (2.10, 0.0), (3.2, 0.0)]
    REST = tuple(J["RightHand"])
    # bras : points du buste (repere du buste au repos) puis points des cuisses (mains sur les genoux, puis qui
    # epoussettent le devant des cuisses), melange par K
    TORSO = [(0.0, REST), (0.12, (1.9, 0.9, 3.9)), (0.30, (2.4, 0.3, 4.1)), (0.47, (2.3, 0.6, 2.9)),
             (0.62, (1.9, 0.9, 2.4)), (1.62, (1.9, 0.9, 2.4)), (1.90, (1.55, 0.35, 2.4)), (2.10, (1.5, 0.2, 2.3)),
             (2.90, (1.5, 0.2, 2.3)), (3.2, REST)]
    LEG = [(0.0, (0.6, 0.62, 1.35)), (1.90, (0.6, 0.62, 1.35)), (2.15, (0.75, 0.64, 2.0)), (2.33, (0.75, 0.68, 1.42)),
           (2.45, (0.75, 0.64, 1.95)), (2.63, (0.75, 0.68, 1.42)), (2.83, (0.75, 0.62, 1.6)), (3.2, (0.75, 0.62, 1.6))]
    K = [(0.0, 0.0), (1.20, 0.0), (1.40, 1.0), (1.62, 1.0), (1.86, 0.0), (2.06, 0.0), (2.18, 1.0), (2.74, 1.0),
         (2.96, 0.0), (3.2, 0.0)]
    # mains posees dans la neige derriere lui (repere du sol : poignet 0,47 stud au-dessus de la neige), de 0,5 a 1,2 s
    SNOW = [(0.0, (1.55, -1.25, 0.47)), (3.2, (1.55, -1.25, 0.47))]
    KW = [(0.0, 0.0), (0.36, 0.0), (0.50, 1.0), (1.18, 1.0), (1.36, 0.0), (3.2, 0.0)]
    for f in frames:
        t = t_of(f)
        A.key_loc(arm, "LowerTorso", t, *tr(PEL, t))
        A.key_rot(arm, "LowerTorso", t, *tr(LROT, t))
        A.key_rot(arm, "UpperTorso", t, *tr(UROT, t))
        A.key_rot(arm, "Head", t, *tr(HROT, t))
        for s, side in SIDES:
            key_world(ft[s], f, (s * 0.5, tr(FEET_Y, t), ANKLE_Z), foot_rot(s))
            A.key_rot(arm, f"{side}Hand", t, -12 * tr(K, t), 0, 0)
    bake_legs(ft, kp, frames)                 # avant les mains : elles suivent les cuisses cuites
    for f in frames:
        sc.frame_set(f)
        t = t_of(f)
        k, kw = smooth(tr(K, t)), smooth(tr(KW, t))
        for s, side in SIDES:
            a = follow(arm, "UpperTorso", tv(TORSO, t, s))
            b = follow(arm, f"{side}UpperLeg", tv(LEG, t, s))
            key_world(ht[s], f, mix3(mix3(a, b, k), tv(SNOW, t, s), kw))
            key_world(ep[s], f, follow(arm, "UpperTorso", (s * 2.6, -1.0, 2.6)))
    bake_arms(ht, ep, frames)
    finish("Skier_FallGetUp", N + 1, False, "Action", [arm])
    ground_check(frames)
    return N, t_of


def preview_fall(N, t_of):
    props = new_props()
    add_skis(props)
    A.preview_stage(sc, floor_checker=False)
    bpy.data.objects["Floor"].location.z = -0.12 * U
    return None, 0.0, (-13.0, 8.0, 5.4), (0, -0.3, 2.0), (0, 9, 16, 44, 70, 79)


# ------------------------------------------------------------------------------------------------- 2. TBar_Ride
TBAR_ALPHA = 36.0        # degres : perche inclinee vers l'avant (le cable tire vers l'amont)
TBAR_ROD = 5.15          # studs : pivot (bas de la barre) -> point du cable (fiche palier 1, repere `Cable`)
TBAR_PELVIS = (0.0, -0.12, -0.14)


def tbar_frame():
    """Barre sous les fesses, derriere le haut des cuisses ; la perche monte entre les jambes vers l'avant. Renvoie
    (centre de la barre, pivot = bas de la barre, direction de la perche, point du cable), studs, repere du personnage."""
    H = Vector((0, TBAR_PELVIS[1], 2.0 + TBAR_PELVIS[2]))
    r = Vector((0, math.sin(math.radians(TBAR_ALPHA)), math.cos(math.radians(TBAR_ALPHA))))
    bar = H + Vector((0, -0.44, -0.60))
    pivot = bar - r * 0.125
    return bar, pivot, r, pivot + r * TBAR_ROD


def clip_tbar_ride():
    """Montee au teleski, perche entre les jambes : debout, a peine assis sur la barre (genoux un peu flechis, bassin
    recule), buste un peu en arriere contre la traction, skis paralleles et fixes, les deux mains sur la perche devant
    la poitrine. Petites bosses absorbees par les genoux, balancement lateral, regard qui se promene (gauche, amont,
    droite). Boucle 4 s (120 images), Movement."""
    N = 120
    T = N / A.FPS
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ft, kp = make_leg_ik(pole_y=4.0, pole_z=1.8)
    ht, ep = make_arm_targets()
    hr = hand_rot_targets()
    bar, pivot, r, top = tbar_frame()
    YAW = [(0.0, 0.0), (0.7, 0.0), (1.2, 24.0), (1.9, 24.0), (2.4, 0.0), (2.9, -16.0), (3.4, -16.0), (4.0, 0.0)]
    for f in frames:
        t = t_of(f)
        w = TAU * t / T
        sway = math.sin(w)
        bumpz = 0.025 * math.sin(2 * w + 0.4) - 0.05 * bump(t, 2.45, 2.85)
        A.key_loc(arm, "LowerTorso", t, TBAR_PELVIS[0] + 0.04 * sway, TBAR_PELVIS[1], TBAR_PELVIS[2] + bumpz)
        A.key_rot(arm, "LowerTorso", t, 8 + 1.5 * bump(t, 2.45, 2.85), 1.5 * sway, 0)
        A.key_rot(arm, "UpperTorso", t, 9 - 2.5 * bump(t, 2.5, 2.95), -2.0 * sway, 0)
        yaw = hermite(YAW, t)
        A.key_rot(arm, "Head", t, -4 + 2 * bump(t, 2.5, 2.95), 0.1 * yaw, yaw)
        for s, side in SIDES:
            key_world(ft[s], f, (s * 0.55, 0.12, ANKLE_Z), foot_rot(s))
    # mains sur la perche (fixe dans le repere du personnage) : gauche plus bas, droite plus haut, de part et d'autre
    grip = {-1: 2.95, 1: 3.30}
    for f in frames:
        sc.frame_set(f)
        t = t_of(f)
        for s in (-1, 1):
            g = grip[s] + 0.02 * math.sin(TAU * t / T * 2 + s)
            u = (g - bar.z) / r.z
            p = bar + r * u
            key_world(ht[s], f, (s * 0.62, p.y - 0.10, g - 0.10))
            key_world(ep[s], f, follow(arm, "UpperTorso", (s * 2.4, -0.6, 2.4)))
    A.make_cyclic([arm] + list(ft.values()) + list(kp.values()) + list(ht.values()) + list(ep.values()))
    bake_legs(ft, kp, frames)
    bake_arms(ht, ep, frames)
    key_hand_pitch(hr, frames, t_of, extra=lambda s, t: -20)
    A.make_cyclic(list(hr.values()))
    finish("TBar_Ride", N + 1, True, "Movement", [arm])
    ground_check(frames)
    # controle : la perche ne traverse le corps qu'entre les jambes (bassin et cuisses), jamais le buste ni la tete
    sc.frame_set(1)
    inside = {}
    steps = 200
    for i in range(steps + 1):
        q = bar + r * (TBAR_ROD * i / steps)
        for p in BODY:
            ob = parts[p]
            lq = ob.matrix_world.inverted() @ (q * U)
            hs = Vector(RIG.SIZES[p]) * (U / 2)
            if abs(lq.x) < hs[0] and abs(lq.y) < hs[2] and abs(lq.z) < hs[1]:
                inside[p] = inside.get(p, 0) + TBAR_ROD / steps
    print("TBAR rod_inside " + ", ".join(f"{k}={v:.2f}" for k, v in sorted(inside.items())) + " studs", flush=True)
    off = pivot - Vector((0, 0, RIG.HRP_CENTER[1]))
    print(f"TBAR alpha={TBAR_ALPHA:.0f} deg ; barre centre=({bar.x:.2f}, {bar.y:.2f}, {bar.z:.2f}) ; pivot (bas de la barre) "
          f"au-dessus du sol={pivot.z:.3f} ; point du cable : {top.z:.3f} studs au-dessus de la neige, {top.y:.3f} devant ; "
          f"Roblox pivot/HRP = ({off.x:.3f}, {off.z:.3f}, {-off.y:.3f}) puis rotation X {-TBAR_ALPHA:.0f} deg", flush=True)
    return N, t_of


def preview_tbar(N, t_of):
    props = new_props()
    add_skis(props)
    bar, pivot, r, top = tbar_frame()
    R = r.to_track_quat("Z", "Y").to_matrix().to_4x4()
    rod = prop_box("TBarRod", (0.2, 0.2, TBAR_ROD - 0.25), (0.16, 0.17, 0.2, 1), props)
    rod.matrix_world = Matrix.Translation((bar + r * (0.125 + (TBAR_ROD - 0.25) / 2)) * U) @ R
    b = prop_box("TBarBar", (1.8, 0.25, 0.25), (0.42, 0.27, 0.16, 1), props)
    b.matrix_world = Matrix.Translation(bar * U) @ R
    cable = prop_box("Cable", (0.12, 40.0, 0.12), (0.1, 0.1, 0.1, 1), props)
    cable.location = top * U
    mapping = A.preview_stage(sc, floor_checker=True)
    bpy.data.objects["Floor"].location.z = -0.12 * U
    return mapping, 4.0, (-13.0, 3.0, 4.4), (0, 0.4, 2.6), (0, 20, 40, 60, 80, 100)


# ------------------------------------------------------------------------------------------------- 3. Cold_RubHands
def clip_cold_rub_hands():
    """Il a froid : epaules qui remontent, il se frotte les mains devant la poitrine (paumes l'une contre l'autre, quatre
    allers-retours), puis les porte en coupe devant la bouche et souffle dedans (inspire, souffle, petit frisson), et
    revient au repos. 3 s (90 images), sans boucle, Action ; finit a la pose de repos. Pieds fixes."""
    N = 90
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ft, kp = make_leg_ik()
    ht, ep = make_arm_targets()
    hr = hand_rot_targets()
    REST = tuple(J["RightHand"])
    HANDS = [(0.0, REST), (0.08, (1.55, -0.12, 2.3)), (0.36, (0.5, 0.95, 2.9)), (1.42, (0.5, 0.95, 2.9)),
             (1.72, (0.5, 0.85, 3.92)), (2.36, (0.5, 0.85, 3.92)), (2.62, (0.5, 0.9, 3.75)), (3.0, REST)]
    # mains a plat et verticales (doigts vers l'avant) pendant le geste : paumes l'une contre l'autre, puis en coupe
    FLAT = [(0.0, 0.0), (0.2, 0.0), (0.36, 1.0), (2.4, 1.0), (2.75, 0.0), (3.0, 0.0)]
    FLAT_ANG = [(0.0, 95.0), (1.45, 95.0), (1.72, 100.0), (3.0, 100.0)]
    HUNCH = [(0.0, 0.0), (0.3, 1.0), (1.45, 1.0), (1.72, 0.6), (2.6, 0.6), (3.0, 0.0)]
    BREATH = [(0.0, 0.0), (1.6, 0.0), (1.82, 1.0), (1.95, 1.0), (2.3, -1.0), (2.5, 0.0), (3.0, 0.0)]
    for f in frames:
        t = t_of(f)
        h, br = hermite(HUNCH, t), hermite(BREATH, t)
        shiver = math.sin(TAU * 9 * t) * bump(t, 2.3, 2.75)
        A.key_loc(arm, "LowerTorso", t, 0.02 * shiver, 0, -0.04 * h)
        A.key_rot(arm, "LowerTorso", t, -2 * h, 0, 0)
        A.key_rot(arm, "UpperTorso", t, -6 * h + 3 * br, 2.5 * shiver, 0)
        A.key_rot(arm, "Head", t, -6 * h - 6 * max(-br, 0) + 2 * max(br, 0), -1.5 * shiver, 0)
        stand_feet(ft, f, yaw=6)

    def hands(s, t):
        w = list(hermite([(k, (p[0] * s, p[1], p[2])) for k, p in HANDS], t))
        env = smooth((t - 0.36) / 0.12) * (1 - smooth((t - 1.30) / 0.12))
        osc = math.sin(TAU * 3.4 * (t - 0.36)) * env
        w[1] += s * 0.17 * osc                        # les paumes glissent l'une contre l'autre
        w[2] += 0.05 * math.sin(TAU * 6.8 * (t - 0.36)) * env
        return (tuple(w), (s * 2.0, 0.2, 2.2))

    key_hand_targets(ht, ep, frames, t_of, hands)
    bake_legs(ft, kp, frames)
    bake_arms(ht, ep, frames)
    key_hand_pitch(hr, frames, t_of, hold=lambda s, t: (smooth(hermite(FLAT, t)), hermite(FLAT_ANG, t)))
    finish("Cold_RubHands", N + 1, False, "Action", [arm])
    ground_check(frames)
    return N, t_of


# ------------------------------------------------------------------------------------------------- 4. Drink_Cocoa
COCOA_CUP = (0.55, 0.65)                      # studs : diametre, hauteur du gobelet de l'apercu
COCOA_OFF = Vector((-0.72, 0.0, 0.05))        # centre du gobelet par rapport au centre de la main droite, pose « tenir »
R_HOLD = rot_deg(90)                          # main droite : doigts vers l'avant, pouce en haut
COCOA_MOUTH = (0.0, 1.0, 4.14)                # centre du gobelet a la gorgee, repere de la tete au repos (levres : y 0,6)
COCOA_P = {}                                  # image -> centre du gobelet (controle de l'apercu)


def cocoa_path(t):
    """Centre du gobelet (studs, repere du personnage) et inclinaison vers la bouche (degres)."""
    P = [(0.0, (0.38, 1.05, 3.0)), (0.95, (0.38, 1.07, 3.02)), (1.38, (0.06, 1.0, 4.2)), (2.35, (0.06, 0.98, 4.24)),
         (2.8, (0.38, 1.05, 3.0)), (4.0, (0.38, 1.05, 3.0))]
    PHI = [(0.0, 0.0), (0.95, 0.0), (1.38, 22.0), (1.6, 40.0), (2.15, 52.0), (2.35, 30.0), (2.8, 0.0), (4.0, 0.0)]
    return Vector(hermite(P, t, period=4.0)), hermite(PHI, t, period=4.0)


def clip_drink_cocoa():
    """A la buvette : gobelet de chocolat chaud dans la main droite, devant la poitrine ; il le porte a la bouche, boit
    (gobelet qui s'incline, tete un peu en arriere), le redescend, souffle d'aise (epaules qui tombent, petit hochement),
    regarde autour de lui. Boucle 4 s (120 images), Idle. Main gauche relachee, pieds fixes, poids qui passe d'une jambe
    a l'autre. Repere du gobelet : Attachment « CupGrip » de la main droite (voir la fiche)."""
    N = 120
    T = N / A.FPS
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ft, kp = make_leg_ik()
    ht, ep = make_arm_targets()
    hr = hand_rot_targets(sides=(1,))
    SIP = [(0.0, 0.0), (1.2, 0.0), (1.5, 1.0), (2.2, 1.0), (2.5, 0.0), (4.0, 0.0)]
    SIGH = [(0.0, 0.0), (2.8, 0.0), (3.05, 1.0), (3.45, 0.0), (4.0, 0.0)]
    YAW = [(0.0, 0.0), (0.3, -14.0), (0.8, -14.0), (1.15, 0.0), (3.4, 0.0), (3.7, 10.0), (4.0, 0.0)]
    for f in frames:
        t = t_of(f)
        w = TAU * t / T
        sway, breath = math.sin(w), math.sin(2 * w)
        sip, sigh = hermite(SIP, t, period=T), hermite(SIGH, t, period=T)
        A.key_loc(arm, "LowerTorso", t, 0.05 * sway, 0, -0.05 + 0.01 * breath - 0.02 * sigh)
        A.key_rot(arm, "LowerTorso", t, -1 + 2 * sip, 2.0 * sway, 1.5 * math.sin(w + 0.6))
        A.key_rot(arm, "UpperTorso", t, -1 + 1.0 * breath + 4 * sip - 3 * sigh, -2.0 * sway, -2 * sip)
        A.key_rot(arm, "Head", t, -6 * (1 - sip) * bump(t, 0.0, 1.2) + 10 * sip - 6 * sigh, 0, hermite(YAW, t, period=T))
        for s, side in SIDES:
            key_world(ft[s], f, (s * 0.5, 0.0, ANKLE_Z), foot_rot(s, 0, 0, -s * 6))
        A.key_rot(arm, "LeftUpperArm", t, 3 + 1.5 * math.sin(w + 0.9), 4 + 1.0 * breath, 0)
        A.key_rot(arm, "LeftLowerArm", t, 12 + 1.5 * math.sin(w + 1.4), 0, 0)
        A.key_rot(arm, "LeftHand", t, 6, 0, 0)
    # pendant la gorgee, le gobelet suit la tete : bord proche du gobelet sur les levres (point de la tete au repos)
    MOUTH_K = [(0.0, 0.0), (1.0, 0.0), (1.38, 1.0), (2.35, 1.0), (2.72, 0.0), (4.0, 0.0)]
    for f in frames:
        sc.frame_set(f)
        t = t_of(f)
        P, phi = cocoa_path(t)
        P = mix3(P, follow(arm, "Head", COCOA_MOUTH), smooth(hermite(MOUTH_K, t, period=T)))
        COCOA_P[f] = P.copy()
        H = rot_deg(phi) @ R_HOLD
        c = P - rot_deg(phi) @ COCOA_OFF                       # centre de la main
        wrist = c + H @ Vector((0, 0, 0.125))                  # poignet : 0,125 stud au-dessus du centre au repos
        key_world(ht[1], f, wrist)
        key_world(ep[1], f, follow(arm, "UpperTorso", (2.3, 0.2, 2.0)))
        key_world(hr[1], f, (0, 0, 0), H @ HAND_REST[1])
    A.make_cyclic([arm] + list(ft.values()) + list(kp.values()) + list(ht.values()) + list(ep.values()) + list(hr.values()))
    bake_legs(ft, kp, frames)
    bake_arms(ht, ep, frames, sides=(1,))
    finish("Drink_Cocoa", N + 1, True, "Idle", [arm])
    ground_check(frames)
    return N, t_of


def preview_cocoa(N, t_of):
    props = new_props()
    sc.frame_set(1)
    cup = prop_box("Cup", (COCOA_CUP[0], COCOA_CUP[0], COCOA_CUP[1]), (0.85, 0.82, 0.76, 1), props)
    top = prop_box("Cocoa", (COCOA_CUP[0] - 0.08, COCOA_CUP[0] - 0.08, 0.04), (0.36, 0.2, 0.12, 1), props)
    top.parent = cup
    top.location = (0, 0, (COCOA_CUP[1] / 2 - 0.04) * U)
    P0, _ = cocoa_path(0.0)
    attach(cup, "RightHand", Matrix.Translation(P0 * U))
    roblox_attachment(parts["RightHand"], cup, "CupGrip (RightHand, centre du gobelet, Y = haut du gobelet)")
    err, rim, into = 0.0, None, 0.0
    near = Vector((0, -COCOA_CUP[0] / 2, COCOA_CUP[1] / 2)) * U        # bord du gobelet cote visage
    hs = Vector(RIG.SIZES["Head"]) / 2
    for f in range(1, N + 2):
        sc.frame_set(f)
        err = max(err, (cup.matrix_world.translation / U - COCOA_P[f]).length)
        Hi = parts["Head"].matrix_world.inverted()
        if abs(t_of(f) - 2.0) < 1e-6:
            rim = Hi @ (cup.matrix_world @ near) / U
        for v in cup.data.vertices:                                       # gobelet qui entre dans la tete
            q = Hi @ (cup.matrix_world @ v.co) / U
            if abs(q.x) < hs[0] and abs(q.z) < hs[1]:
                into = max(into, hs[2] - q.y if q.y > 0 else 0.0)
    print(f"COCOA ecart_max gobelet/trajet={err:.3f} studs ; bord cote visage a 2,0 s, repere de la tete (x, avant, haut) "
          f"= ({rim.x:.2f}, {rim.y:.2f}, {rim.z:.2f}) studs (face avant a +0,60) ; enfoncement max dans la tete={into:.3f}",
          flush=True)
    A.preview_stage(sc, floor_checker=False)
    return None, 0.0, (-6.0, 9.0, 4.8), (0, 0.4, 3.2), (0, 30, 45, 62, 80, 100)


# ------------------------------------------------------------------------------------------------- 5. Staff_TicketHandover
TICKET = (0.6, 0.03, 0.9)                     # studs (largeur, epaisseur, longueur) : forfait de l'apercu
TICKET_SHOW = (1.0, 1.75)                     # s : pris sur la pile a 1,0 s, pris par le client a 1,75 s


def clip_ticket_handover():
    """Le guichetier encaisse puis tend le forfait : la main gauche prend l'argent du client (en avant, au-dessus du
    comptoir) et le depose dans la caisse a sa gauche ; la main droite prend un forfait sur la pile a sa droite et le tend
    au client, bras presque tendu, buste incline, hochement de tete aimable ; tenue, puis retour au repos. 2,5 s
    (75 images), sans boucle, Action ; finit a la pose de repos. Pieds fixes. Repere : Attachment « TicketGrip »."""
    N = 75
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ft, kp = make_leg_ik()
    ht, ep = make_arm_targets()
    hr = hand_rot_targets()
    RR = tuple(J["RightHand"])
    LR = (-RR[0], RR[1], RR[2])
    # comptoir du guichet (CounterService) : bureau de 2,75 studs de haut ; toutes les prises sont au-dessus
    RIGHT = [(0.0, RR), (0.15, (1.55, -0.1, 2.32)), (0.55, (1.55, 0.3, 2.6)), (0.92, (1.3, 1.0, 3.12)),
             (1.0, (1.3, 0.98, 3.18)), (1.12, (1.2, 1.05, 3.3)), (1.48, (0.62, 1.3, 3.48)), (1.85, (0.62, 1.32, 3.46)),
             (2.15, (1.35, 0.55, 2.7)), (2.5, RR)]
    LEFT = [(0.0, LR), (0.15, (-1.55, -0.1, 2.32)), (0.48, (-0.62, 1.3, 3.32)), (0.6, (-0.66, 1.28, 3.36)),
            (0.88, (-1.45, 0.82, 3.56)), (0.98, (-1.45, 0.82, 3.46)), (1.4, (-1.52, 0.15, 2.4)), (2.5, LR)]
    LROT = [(0.0, (0, 0, 0)), (0.15, (2, 0, 0)), (0.5, (-5, 0, -3)), (0.88, (-3, 0, 9)), (1.02, (-5, 0, -8)),
            (1.48, (-8, 0, 0)), (1.85, (-7, 0, 0)), (2.5, (0, 0, 0))]
    LLOC = [(0.0, (0, 0, 0)), (0.15, (0, -0.04, 0)), (0.5, (0, 0.06, -0.02)), (0.9, (0, 0.02, -0.02)),
            (1.48, (0, 0.1, -0.03)), (1.85, (0, 0.09, -0.03)), (2.5, (0, 0, 0))]
    HEAD = [(0.0, (0, 0, 0)), (0.15, (2, 0, 0)), (0.5, (-4, 0, 0)), (0.85, (-14, 0, 16)), (1.02, (-16, 0, -18)),
            (1.4, (2, 0, 0)), (1.55, (-9, 0, 0)), (1.72, (1, 0, 0)), (1.85, (-2, 0, 0)), (2.5, (0, 0, 0))]
    for f in frames:
        t = t_of(f)
        A.key_loc(arm, "LowerTorso", t, *tr(LLOC, t))
        rx, ry, rz = tr(LROT, t)
        A.key_rot(arm, "LowerTorso", t, rx * 0.4, ry, rz * 0.4)
        A.key_rot(arm, "UpperTorso", t, rx * 0.6, ry, rz * 0.6)
        A.key_rot(arm, "Head", t, *tr(HEAD, t))
        stand_feet(ft, f)

    def hands(s, t):
        keys = RIGHT if s > 0 else LEFT
        return (hermite(keys, t), (s * 2.6, -0.8, 2.4))

    key_hand_targets(ht, ep, frames, t_of, hands)
    bake_legs(ft, kp, frames)
    bake_arms(ht, ep, frames)
    # poignet droit qui releve le forfait vers le client ; main gauche paume vers le haut pour prendre l'argent
    key_hand_pitch(hr, frames, t_of, extra=lambda s, t: (40 * bump(t, 1.0, 2.0) if s > 0 else -20 * bump(t, 0.3, 0.9)))
    finish("Staff_TicketHandover", N + 1, False, "Action", [arm])
    ground_check(frames)
    return N, t_of


def preview_ticket(N, t_of):
    props = new_props()
    desk = prop_box("Counter", (7.5, 2.5, 2.75), (0.5, 0.35, 0.22, 1), props)
    desk.location = Vector((0, 1.95, 1.375)) * U                  # face arriere a 0,7 stud devant le personnage
    till = prop_box("Till", (1.0, 0.9, 0.5), (0.2, 0.2, 0.22, 1), props)
    till.location = Vector((-1.6, 1.25, 2.75 + 0.25)) * U
    stack = prop_box("TicketStack", (0.6, 0.9, 0.2), (0.92, 0.9, 0.85, 1), props)
    stack.location = Vector((1.45, 1.2, 2.75 + 0.1)) * U
    sc.frame_set(int(round(A.fr(TICKET_SHOW[0]))))
    card = prop_box("Ticket", TICKET, (0.95, 0.93, 0.88, 1), props)
    hand = parts["RightHand"]
    attach(card, "RightHand", hand.matrix_world @ Matrix.Translation(Vector((0, 0, -0.5)) * U))
    roblox_attachment(hand, card, "TicketGrip (RightHand, centre du forfait, forfait = Part 0,6 x 0,9 x 0,03)")
    for f in range(1, N + 2):
        t = t_of(f)
        card.scale = (1, 1, 1) if TICKET_SHOW[0] <= t < TICKET_SHOW[1] else (0.001, 0.001, 0.001)
        card.keyframe_insert("scale", frame=f)
    for fc in A.fcurves(card):
        for kp_ in fc.keyframe_points:
            kp_.interpolation = "CONSTANT"
    A.preview_stage(sc, floor_checker=False)
    sc.frame_set(1)
    return None, 0.0, (-9.0, 9.0, 5.0), (0, 0.9, 3.0), (0, 15, 27, 33, 45, 60)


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
    # lot du 2026-12-10 (5 clips valides par le createur)
    "FallGetUp": (lambda: clip_fall_getup(), lambda N, t_of: preview_fall(N, t_of)),
    "TBarRide": (lambda: clip_tbar_ride(), lambda N, t_of: preview_tbar(N, t_of)),
    "ColdRubHands": (lambda: clip_cold_rub_hands(), preview_static((-6.0, 9.5, 4.8), (0, 0.4, 3.2), (0, 10, 25, 45, 60, 75))),
    "DrinkCocoa": (lambda: clip_drink_cocoa(), lambda N, t_of: preview_cocoa(N, t_of)),
    "TicketHandover": (lambda: clip_ticket_handover(), lambda N, t_of: preview_ticket(N, t_of)),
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
