# anim_r15_emileyoung_tightenbolt.py : animation R15 d'essai (DEC-115) : Steve jeune serre le boulon, 4 s en boucle propre.
# Proprietaire : art-blender-artist. Identifiant « EmileYoung » garde (DEC-112 : seul le nom affiche devient Steve).
# Usage : blender --background --factory-startup --python tools/blender/anim_r15_emileyoung_tightenbolt.py -- <racine> [--preview]
# Sorties : assets/blender/characters/anim_emileyoung_tightenbolt.blend (rig R15 + IK + action), et avec --preview :
#   assets/animations/r15/preview/EmileYoung_TightenBolt.mp4 (640 x 360) et _planche.png.
# Export Roblox : tools/blender/export_r15_animation.py (lit met_anim_* sur l'armature).
#
# Recit du geste (skill motion-design : anticipation, poids, arcs, recouvrement, ralentis) :
#   0,00-0,35 s  anticipation : il se grandit un peu, buste en arriere, bras qui reculent ;
#   0,35-1,00    approche : pas du pied droit vers l'avant (arc du pied), hanches en avant et plus bas, buste penche,
#                les mains arrivent sur la cle (gauche au bout du manche, droite au milieu) ;
#   1,15-1,95    1er tour : recul de la cle (prise d'elan), traction lente au debut (le boulon resiste) puis qui cede,
#                poids vers l'arriere, epaules qui tournent, tete qui suit ; petit rebond ;
#   1,95-2,35    retour de la cle (cliquet), plus leger ;
#   2,35-3,05    2e tour, plus fort (genoux plus flechis, epaules plus tournees) ;
#   3,05-3,30    pause : il souffle, releve la tete ;
#   3,30-4,00    il lache, recule le pied droit, se redresse (leger depassement vers l'arriere) et revient a la pose de depart.
import bpy, sys, os, math
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import r15_rig as RIG
import r15_anim as A

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
NAME = "EmileYoung_TightenBolt"
U = A.U

sc = A.new_scene(root)
arm, parts = RIG.build("R15")
J = RIG.joints()
WRIST = {s: Vector((s * 1.5, 0.0, J["LeftHand" if s < 0 else "RightHand"].y)) for s in (-1, 1)}     # (x, avant, haut)
ANKLE = {s: Vector((s * 0.5, 0.0, J["LeftFoot" if s < 0 else "RightFoot"].y)) for s in (-1, 1)}

# ---- accessoires de l'apercu (non exportes) : bord de la poulie, boulon, cle a cliquet
BOLT = Vector((0.6, 2.0, 3.35))       # studs (x, avant, haut) : boulon a hauteur de poitrine, 2 studs devant (bras R15 : 1,64 stud)
props = bpy.data.collections.new("Props")
sc.collection.children.link(props)


def box(name, size, loc, color, coll=props, parent=None):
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
    if parent:
        ob.parent = parent
        ob.location = Vector(loc) * U
    else:
        ob.location = Vector(loc) * U
    return ob


box("Rim", (4.0, 1.2, 0.5), BOLT + Vector((0.4, 0.45, -0.42)), (0.62, 0.08, 0.07, 1))
box("RimPost", (0.9, 0.9, 2.6), BOLT + Vector((0.4, 0.6, -1.95)), (0.12, 0.12, 0.13, 1))
box("BoltHead", (0.35, 0.35, 0.22), BOLT + Vector((0, 0, -0.05)), (0.55, 0.55, 0.52, 1))
wrench = A.empty("Wrench", BOLT + Vector((0, 0, 0.08)), props)
box("WrenchHandle", (1.15, 0.16, 0.1), (0.62, 0, 0), (0.35, 0.36, 0.38, 1), parent=wrench)
box("WrenchHead", (0.42, 0.42, 0.14), (0, 0, 0), (0.35, 0.36, 0.38, 1), parent=wrench)
grip = {-1: A.empty("GripL", (0.85, 0, 0.02), props), 1: A.empty("GripR", (0.35, 0, 0.02), props)}
for g in grip.values():
    g.parent = wrench

# ---- IK : mains (cibles accrochees a la cle par Copy Location, influence animee), pieds plantes, poles
hand_t, hand_pole, foot_t, knee_pole, hold = {}, {}, {}, {}, {}
for s, side in ((-1, "Left"), (1, "Right")):
    hand_t[s] = A.empty(f"IK_Hand{side}", WRIST[s])
    hand_pole[s] = A.empty(f"Pole_Elbow{side}", (s * 2.8, 0.2, 2.4))
    foot_t[s] = A.empty(f"IK_Foot{side}", ANKLE[s])
    knee_pole[s] = A.empty(f"Pole_Knee{side}", (s * 0.6, 3.0, 1.3))
    hold[s] = A.copy_loc(hand_t[s], grip[s])
    ca = A.ik(arm, f"{side}LowerArm", hand_t[s], hand_pole[s])
    cl = A.ik(arm, f"{side}LowerLeg", foot_t[s], knee_pole[s])
    A.copy_rot(arm, f"{side}Foot", foot_t[s])
    pa = A.calibrate_pole(arm, ca, (s * 1.3, 1.4, 3.2))
    pl = A.calibrate_pole(arm, cl, (s * 0.5, 0.4, 0.8))
    print(f"POLE {side} bras={pa} jambe={pl}", flush=True)

# ---- cles
T_GRIP_IN, T_GRIP_OUT = (0.85, 1.0), (3.25, 3.45)


def theta_pos(s, deg):
    """Position monde (studs) de la prise de la main s pour un angle de cle donne."""
    r = 0.85 if s < 0 else 0.35
    a = math.radians(deg)
    return BOLT + Vector((math.cos(a) * r, math.sin(a) * r, 0.1))


# cle (angle autour du boulon, depuis +x vers +y) : 200 deg = manche vers la gauche et un peu vers lui
for t, a, ip in ((0.0, 200, None), (1.25, 200, None), (1.32, 194, None), (1.85, 245, None), (1.97, 241, None),
                 (2.35, 200, None), (2.45, 193, None), (2.97, 248, None), (3.07, 244, None), (3.30, 244, None),
                 (3.95, 200, None), (4.0, 200, None)):
    A.key_obj(wrench, t, rot=(0, 0, a))
# traction : depart tres lent (le boulon resiste), fin rapide qui cede -> courbe Quint en entree
for fc in A.fcurves(wrench):
    for kp in fc.keyframe_points:
        if abs(kp.co.x - A.fr(1.32)) < 1e-3 or abs(kp.co.x - A.fr(2.45)) < 1e-3:
            kp.interpolation, kp.easing = "QUINT", "EASE_IN"
        if abs(kp.co.x - A.fr(1.85)) < 1e-3 or abs(kp.co.x - A.fr(2.97)) < 1e-3:
            kp.interpolation, kp.easing = "SINE", "EASE_OUT"

# prise des mains (influence 0 -> 1 -> 0) et cibles libres avant / apres
for s in (-1, 1):
    for t, v in ((0.0, 0.0), (T_GRIP_IN[0], 0.0), (T_GRIP_IN[1], 1.0), (T_GRIP_OUT[0], 1.0), (T_GRIP_OUT[1], 0.0), (4.0, 0.0)):
        hold[s].influence = v
        hold[s].keyframe_insert("influence", frame=A.fr(t))
    w = WRIST[s]
    A.key_obj(hand_t[s], 0.0, loc=w)
    A.key_obj(hand_t[s], 0.3, loc=w + Vector((s * 0.05, -0.25, 0.05)))                 # anticipation : bras qui reculent
    A.key_obj(hand_t[s], 0.65, loc=(w + theta_pos(s, 200)) / 2 + Vector((s * 0.25, 0.1, 0.1)))  # arc par l'exterieur vers la cle
    A.key_obj(hand_t[s], T_GRIP_IN[1], loc=theta_pos(s, 200))
    A.key_obj(hand_t[s], T_GRIP_OUT[0], loc=theta_pos(s, 244))
    A.key_obj(hand_t[s], 3.6, loc=w + Vector((s * 0.15, 0.45, 0.4)))                    # les mains lachent et descendent
    A.key_obj(hand_t[s], 3.85, loc=w + Vector((0, -0.08, 0.0)))                         # petit balancier
    A.key_obj(hand_t[s], 4.0, loc=w)

# pieds : le gauche reste plante ; le droit avance puis revient (arc)
fl, frt = foot_t[-1], foot_t[1]
A.key_obj(fl, 0.0, loc=ANKLE[-1], rot=(0, 0, 0))
A.key_obj(fl, 4.0, loc=ANKLE[-1], rot=(0, 0, 0))
for t, loc, rot in ((0.0, ANKLE[1], (0, 0, 0)), (0.4, ANKLE[1], (0, 0, 0)), (0.55, ANKLE[1] + Vector((0, 0.3, 0.38)), (-12, 0, 0)),
                    (0.75, ANKLE[1] + Vector((-0.05, 0.7, 0.0)), (0, 0, -8)), (3.35, ANKLE[1] + Vector((-0.05, 0.7, 0.0)), (0, 0, -8)),
                    (3.52, ANKLE[1] + Vector((0, 0.35, 0.33)), (-10, 0, -4)), (3.7, ANKLE[1], (0, 0, 0)), (4.0, ANKLE[1], (0, 0, 0))):
    A.key_obj(frt, t, loc=loc, rot=rot)

# hanches (Pose LowerTorso : translation + rotation), buste, tete
for t, loc, rot in ((0.0, (0, 0, 0), (0, 0, 0)), (0.3, (0, -0.06, 0.05), (3, 0, 0)), (0.95, (0.05, 0.3, -0.16), (-8, 0, -5)),
                    (1.25, (0.08, 0.34, -0.15), (-9, 0, -8)), (1.85, (-0.02, 0.16, -0.24), (-5, 0, 6)),
                    (2.3, (0.05, 0.3, -0.16), (-8, 0, -6)), (2.45, (0.08, 0.36, -0.16), (-10, 0, -9)),
                    (2.97, (-0.04, 0.13, -0.27), (-4, 0, 8)), (3.2, (0.03, 0.26, -0.15), (-7, 0, 0)),
                    (3.75, (0, -0.04, 0.03), (2, 0, 0)), (4.0, (0, 0, 0), (0, 0, 0))):
    A.key_loc(arm, "LowerTorso", t, *loc)
    A.key_rot(arm, "LowerTorso", t, *rot)
for t, rot in ((0.0, (0, 0, 0)), (0.3, (4, 0, 0)), (0.95, (-14, 0, -4)), (1.25, (-13, -3, -10)), (1.85, (-9, 4, 14)),
               (2.3, (-14, 0, -6)), (2.45, (-13, -3, -12)), (2.97, (-8, 5, 16)), (3.2, (-11, 0, 4)), (3.5, (-4, 0, 0)),
               (3.75, (3, 0, 0)), (4.0, (0, 0, 0))):
    A.key_rot(arm, "UpperTorso", t, *rot)
for t, rot in ((0.0, (0, 0, 0)), (0.3, (-3, 0, 0)), (0.95, (-4, 0, 4)), (1.3, (-6, 0, 6)), (1.9, (-9, 0, -6)), (2.4, (-5, 0, 5)),
               (3.0, (-10, 0, -8)), (3.25, (12, 0, 0)), (3.6, (4, 0, 0)), (3.8, (-3, 0, 0)), (4.0, (0, 0, 0))):
    A.key_rot(arm, "Head", t, *rot)
for side in ("Left", "Right"):                                # poignets : prise ferme pendant l'effort
    for t, rot in ((0.0, (0, 0, 0)), (0.85, (0, 0, 0)), (1.0, (25, 0, 0)), (3.25, (25, 0, 0)), (3.45, (0, 0, 0)), (4.0, (0, 0, 0))):
        A.key_rot(arm, f"{side}Hand", t, *rot)

arm["met_anim_name"] = NAME
arm["met_anim_start"], arm["met_anim_end"] = 1, int(A.fr(4.0))
arm["met_anim_loop"] = True
arm["met_anim_priority"] = "Action"
sc.frame_start, sc.frame_end = 1, int(A.fr(4.0))

# controle : ecart entre les poignets et leurs cibles pendant la prise (la cle est-elle atteignable ?)
worst = 0.0
for f in range(int(A.fr(1.0)), int(A.fr(3.25)) + 1, 3):
    sc.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get()
    pe = arm.evaluated_get(dg).pose.bones
    for s, side in ((-1, "Left"), (1, "Right")):
        tgt = hand_t[s].evaluated_get(dg).matrix_world.translation
        worst = max(worst, (pe[f"{side}LowerArm"].tail - tgt).length / U)
print(f"IK_REACH max_ecart_poignet_cible={worst:.3f} studs (prise de 1,0 a 3,25 s)", flush=True)

out = os.path.join(root, "assets", "blender", "characters", "anim_emileyoung_tightenbolt.blend")
os.makedirs(os.path.dirname(out), exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=out, compress=True)
print("ANIM_SAVED", os.path.relpath(out, root), flush=True)

if "--preview" in argv:
    A.preview_stage(sc)
    A.camera(sc, (-4.5, 9.0, 7.6), (0.1, 1.2, 2.7), lens=36)        # trois-quarts avant-gauche, en plongee : mains et cle visibles
    pdir = os.path.join(root, "assets", "animations", "r15", "preview")
    tmp = os.path.join(os.environ.get("TEMP", root), "met_r15_bolt_frames")
    A.render_preview(sc, os.path.join(pdir, f"{NAME}.mp4"), 1, int(A.fr(4.0)), (0.0, 0.3, 1.0, 1.85, 2.97, 3.75),
                     os.path.join(pdir, f"{NAME}_planche.png"), tmp)
    print("PREVIEW_DONE", flush=True)
