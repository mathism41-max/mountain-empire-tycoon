# anim_r15_serve_gesture.py : 5 animations R15 COURTES du geste « servir un client » (nouvelle boucle du debut, storyboard
# valide par le createur le 2026-12-17). Proprietaire : art-blender-artist. Meme chaine que anim_r15_basics.py : rig R15 de
# r15_rig.py, outils de r15_anim.py, export par export_r15_animation.py (.model.json puis rojo build .rbxm), dans un script
# a part. Rien a la main, rien de copie d'un autre jeu, rien d'envoye sur Roblox.
#
# Usage : blender --background --factory-startup --python tools/blender/anim_r15_serve_gesture.py -- <racine> <Clip> [--preview]
#   <Clip> : StampPass | CarrySkis | GiveSkis | HappyThumb | TapFoot      (un clip par lancement)
#   option de controle : --back <dossier> : planche vue de dos (camera du jeu derriere le joueur), hors depot
# Sorties : assets/blender/characters/anim_serve_<clip>_r15.blend (armature « R15 » avec met_anim_*), et avec --preview :
#   assets/animations/r15/preview/<Nom>.mp4 (640 x 360, 30 images/s) et <Nom>_planche.png (6 poses).
# Export : blender --background --factory-startup <blend> --python tools/blender/export_r15_animation.py -- <racine>
#
#   Clip         Nom exporte           Duree   Boucle  Priorite   Pieces clees (met_anim_parts)
#   StampPass    Player_StampPass      0,9 s   non     Action     buste, tete, 2 bras (jambes et bassin SANS Pose)
#   CarrySkis    Player_CarrySkis      1,0 s   oui     Action     buste + bras droit seulement
#   GiveSkis     Player_GiveSkis       1,0 s   non     Action     buste, tete, 2 bras (jambes et bassin SANS Pose)
#   HappyThumb   Customer_HappyThumb   1,2 s   non     Action     corps entier
#   TapFoot      Customer_TapFoot      1,5 s   oui     Movement   corps entier
#
# Les 3 clips du JOUEUR ne clent ni les jambes ni le bassin : ils se jouent par-dessus l'attente ou la marche du jeu, qui
# continue de piloter le bas du corps (Pose de poids 0 pour LowerTorso, aucune Pose pour les jambes : voir l'exporteur).
# L'ecrasement et le rebond passent donc par le buste, la tete et les mains.
# Accessoires (forfait, tampon, skis, pouce, montre) : dans l'apercu SEULEMENT, jamais exportes. Le R15 n'a pas de doigts :
# le « pouce leve » exporte est un poing leve, pouce cote haut ; le pouce de l'apercu est un bloc de lecture.
# Reperes d'objets tenus (lignes ATTACH de la sortie) : CFrame de l'objet dans la piece Roblox, pour un Attachment / Weld.
#
# Skill motion-design : anticipation avant chaque geste, frappe et tape rapides (2 images) puis ecrasement, leger
# depassement a l'arrivee, retours amortis ; aucune interpolation lineaire (courbes d'Hermite, cle a chaque image).
# Axes (studs) : x = droite du personnage, y = AVANT, z = haut. Rotations (degres) : voir r15_anim.py.
import bpy, sys, os, math
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import r15_rig as RIG
import r15_anim as A

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
_skip = {argv.index("--back") + 1} if "--back" in argv else set()
pos = [a for i, a in enumerate(argv) if not a.startswith("--") and i not in _skip]
root = os.path.abspath(pos[0] if pos else os.getcwd())
CLIP = pos[1] if len(pos) > 1 else "StampPass"
BACK_DIR = argv[argv.index("--back") + 1] if "--back" in argv else None
U = A.U
TAU = 2 * math.pi
SIDES = ((-1, "Left"), (1, "Right"))
UPPER = ["UpperTorso", "Head", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand"]
CUSTOMER = CLIP in ("HappyThumb", "TapFoot")


# ------------------------------------------------------------------------------------------------- petits outils
# (memes fonctions que anim_r15_basics.py, qui s'execute a l'import et ne peut donc pas etre importe)
def smooth(u):
    u = min(max(u, 0.0), 1.0)
    return u * u * (3 - 2 * u)


def hermite(keys, t):
    """Courbe lisse passant par les cles (t, valeur) ; tangentes par differences finies, plates aux extremites et sur une
    tenue (cle egale a sa voisine : pas de depassement). Valeur scalaire ou tuple."""
    ks = sorted(keys, key=lambda k: k[0])
    if t <= ks[0][0]:
        return ks[0][1]
    if t >= ks[-1][0]:
        return ks[-1][1]
    i = min(max(j for j in range(len(ks) - 1) if ks[j][0] <= t), len(ks) - 2)
    (t1, v1), (t2, v2) = ks[i], ks[i + 1]
    scalar = not isinstance(v1, (tuple, list, Vector))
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
        if v0 is not None and abs(v1[c] - v0[c]) < 1e-9:
            m1 = 0.0
        if v3 is not None and abs(v3[c] - v2[c]) < 1e-9:
            m2 = 0.0
        h00, h10, h01, h11 = 2 * u ** 3 - 3 * u ** 2 + 1, u ** 3 - 2 * u ** 2 + u, -2 * u ** 3 + 3 * u ** 2, u ** 3 - u ** 2
        out.append(h00 * v1[c] + h10 * m1 + h01 * v2[c] + h11 * m2)
    return out[0] if scalar else tuple(out)


def K(k):
    """Image (0 = debut) -> secondes : les cles tombent sur des images entieres."""
    return k / A.FPS


def add(p, d):
    return tuple(p[i] + d[i] for i in range(3))


def key_world(ob, f, loc_studs, rot_matrix=None):
    ob.location = Vector(loc_studs) * U
    ob.keyframe_insert("location", frame=f)
    if rot_matrix is not None:
        ob.rotation_mode = "XYZ"
        ob.rotation_euler = rot_matrix.to_euler("XYZ", ob.rotation_euler)
        ob.keyframe_insert("rotation_euler", frame=f)


def deform(bone):
    pb = arm.pose.bones[bone]
    return pb.matrix @ pb.bone.matrix_local.inverted()


def follow(bone, pt):
    """Point defini dans le repere du personnage au repos (studs), transporte par l'os (image courante) -> studs."""
    return (deform(bone) @ (Vector(pt) * U)) / U


def rot_deg(rx=0.0, ry=0.0, rz=0.0):
    return Euler((math.radians(rx), math.radians(ry), math.radians(rz)), "XYZ").to_matrix()


def aim_rot(axis, thumb):
    """Rotation repos -> monde d'une main : son axe (poignet -> bout des doigts, au repos vers le bas) sur `axis`, le cote
    du pouce (au repos vers l'avant) au plus pres de `thumb`. La paume (au repos vers le corps) s'en deduit."""
    a = Vector(axis).normalized()
    y = Vector(thumb)
    y = (y - a * y.dot(a)).normalized()
    z = -a
    x = y.cross(z)
    return Matrix((x, y, z)).transposed()


def blend_rot(Ra, Rb, w):
    return Ra.to_quaternion().slerp(Rb.to_quaternion(), min(max(w, 0.0), 1.0)).to_matrix()


# ------------------------------------------------------------------------------------------------- scene commune
if CUSTOMER:      # le client : autre tenue que le joueur, pour ne pas les confondre sur les planches
    RIG.PALETTE.update({"Jacket": "2F6DB5", "JacketLight": "F4D35E", "Pants": "34363C", "Hair": "2A1E16"})
sc = A.new_scene(root)
arm, parts = RIG.build("R15")
J = {k: Vector((v.x, -v.z, v.y)) for k, v in RIG.joints().items()}      # articulations au repos, (x, avant, haut) studs
ANKLE_Z = J["RightFoot"].z
FOOT_REST = {s: arm.data.bones[f"{side}Foot"].matrix_local.to_3x3() for s, side in SIDES}
HAND_REST = {s: arm.data.bones[f"{side}Hand"].matrix_local.to_3x3() for s, side in SIDES}
BODY = [p for p in RIG.SIZES if p != "HumanoidRootPart"]
C3 = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))          # Blender (x, y, z) -> Roblox (x, z, -y)
RR = tuple(J["RightHand"])                               # poignet droit au repos
LR = (-RR[0], RR[1], RR[2])
POLE_REST = (3.0, 0.0, 2.9)                              # coude vers l'exterieur : redonne exactement la pose de repos


def mx(p):
    return (-p[0], p[1], p[2])


def foot_rot(s, pitch=0.0, roll=0.0, yaw=0.0):
    """Orientation monde de l'os du pied : a plat (repos) puis bascule pitch (>0 pointe en l'air), roulis, lacet."""
    return rot_deg(pitch, roll, yaw) @ FOOT_REST[s]


def foot_pivot(x, y0, pitch, yaw, pivot):
    """Cheville d'un pied qui bascule sans quitter le sol, autour de sa pointe (« toe », pitch < 0 : talon leve) ou de son
    talon (« heel », pitch > 0 : pointe levee). (x, y0) : centre du pied a plat. Studs."""
    sgn = 1 if pivot == "toe" else -1
    local = Vector((0, sgn * 0.5, 0)) + rot_deg(pitch) @ Vector((0, -sgn * 0.5, ANKLE_Z))
    return Vector((x, y0, 0)) + rot_deg(0, 0, yaw) @ local


def make_leg_ik(pole_y=4.0, pole_z=1.6):
    ft, kp = {}, {}
    for s, side in SIDES:
        ft[s] = A.empty(f"IK_Foot{side}", (s * 0.5, 0, ANKLE_Z))
        kp[s] = A.empty(f"Pole_Knee{side}", (s * 0.55, pole_y, pole_z))
        A.ik(arm, f"{side}LowerLeg", ft[s], kp[s])
        A.copy_rot(arm, f"{side}Foot", ft[s])
    return ft, kp


def make_arm_targets(sides=(-1, 1)):
    ht, ep = {}, {}
    for s, side in SIDES:
        if s in sides:
            ht[s] = A.empty(f"IK_Hand{side}", tuple(J[f"{side}Hand"]))
            ep[s] = A.empty(f"Pole_Elbow{side}", (s * POLE_REST[0], POLE_REST[1], POLE_REST[2]))
    return ht, ep


def hand_rot_targets(sides=(-1, 1)):
    hr = {}
    for s, side in SIDES:
        if s in sides:
            hr[s] = A.empty(f"Rot_Hand{side}")
            A.copy_rot(arm, f"{side}Hand", hr[s])
    return hr


def bake_legs(ft, kp, frames):
    for s, side in SIDES:
        miss = A.bake_two_bone(arm, f"{side}UpperLeg", f"{side}LowerLeg", ft[s], kp[s], frames)
        print(f"LEG_IK {side} ecart_max_cheville_cible={miss:.3f} studs", flush=True)


def bake_arms(ht, ep, frames):
    for s, side in SIDES:
        if s in ht:
            miss = A.bake_two_bone(arm, f"{side}UpperArm", f"{side}LowerArm", ht[s], ep[s], frames)
            print(f"ARM_IK {side} ecart_max_poignet_cible={miss:.3f} studs", flush=True)


def key_hand_targets(ht, ep, frames, t_of, hand_fn, bone="UpperTorso"):
    """hand_fn(s, t) -> (poignet, pole du coude), dans le repere de `bone` au repos (studs) : les mains suivent le buste."""
    for f in frames:
        sc.frame_set(f)
        t = t_of(f)
        for s in ht:
            w, e = hand_fn(s, t)
            key_world(ht[s], f, follow(bone, w))
            key_world(ep[s], f, follow(bone, e))


def key_hand_rot(hr, frames, t_of, fn):
    """fn(s, t, F, D) -> rotation repos -> monde de la main ; F = main dans l'axe de l'avant-bras (image courante),
    D = rotation du buste (pour une orientation definie dans le repere du buste)."""
    for f in frames:
        sc.frame_set(f)
        t = t_of(f)
        D = deform("UpperTorso").to_3x3().normalized()
        for s, side in SIDES:
            if s in hr:
                F = deform(f"{side}LowerArm").to_3x3().normalized()
                key_world(hr[s], f, (0, 0, 0), fn(s, t, F, D) @ HAND_REST[s])


def ground_check(frames, contact=0.06):
    """Plus bas coin des pieces du corps (studs, sol = 0) et planeite des pieds au contact."""
    low, low_at = 1e9, None
    for f in frames:
        sc.frame_set(f)
        for p in BODY:
            ob = parts[p]
            z = min((ob.matrix_world @ v.co).z for v in ob.data.vertices) / U
            if z < low:
                low, low_at = z, (p, f)
    print(f"GROUND min_z={low:.3f} studs ({low_at[0]} image {low_at[1]})", flush=True)
    return low


def overlap_check(frames, pairs, label):
    """Enfoncement maximal (studs) des coins de la piece A dans la boite de la piece B, pour chaque paire : controle
    grossier « la main traverse-t-elle le corps ? » (les blocs R15 se touchent toujours un peu aux articulations)."""
    worst = {}
    for f in frames:
        sc.frame_set(f)
        for a, b in pairs:
            ob, tb = parts[a], parts[b]
            hs = Vector((RIG.SIZES[b][0], RIG.SIZES[b][2], RIG.SIZES[b][1])) * (U / 2)
            inv = tb.matrix_world.inverted()
            for v in ob.data.vertices:
                q = inv @ (ob.matrix_world @ v.co)
                d = min(hs[i] - abs(q[i]) for i in range(3))
                if d > worst.get((a, b), (0.0, 0))[0]:
                    worst[(a, b)] = (d, f)
    txt = ", ".join(f"{a}>{b}={d / U:.2f} (image {f})" for (a, b), (d, f) in sorted(worst.items())) or "aucun"
    print(f"OVERLAP {label} : {txt}", flush=True)


def prop_box(name, size, color, coll, rough=0.5):
    me = bpy.data.meshes.new(name)
    sx, sy, sz = (v * U / 2 for v in size)
    me.from_pydata([(x, y, z) for x in (-sx, sx) for y in (-sy, sy) for z in (-sz, sz)], [],
                   [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
    m = bpy.data.materials.new("M_" + name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = color
    b.inputs["Roughness"].default_value = rough
    me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    return ob


def child_box(name, size, color, parent, loc, coll):
    ob = prop_box(name, size, color, coll)
    ob.parent = parent
    ob.location = Vector(loc) * U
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


def show_between(ob, n_end, t_of, visible):
    """Echelle 1 quand visible(t), presque 0 sinon (cles constantes) : objet de l'apercu pris ou donne."""
    for f in range(1, n_end + 1):
        ob.scale = (1, 1, 1) if visible(t_of(f)) else (0.001, 0.001, 0.001)
        ob.keyframe_insert("scale", frame=f)
    for fc in A.fcurves(ob):
        for kp_ in fc.keyframe_points:
            kp_.interpolation = "CONSTANT"


def roblox_attachment(part_ob, prop_ob, label):
    """CFrame de l'objet tenu dans le repere de la piece Roblox (Attachment a creer dans la piece) ; image courante."""
    L = part_ob.matrix_world.inverted() @ prop_ob.matrix_world
    p = C3 @ L.translation / U
    R = C3 @ L.to_3x3().normalized() @ C3.transposed()
    v = [p.x, p.y, p.z] + [R[i][j] for i in range(3) for j in range(3)]
    v = [0.0 if abs(x) < 5e-4 else x for x in v]
    print(f"ATTACH {label} CFrame.new(" + ", ".join(f"{x:.3f}" for x in v) + ")", flush=True)


def new_props():
    props = bpy.data.collections.new("Props")
    sc.collection.children.link(props)
    return props


def finish(name, n_end, loop, priority, keyed=None, cyclic=()):
    if loop:
        A.make_cyclic([arm] + list(cyclic))
    arm["met_anim_name"] = name
    arm["met_anim_start"], arm["met_anim_end"] = 1, n_end
    arm["met_anim_loop"] = loop
    arm["met_anim_priority"] = priority
    if keyed:
        arm["met_anim_parts"] = ",".join(keyed)
    sc.frame_start, sc.frame_end = 1, n_end


def stand_feet(ft, f, yaw=5):
    for s, _ in SIDES:
        key_world(ft[s], f, (s * 0.5, 0.0, ANKLE_Z), foot_rot(s, 0, 0, -s * yaw))


# ================================================================================================= 1. Player_StampPass
# Le forfait depasse du bout de la main gauche (paume vers le haut, devant la poitrine), a plat, vers le milieu du corps :
# la main droite l'atteint sans monter devant le visage (bras R15 courts : 1,64 stud). Le tampon depasse du poing droit.
PASS_SIZE = (0.95, 0.62, 0.04)                       # studs : forfait de l'apercu (grand cote dans l'axe de la main)
STAMP_LEN = 0.52                                     # manche 0,36 + semelle 0,16, au bout de la main
HOLD_L = (-0.62, 0.95, 2.9)                          # poignet gauche pendant le geste
AXIS_L = Vector((0.8, 0.6, 0.0)).normalized()        # main gauche : doigts vers l'interieur et l'avant, a plat
AXIS_R = Vector((-0.3, 0.2, -0.93)).normalized()     # main droite a la frappe : vers le bas, un peu vers l'interieur
PASS_C = Vector(HOLD_L) + AXIS_L * 0.62 + Vector((0, 0, 0.2))             # centre du forfait
STAMP_TIP = PASS_C + AXIS_L * 0.08 + Vector((0, 0, PASS_SIZE[2] / 2 + 0.01))
STRIKE_R = tuple(STAMP_TIP - AXIS_R * (0.275 + STAMP_LEN))                 # poignet droit au contact
TOP_R = (1.35, 0.9, 4.45)                            # anticipation : tampon leve, coude sorti (lisible de dos)
T_HIT = K(13)


def clip_stamp_pass():
    """Le joueur tamponne un forfait : les deux mains montent (forfait a plat sur la main gauche, tampon dans la droite),
    la droite se leve haut, coude sorti, le buste se redresse (anticipation, 0,30 a 0,37 s), frappe en 2 images (contact a
    0,43 s), ecrasement (les deux mains s'enfoncent, buste et tete qui plongent, 0,47 s), rebond de la main droite
    (0,57 s), puis retour a la pose de repos. 0,9 s (27 images), sans boucle, Action. Haut du corps seulement."""
    N = 27
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ht, ep = make_arm_targets()
    hr = hand_rot_targets()
    LEFT = [(0, LR), (K(3), (-1.45, 0.5, 2.42)), (K(7), add(HOLD_L, (0, 0, 0.05))), (K(9), HOLD_L), (K(13), HOLD_L),
            (K(14), add(HOLD_L, (0, 0, -0.13))), (K(17), add(HOLD_L, (0, 0, 0.03))), (K(19), HOLD_L),
            (K(23), (-1.4, 0.5, 2.45)), (K(27), LR)]
    RIGHT = [(0, RR), (K(4), (1.6, 0.55, 3.0)), (K(9), TOP_R), (K(11), add(TOP_R, (0.04, -0.04, 0.07))), (K(13), STRIKE_R),
             (K(14), add(STRIKE_R, (0, 0, -0.11))), (K(17), add(STRIKE_R, (0.1, -0.04, 0.36))),
             (K(19), add(STRIKE_R, (0.1, -0.03, 0.3))), (K(23), (1.6, 0.5, 2.75)), (K(27), RR)]
    POLE_L = [(0, mx(POLE_REST)), (K(7), (-3.0, -0.4, 2.2)), (K(19), (-3.0, -0.4, 2.2)), (K(27), mx(POLE_REST))]
    POLE_R = [(0, POLE_REST), (K(9), (3.4, -0.4, 3.9)), (K(13), (3.4, 0.0, 3.9)), (K(19), (3.4, 0.0, 3.8)), (K(27), POLE_REST)]
    TORSO = [(0, (0, 0, 0)), (K(4), (-1, 0, -2)), (K(9), (3, 0, -6)), (K(11), (4, 0, -7)), (K(13), (-3, 0, 2)),
             (K(14), (-7, 0, 4)), (K(17), (-2, 0, 2)), (K(19), (-3, 0, 1)), (K(27), (0, 0, 0))]
    HEAD = [(0, (0, 0, 0)), (K(6), (-8, 0, 0)), (K(10), (-3, 0, -4)), (K(13), (-10, 0, 0)), (K(14), (-14, 0, 0)),
            (K(17), (-7, 0, 0)), (K(20), (-6, 0, 0)), (K(27), (0, 0, 0))]
    for f in frames:
        t = t_of(f)
        A.key_rot(arm, "UpperTorso", t, *hermite(TORSO, t))
        A.key_rot(arm, "Head", t, *hermite(HEAD, t))

    def hands(s, t):
        return (hermite(RIGHT, t), hermite(POLE_R, t)) if s > 0 else (hermite(LEFT, t), hermite(POLE_L, t))

    key_hand_targets(ht, ep, frames, t_of, hands)
    bake_arms(ht, ep, frames)
    W_L = [(0, 0.0), (K(2), 0.0), (K(7), 1.0), (K(19), 1.0), (K(25), 0.0), (K(27), 0.0)]
    W_R = [(0, 0.0), (K(4), 0.0), (K(9), 0.3), (K(11), 0.3), (K(13), 1.0), (K(19), 1.0), (K(25), 0.0), (K(27), 0.0)]
    R_L = aim_rot(AXIS_L, (-0.6, 0.8, 0))           # paume gauche vers le haut : pouce vers l'avant et l'exterieur
    R_R = aim_rot(AXIS_R, (0.3, -1, 0.2))           # poing droit qui frappe vers le bas

    def rot(s, t, F, D):
        return blend_rot(F, D @ (R_R if s > 0 else R_L), smooth(hermite(W_R if s > 0 else W_L, t)))

    key_hand_rot(hr, frames, t_of, rot)
    finish("Player_StampPass", N + 1, False, "Action", keyed=UPPER)
    overlap_check(frames, [("RightHand", "Head"), ("RightLowerArm", "Head"), ("LeftHand", "UpperTorso"),
                           ("RightHand", "UpperTorso"), ("LeftLowerArm", "UpperTorso"), ("RightLowerArm", "UpperTorso"),
                           ("RightHand", "LeftHand")], "tampon")
    return N, t_of


def preview_stamp(N, t_of):
    props = new_props()
    sc.frame_set(int(round(A.fr(T_HIT))))
    D = deform("UpperTorso").to_3x3().normalized()
    card = prop_box("Pass", PASS_SIZE, (0.93, 0.90, 0.80, 1), props)
    band = child_box("PassBand", (PASS_SIZE[0] + 0.01, 0.16, PASS_SIZE[2] + 0.01), (0.14, 0.42, 0.24, 1), card, (0, 0.2, 0), props)
    mark = child_box("PassMark", (0.3, 0.3, 0.012), (0.78, 0.08, 0.08, 1), card, (0.08, -0.06, PASS_SIZE[2] / 2 + 0.004), props)
    yaw = math.degrees(math.atan2(AXIS_L.y, AXIS_L.x))
    attach(card, "LeftHand", Matrix.Translation(follow("UpperTorso", PASS_C) * U) @ (D @ rot_deg(0, 0, yaw)).to_4x4())
    roblox_attachment(parts["LeftHand"], card, "PassGrip (LeftHand, centre du forfait 0,95 x 0,62 x 0,04, a plat)")
    stamp = prop_box("Stamp", (0.3, 0.3, 0.36), (0.42, 0.26, 0.14, 1), props)
    child_box("StampSole", (0.56, 0.56, 0.16), (0.12, 0.12, 0.13, 1), stamp, (0, 0, -0.26), props)
    R = D @ aim_rot(AXIS_R, (0.3, -1, 0.2))
    c = Vector(STRIKE_R) + AXIS_R * (0.275 + 0.18)
    attach(stamp, "RightHand", Matrix.Translation(follow("UpperTorso", c) * U) @ R.to_4x4())
    roblox_attachment(parts["RightHand"], stamp, "StampGrip (RightHand, centre du manche du tampon, semelle cote -Z de l'objet)")
    tip = stamp.matrix_world @ Vector((0, 0, -0.34 * U))
    top = card.matrix_world @ Vector((0.08 * U, 0, PASS_SIZE[2] / 2 * U))
    print(f"STAMP contact (image {int(round(A.fr(T_HIT)))}) : ecart semelle / dessus du forfait = {(tip - top).length / U:.3f} studs", flush=True)
    show_between(card, N + 1, t_of, lambda t: K(3) <= t <= K(23))
    show_between(stamp, N + 1, t_of, lambda t: K(3) <= t <= K(23))
    show_between(mark, N + 1, t_of, lambda t: t >= K(15))
    A.preview_stage(sc)
    sc.frame_set(1)
    return (-4.8, 10.4, 5.6), (0.0, 0.6, 2.95), (0, 5, 10, 13, 14, 18), 44


# ================================================================================================= 2. Player_CarrySkis
# Poing droit devant l'epaule, phalanges vers l'avant, pouce en haut ; la paire de skis passe debout dans le poing et penche
# vers l'arriere. La main reste rigide avec le buste (les skis ne tournent pas quand l'avant-bras bouge).
CARRY_W = (1.45, 0.82, 3.6)                          # poignet droit, repere du buste
CARRY_POLE = (2.3, -0.9, 1.0)
H_SKI = aim_rot((-0.1, 1.0, 0.04), (0, 0, 1))
SKI_SIZE = (0.42, 0.2, 5.6)                          # studs : paire de skis de l'apercu (largeur, epaisseur, longueur)
SKI_OFF = Vector((-0.22, 0.02, 0.15))                # centre des skis par rapport au centre de la main (repere du buste)
SKI_LEAN = 11.0                                      # degres : haut des skis vers l'arriere, contre l'epaule


def carry_pose(t, T=1.0):
    """Pose de port : (rotation du buste, poignet, inclinaison ajoutee de la main), periodique de periode T."""
    w = TAU * t / T
    torso = (0.7 * math.sin(2 * w + 0.4), 1.0 * math.sin(w), 2.2 * math.sin(w + 0.5))
    wrist = add(CARRY_W, (0.0, 0.02 * math.sin(w + 0.8), 0.04 * math.sin(2 * w + 1.0)))
    wobble = (1.3 * math.sin(2 * w + 2.0), 0.8 * math.sin(w + 1.2), 0.0)
    return torso, wrist, wobble


def carry_torso_offset():
    """Le buste oscille autour de zero : a t = 0 il n'est pas exactement neutre (phase). Valeur a t = 0, reprise par
    Player_GiveSkis pour partir de la meme pose."""
    return carry_pose(0.0)


def clip_carry_skis():
    """Le joueur porte une paire de skis debout contre l'epaule droite : bras droit plie, poing a hauteur d'epaule. Tres
    leger balancement du buste (une oscillation par boucle) et petit rebond du bras (deux par boucle). Boucle 1 s
    (30 images), Action. Ne cle QUE le buste et le bras droit : la marche du jeu continue en dessous."""
    N = 30
    T = N / A.FPS
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ht, ep = make_arm_targets(sides=(1,))
    hr = hand_rot_targets(sides=(1,))
    for f in frames:
        A.key_rot(arm, "UpperTorso", t_of(f), *carry_pose(t_of(f), T)[0])
    key_hand_targets(ht, ep, frames, t_of, lambda s, t: (carry_pose(t, T)[1], CARRY_POLE))
    bake_arms(ht, ep, frames)
    key_hand_rot(hr, frames, t_of, lambda s, t, F, D: D @ rot_deg(*carry_pose(t, T)[2]) @ H_SKI)
    finish("Player_CarrySkis", N + 1, True, "Action", keyed=["UpperTorso", "RightUpperArm", "RightLowerArm", "RightHand"],
           cyclic=list(ht.values()) + list(ep.values()) + list(hr.values()))
    overlap_check(frames, [("RightHand", "Head"), ("RightHand", "UpperTorso"), ("RightLowerArm", "UpperTorso")], "port")
    return N, t_of


def add_skis(props, visible=None, n_end=None, t_of=None):
    """Paire de skis de l'apercu, soudee a la main droite a l'image 1 (pose de port), debout, penchee vers l'arriere."""
    sc.frame_set(1)
    D = deform("UpperTorso").to_3x3().normalized()
    skis = A.empty("Skis", (0, 0, 0), props, size=0.2)
    for k in (0, 1):          # deux skis semelle contre semelle ; fixations vers l'exterieur ; spatules ecartees en haut
        sy = (k - 0.5) * 2
        child_box(f"Ski{k}", (SKI_SIZE[0], SKI_SIZE[1] / 2, SKI_SIZE[2] - 0.5), (0.80, 0.14, 0.10, 1), skis, (0, sy * 0.05, -0.25), props)
        tip = child_box(f"SkiTip{k}", (SKI_SIZE[0], SKI_SIZE[1] / 2, 0.55), (0.93, 0.90, 0.80, 1), skis,
                        (0, sy * 0.1, SKI_SIZE[2] / 2 - 0.26), props)
        tip.rotation_euler = Euler((math.radians(-sy * 12), 0, 0), "XYZ")
        child_box(f"SkiBinding{k}", (SKI_SIZE[0] - 0.08, 0.16, 0.8), (0.12, 0.12, 0.13, 1), skis, (0, sy * 0.18, -0.2), props)
    hc = parts["RightHand"].matrix_world.translation / U
    Rw = D @ rot_deg(*carry_pose(0.0)[2]) @ rot_deg(SKI_LEAN)
    attach(skis, "RightHand", Matrix.Translation((hc + D @ SKI_OFF) * U) @ Rw.to_4x4())
    roblox_attachment(parts["RightHand"], skis, "SkisGrip (RightHand, milieu de la paire de skis, longueur = axe Y de l'objet, "
                      "semelles dos a dos sur l'axe Z)")
    lo = min((skis.matrix_world @ Vector((0, 0, sgn * SKI_SIZE[2] / 2 * U))).z for sgn in (-1, 1)) / U
    print(f"SKIS bas de la paire a {lo:.2f} studs du sol (pose de port)", flush=True)
    if visible:
        for ch in skis.children:
            show_between(ch, n_end, t_of, visible)
    return skis


def preview_carry(N, t_of):
    props = new_props()
    add_skis(props)
    A.preview_stage(sc)
    return (6.4, 11.0, 5.2), (0.4, 0.3, 3.6), (0, 5, 10, 15, 20, 25), 35


# ================================================================================================= 3. Player_GiveSkis
GIVE_R = (0.76, 1.38, 3.52)                          # poignet droit a la remise (repere du buste) : skis a cote du visage
GIVE_L = (-0.3, 1.32, 3.3)
T_TAKEN = K(18)                                      # le client prend la paire (les skis de l'apercu disparaissent)


def clip_give_skis():
    """Le joueur donne la paire de skis : il part de la pose de port (poing droit devant l'epaule), petit recul (buste en
    arriere, epaule droite qui recule, 0,13 s), tend les deux mains vers l'avant a hauteur de poitrine (skis debout entre
    les deux mains, buste incline), leger depassement a 0,40 s, tenue jusqu'a 0,60 s (le client prend la paire), puis les
    bras retombent a la pose de repos. 1 s (30 images), sans boucle, Action. Haut du corps seulement."""
    N = 30
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ht, ep = make_arm_targets()
    hr = hand_rot_targets()
    c_torso, c_wrist, c_wob = carry_pose(0.0)
    RIGHT = [(0, c_wrist), (K(4), add(c_wrist, (0.08, -0.16, 0.08))), (K(12), add(GIVE_R, (0, 0.1, 0.03))), (K(15), GIVE_R),
             (K(19), GIVE_R), (K(25), (1.6, 0.55, 2.7)), (K(29), RR), (K(30), RR)]
    LEFT = [(0, LR), (K(4), (-1.56, -0.18, 2.34)), (K(8), (-1.3, 0.7, 2.8)), (K(12), add(GIVE_L, (0, 0.06, 0.03))), (K(15), GIVE_L),
            (K(19), GIVE_L), (K(25), (-1.5, 0.5, 2.6)), (K(29), LR), (K(30), LR)]
    POLE_R = [(0, CARRY_POLE), (K(12), (2.6, -0.4, 1.4)), (K(19), (2.6, -0.4, 1.4)), (K(29), POLE_REST), (K(30), POLE_REST)]
    POLE_L = [(0, mx(POLE_REST)), (K(12), (-2.6, -0.4, 1.4)), (K(19), (-2.6, -0.4, 1.4)), (K(29), mx(POLE_REST)), (K(30), mx(POLE_REST))]
    TORSO = [(0, c_torso), (K(4), (4, 0, -4)), (K(12), (-10, 0, 3)), (K(15), (-8, 0, 2)), (K(19), (-8, 0, 2)),
             (K(25), (2, 0, 0)), (K(30), (0, 0, 0))]
    HEAD = [(0, (0, 0, 0)), (K(4), (-3, 0, 0)), (K(12), (8, 0, 0)), (K(15), (6, 0, 0)), (K(17), (1, 0, 0)), (K(19), (6, 0, 0)),
            (K(25), (-2, 0, 0)), (K(30), (0, 0, 0))]
    TILT = [(0, 0.0), (K(4), 3.0), (K(12), -15.0), (K(15), -12.0), (K(19), -12.0), (K(30), -12.0)]    # skis vers le client
    W_R = [(0, 1.0), (K(19), 1.0), (K(26), 0.0), (K(30), 0.0)]                                        # 1 = poing qui tient
    W_L = [(0, 0.0), (K(5), 0.0), (K(12), 1.0), (K(19), 1.0), (K(26), 0.0), (K(30), 0.0)]
    R_L = aim_rot((0.15, 1.0, 0.1), (0, 0, 1))      # main gauche : doigts vers l'avant, pouce en haut, paume contre les skis
    for f in frames:
        t = t_of(f)
        A.key_rot(arm, "UpperTorso", t, *hermite(TORSO, t))
        A.key_rot(arm, "Head", t, *hermite(HEAD, t))

    def hands(s, t):
        return (hermite(RIGHT, t), hermite(POLE_R, t)) if s > 0 else (hermite(LEFT, t), hermite(POLE_L, t))

    key_hand_targets(ht, ep, frames, t_of, hands)
    bake_arms(ht, ep, frames)

    def rot(s, t, F, D):
        if s > 0:
            wob = tuple(c * (1 - smooth(t / K(6))) for c in c_wob)
            hold = D @ rot_deg(hermite(TILT, t)) @ rot_deg(*wob) @ H_SKI
            return blend_rot(F, hold, smooth(hermite(W_R, t)))
        return blend_rot(F, D @ R_L, smooth(hermite(W_L, t)))

    key_hand_rot(hr, frames, t_of, rot)
    finish("Player_GiveSkis", N + 1, False, "Action", keyed=UPPER)
    overlap_check(frames, [("RightHand", "Head"), ("RightHand", "UpperTorso"), ("LeftHand", "UpperTorso"),
                           ("LeftLowerArm", "UpperTorso"), ("RightLowerArm", "UpperTorso"), ("RightHand", "LeftHand")], "remise")
    return N, t_of


def preview_give(N, t_of):
    props = new_props()
    skis = add_skis(props, visible=lambda t: t < T_TAKEN, n_end=N + 1, t_of=t_of)
    lo = 1e9
    for f in range(1, int(round(A.fr(T_TAKEN)))):
        sc.frame_set(f)
        lo = min(lo, min((skis.matrix_world @ Vector((0, 0, sgn * SKI_SIZE[2] / 2 * U))).z for sgn in (-1, 1)) / U)
    print(f"SKIS point le plus bas pendant la remise = {lo:.2f} studs du sol", flush=True)
    A.preview_stage(sc)
    sc.frame_set(1)
    return (7.0, 10.8, 5.2), (0.3, 0.8, 3.6), (0, 4, 9, 12, 16, 24), 35


# ================================================================================================= 4. Customer_HappyThumb
RECV = (0.56, 1.3, 3.1)                              # poignet droit qui recoit (le gauche est son miroir)
THUMB_W = (1.62, 1.05, 3.98)                         # poignet droit, pouce leve (a cote du visage, sans le cacher)
THUMB_AXIS = (-0.12, 0.9, 0.42)                      # poing vers l'avant et un peu vers le haut, pouce en haut


def clip_happy_thumb():
    """Le client recoit a deux mains devant lui (0,23 s, regard sur l'objet), le serre contre lui en s'ecrasant (genoux
    flechis, 0,43 s), petit sursaut de joie (etirement, talons qui decollent a peine, 0,53 s), reception amortie, et
    leve le pouce de la main droite (bras leve, coude plie, leger depassement puis petite pompe), puis revient a la pose
    de repos. 1,2 s (36 images), sans boucle, Action. Corps entier, pointes des pieds toujours au sol."""
    N = 36
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ft, kp = make_leg_ik()
    ht, ep = make_arm_targets()
    hr = hand_rot_targets(sides=(1,))
    PEL = [(0, (0, 0, 0)), (K(7), (0, 0.05, -0.03)), (K(10), (0, 0.05, -0.04)), (K(13), (0, 0.02, -0.16)), (K(16), (0, 0.03, 0.07)),
           (K(19), (0, 0, -0.07)), (K(22), (0, 0, 0.0)), (K(36), (0, 0, 0))]
    HEEL = [(0, 0.0), (K(13), 0.0), (K(16), 1.0), (K(18), 0.0), (K(36), 0.0)]
    LOW = [(0, (0, 0, 0)), (K(10), (-2, 0, 0)), (K(13), (-5, 0, 0)), (K(16), (2, 0, 0)), (K(19), (-2, 0, 0)), (K(23), (0, 0, 0)),
           (K(36), (0, 0, 0))]
    TORSO = [(0, (0, 0, 0)), (K(7), (-5, 0, 0)), (K(10), (-6, 0, 0)), (K(13), (-8, 0, 0)), (K(16), (5, 0, 4)), (K(19), (0, 0, 6)),
             (K(22), (3, 0, 5)), (K(29), (2, 0, 5)), (K(36), (0, 0, 0))]
    HEAD = [(0, (0, 0, 0)), (K(7), (-10, 0, 0)), (K(11), (-10, 0, 0)), (K(13), (-5, 0, 0)), (K(16), (9, 0, 0)), (K(19), (2, 4, 0)),
            (K(23), (7, 5, 0)), (K(28), (3, 4, 0)), (K(36), (0, 0, 0))]
    RIGHT = [(0, RR), (K(3), (1.5, 0.5, 2.5)), (K(7), RECV), (K(10), add(RECV, (0, 0, -0.07))), (K(13), (0.62, 1.12, 2.96)),
             (K(17), add(THUMB_W, (0, -0.04, 0.2))), (K(20), THUMB_W), (K(24), add(THUMB_W, (0, 0.05, 0.11))),
             (K(28), THUMB_W), (K(33), (1.6, 0.45, 2.8)), (K(36), RR)]
    LEFT = [(0, LR), (K(3), (-1.5, 0.5, 2.5)), (K(7), mx(RECV)), (K(10), add(mx(RECV), (0, 0, -0.07))), (K(13), (-0.62, 1.12, 2.96)),
            (K(17), (-0.8, 1.08, 3.04)), (K(27), (-0.84, 1.05, 2.98)), (K(32), (-1.5, 0.4, 2.5)), (K(36), LR)]
    POLE_R = [(0, POLE_REST), (K(7), (2.6, -0.4, 1.8)), (K(13), (2.6, -0.4, 1.8)), (K(17), (3.0, -0.6, 2.2)), (K(28), (3.0, -0.6, 2.2)),
              (K(36), POLE_REST)]
    POLE_L = [(0, mx(POLE_REST)), (K(7), (-2.6, -0.4, 1.8)), (K(27), (-2.6, -0.4, 1.8)), (K(36), mx(POLE_REST))]
    for f in frames:
        t = t_of(f)
        A.key_loc(arm, "LowerTorso", t, *hermite(PEL, t))
        A.key_rot(arm, "LowerTorso", t, *hermite(LOW, t))
        A.key_rot(arm, "UpperTorso", t, *hermite(TORSO, t))
        A.key_rot(arm, "Head", t, *hermite(HEAD, t))
        A.key_rot(arm, "LeftHand", t, 0, 0, 0)
        pitch = -17 * max(0.0, hermite(HEEL, t))          # jamais de pointe levee : le talon ne passe pas sous le sol
        for s, _ in SIDES:
            key_world(ft[s], f, foot_pivot(s * 0.5, 0.0, pitch, -s * 5, "toe"), foot_rot(s, pitch, 0, -s * 5))

    def hands(s, t):
        return (hermite(RIGHT, t), hermite(POLE_R, t)) if s > 0 else (hermite(LEFT, t), hermite(POLE_L, t))

    key_hand_targets(ht, ep, frames, t_of, hands)
    bake_legs(ft, kp, frames)
    bake_arms(ht, ep, frames)
    W = [(0, 0.0), (K(13), 0.0), (K(17), 1.0), (K(29), 1.0), (K(34), 0.0), (K(36), 0.0)]
    R_T = aim_rot(THUMB_AXIS, (0, -0.2, 1))
    key_hand_rot(hr, frames, t_of, lambda s, t, F, D: blend_rot(F, D @ R_T, smooth(hermite(W, t))))
    finish("Customer_HappyThumb", N + 1, False, "Action")
    ground_check(frames)
    overlap_check(frames, [("RightHand", "Head"), ("RightLowerArm", "Head"), ("RightHand", "UpperTorso"), ("LeftHand", "UpperTorso"),
                           ("LeftLowerArm", "UpperTorso"), ("RightLowerArm", "UpperTorso"), ("RightHand", "LeftHand")], "pouce")
    return N, t_of


def preview_thumb(N, t_of):
    props = new_props()
    sc.frame_set(1)
    thumb = prop_box("ThumbPreview", (0.3, 0.3, 0.52), tuple(((int("F2C9A0"[i:i + 2], 16) / 255) ** 2.2) for i in (0, 2, 4)) + (1,), props)
    hand = parts["RightHand"]
    # au repos : pouce sur la face avant de la main (le poing leve le montre vers le haut)
    attach(thumb, "RightHand", hand.matrix_world @ Matrix.Translation(Vector((0, 0.5 + 0.2, 0.0)) * U) @ rot_deg(90).to_4x4())
    show_between(thumb, N + 1, t_of, lambda t: K(15) <= t <= K(31))
    A.preview_stage(sc)
    sc.frame_set(1)
    return (3.4, 11.4, 4.4), (0.25, 0.4, 2.55), (0, 7, 13, 16, 20, 30), 42


# ================================================================================================= 5. Customer_TapFoot
HIP = (1.3, 0.24, 2.74)                              # poignet droit, main sur la hanche (le gauche est son miroir)
HIP_POLE = (3.4, -1.8, 3.3)
WATCH = (-0.48, 1.06, 3.52)                          # poignet gauche leve devant la poitrine : il regarde sa montre
TAPS = (8, 15, 22)                                   # images des claquements du pied droit
TAP_AMP = 25.0                                       # degres : pointe du pied levee
FOOT_R = (0.64, 0.3, -14.0)                          # pied droit : x, avance, lacet (pointe vers l'exterieur)


def tap_pitch(t):
    """Pointe du pied droit : montee amortie (5 images) puis claquement accelere (2 images), 3 fois."""
    for c in TAPS:
        t0, t1, tc = K(c - 7), K(c - 2), K(c)
        if t0 <= t < t1:
            u = (t - t0) / (t1 - t0)
            return TAP_AMP * (1 - (1 - u) ** 2)
        if t1 <= t < tc:
            v = (t - t1) / (tc - t1)
            return TAP_AMP * (1 - v * v)
    return 0.0


def clip_tap_foot():
    """Le client s'impatiente : mains sur les hanches, poids sur la jambe gauche, il tape du pied droit 3 fois (pointe qui
    monte puis claque, talon au sol, a 0,27 / 0,50 / 0,73 s), puis leve le poignet gauche et baisse la tete pour regarder
    sa montre (1,07 a 1,27 s), et revient a la pose de depart. Boucle 1,5 s (45 images), Movement. Corps entier."""
    N = 45
    T = N / A.FPS
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ft, kp = make_leg_ik()
    ht, ep = make_arm_targets()
    LOOK = [(0, 0.0), (K(24), 0.0), (K(31), 1.0), (K(38), 1.0), (K(44), 0.0), (K(45), 0.0)]       # 1 = il regarde sa montre
    LEFT = [(0, mx(HIP)), (K(24), mx(HIP)), (K(27), (-1.55, 0.72, 2.95)), (K(31), add(WATCH, (0, 0.03, 0.07))), (K(33), WATCH),
            (K(38), WATCH), (K(41), (-1.5, 0.66, 2.95)), (K(44), mx(HIP)), (K(45), mx(HIP))]
    POLE_L = [(0, mx(HIP_POLE)), (K(24), mx(HIP_POLE)), (K(31), (-3.2, 0.0, 2.7)), (K(38), (-3.2, 0.0, 2.7)), (K(44), mx(HIP_POLE)),
              (K(45), mx(HIP_POLE))]
    for f in frames:
        t = t_of(f)
        w = TAU * t / T
        lk = hermite(LOOK, t)
        slap = sum(max(0.0, 1 - abs(t - K(c)) / K(2)) for c in TAPS)          # petit contrecoup a chaque claquement
        A.key_loc(arm, "LowerTorso", t, -0.08, 0.0, -0.04 - 0.012 * slap)
        A.key_rot(arm, "LowerTorso", t, -1, 2.0, -3)
        A.key_rot(arm, "UpperTorso", t, -1 + 0.9 * math.sin(w) - 5 * lk, -2.5, 3 + 3 * lk)
        A.key_rot(arm, "Head", t, 3 - 22 * lk - 1.5 * slap, 3 * (1 - lk), -8 + 22 * lk)
        p = tap_pitch(t)
        key_world(ft[1], f, foot_pivot(FOOT_R[0], FOOT_R[1], p, FOOT_R[2], "heel"), foot_rot(1, p, 0, FOOT_R[2]))
        key_world(ft[-1], f, (-0.5, 0.0, ANKLE_Z), foot_rot(-1, 0, 0, 6))
        for _, side in SIDES:
            A.key_rot(arm, f"{side}Hand", t, 0, 0, 0)

    def hands(s, t):
        return (HIP, HIP_POLE) if s > 0 else (hermite(LEFT, t), hermite(POLE_L, t))

    key_hand_targets(ht, ep, frames, t_of, hands)
    bake_legs(ft, kp, frames)
    bake_arms(ht, ep, frames)
    finish("Customer_TapFoot", N + 1, True, "Movement",
           cyclic=list(ft.values()) + list(kp.values()) + list(ht.values()) + list(ep.values()))
    ground_check(frames)
    overlap_check(frames, [("LeftHand", "UpperTorso"), ("LeftLowerArm", "UpperTorso"), ("RightHand", "UpperTorso"),
                           ("RightLowerArm", "UpperTorso"), ("LeftHand", "Head"), ("RightHand", "LowerTorso"),
                           ("LeftHand", "LowerTorso")], "pied")
    return N, t_of


def preview_tap(N, t_of):
    props = new_props()
    sc.frame_set(1)
    fore = parts["LeftLowerArm"]
    watch = prop_box("WatchPreview", (1.07, 1.07, 0.2), (0.1, 0.1, 0.11, 1), props)
    child_box("WatchDial", (0.4, 0.06, 0.4), (0.92, 0.9, 0.82, 1), watch, (0, 0.54, 0), props)
    # bracelet autour de l'avant-bras gauche, pres du poignet ; cadran sur la face avant du bras au repos
    attach(watch, "LeftLowerArm", fore.matrix_world @ Matrix.Translation(Vector((0, 0, -0.36)) * U))
    A.preview_stage(sc)
    return (7.6, 8.6, 3.2), (0.2, 0.4, 2.4), (0, 6, 8, 20, 33, 40), 38


# ================================================================================================= lancement
CLIPS = {"StampPass": (clip_stamp_pass, preview_stamp), "CarrySkis": (clip_carry_skis, preview_carry),
         "GiveSkis": (clip_give_skis, preview_give), "HappyThumb": (clip_happy_thumb, preview_thumb),
         "TapFoot": (clip_tap_foot, preview_tap)}
build, prev = CLIPS[CLIP]
N, t_of = build()
loop = bool(arm["met_anim_loop"])
name = arm["met_anim_name"]
print(f"ANIM {name} images=1..{N + 1} duree={N / A.FPS:.3f}s loop={loop} priority={arm['met_anim_priority']} "
      f"pieces={arm.get('met_anim_parts', 'toutes')}", flush=True)

out = os.path.join(root, "assets", "blender", "characters", f"anim_serve_{CLIP.lower()}_r15.blend")
os.makedirs(os.path.dirname(out), exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=out, compress=True)
print("ANIM_SAVED", os.path.relpath(out, root), flush=True)

if "--preview" in argv or BACK_DIR:
    cam, look, sheet, lens = prev(N, t_of)
    n = 2 * N if loop else N + 1          # boucle : 2 cycles exacts (la video se reboucle sans saut) ; sinon 1 passage
    if loop:
        A.make_cyclic([o for o in bpy.data.objects if o.animation_data and o.animation_data.action])
    tmp = os.path.join(os.environ.get("TEMP", root), f"met_r15_serve_{CLIP.lower()}_frames")
    if "--preview" in argv:
        A.camera(sc, cam, look, lens=lens)
        pdir = os.path.join(root, "assets", "animations", "r15", "preview")
        A.render_preview(sc, os.path.join(pdir, f"{name}.mp4"), 1, n, tuple(f / A.FPS for f in sheet),
                         os.path.join(pdir, f"{name}_planche.png"), tmp)
    if BACK_DIR:                           # controle hors depot : la camera du jeu est derriere le joueur
        A.camera(sc, (-3.2, -11.5, 6.6), (0.2, 0.6, 3.4), lens=lens)
        os.makedirs(BACK_DIR, exist_ok=True)
        A.render_preview(sc, os.path.join(BACK_DIR, f"{name}_dos.mp4"), 1, n, tuple(f / A.FPS for f in sheet),
                         os.path.join(BACK_DIR, f"{name}_dos_planche.png"), tmp + "_dos")
    sc.frame_start, sc.frame_end = 1, N + 1
    print("PREVIEW_DONE", flush=True)
