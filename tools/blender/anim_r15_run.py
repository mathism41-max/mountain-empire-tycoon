# anim_r15_run.py : course R15 (DEC-115), 2e animation de la chaine : boucle de 20 images a 30 i/s (0,667 s), sur place.
# Pour le personnage du joueur et les visiteurs presses. Proprietaire : art-blender-artist.
# Usage : blender --background --factory-startup --python tools/blender/anim_r15_run.py -- <racine> [--preview]
# Sorties : assets/blender/characters/anim_run_r15.blend ; avec --preview : assets/animations/r15/preview/Run_R15.mp4 (3 boucles)
#   et Run_R15_planche.png. Export : tools/blender/export_r15_animation.py.
#
# Style demande par le createur (videos de reference d'avatars blocs, traits seulement, rien de copie) : buste tres penche
# vers l'avant, grands balancements de bras, jambes qui montent haut, rebond marque, poses de contact franches. Pas de flou
# de mouvement dans Roblox : la lisibilite vient des poses extremes et de l'espacement (on reste pres des poses cles, on
# passe vite entre elles).
# Cycle (pied droit) : 1 contact (talon devant) - 4 amorti (hanches au plus bas) - 6 passage - 8/9 poussee et envol (hanches
# au plus haut) - 11 contact gauche (talon droit tres haut derriere) - 14 genou droit qui remonte - 16 genou haut devant -
# 19 jambe qui descend chercher le sol - 21 = 1. Le pied gauche fait la meme chose decale de 10 images ; les bras sont en
# opposition, avec 2 a 3 images de retard (recouvrement) ; le buste tourne contre les hanches.
#
# Correctif du 2026-12-10 (version 2, a republier) : l'os du pied penche de ~11,4 degres vers le bas au repos ; la version 1
# copiait l'inclinaison des cibles sans compenser ce repos, d'ou une pointe relevee de 11,4 degres sur un pied « a plat »
# (et le talon 0,09 stud sous le sol). Les cibles portent maintenant bascule @ repos du pied, comme anim_r15_basics.py.
import bpy, sys, os, math
from mathutils import Vector, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import r15_rig as RIG
import r15_anim as A

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
NAME = "Run_R15"
CYCLE = 20

sc = A.new_scene(root)
arm, parts = RIG.build("R15")
J = RIG.joints()
ANKLE_Z = J["RightFoot"].y


def t_of(f):
    return (f - 1) / A.FPS


def shift(f):
    """Image du pied gauche correspondant a l'image f du pied droit (demi-cycle)."""
    return (f - 1 + CYCLE // 2) % CYCLE + 1


# ---- jambes : IK + pieds a plat (Copy Rotation des cibles)
foot_t, knee_pole = {}, {}
for s, side in ((-1, "Left"), (1, "Right")):
    foot_t[s] = A.empty(f"IK_Foot{side}", (s * 0.5, 0, ANKLE_Z))
    knee_pole[s] = A.empty(f"Pole_Knee{side}", (s * 0.55, 4.0, 1.6))
    c = A.ik(arm, f"{side}LowerLeg", foot_t[s], knee_pole[s])
    A.copy_rot(arm, f"{side}Foot", foot_t[s])
    print(f"POLE {side} jambe={A.calibrate_pole(arm, c, (s * 0.5, 0.5, 0.9))}", flush=True)

# pied droit : image -> (avant, hauteur de la cheville au-dessus de sa hauteur au repos, bascule du pied en degres)
FOOT_R = {1: (0.75, 0.0, 10), 4: (0.15, 0.0, 0), 6: (-0.3, 0.0, 0), 8: (-0.6, 0.12, -25), 9: (-0.8, 0.5, -45),
          11: (-1.1, 1.05, -70), 14: (0.1, 0.75, -45), 16: (1.1, 0.6, -15), 19: (1.15, 0.3, 5)}
FOOT_REST = arm.data.bones["RightFoot"].matrix_local.to_3x3()
print(f"FOOT_REST_PITCH {math.degrees(FOOT_REST.to_euler().x):.2f} deg (compense dans les cibles des pieds)", flush=True)


def foot_euler(pitch):
    """Inclinaison monde de la cible : bascule (pitch > 0 : pointe en l'air) appliquee au repos de l'os du pied."""
    e = (Euler((math.radians(pitch), 0, 0)).to_matrix() @ FOOT_REST).to_euler("XYZ")
    return tuple(math.degrees(a) for a in e)


for s in (-1, 1):
    keys = {}
    for f, v in FOOT_R.items():
        keys[f if s > 0 else shift(f)] = v
    keys[CYCLE + 1] = keys[1]
    for f in sorted(keys):
        y, dz, pitch = keys[f]
        # rien sous le sol : un pied incline de `pitch` autour de la cheville descend son coin le plus bas de
        # 0,5 |sin| + 0,252 cos (demi-longueur du pied, cheville 0,252 au-dessus du dessous)
        p = math.radians(pitch)
        dz = max(dz, 0.5 * abs(math.sin(p)) + ANKLE_Z * math.cos(p) - ANKLE_Z)
        A.key_obj(foot_t[s], t_of(f), loc=(s * 0.5, y, ANKLE_Z + dz), rot=foot_euler(pitch))

# ---- hanches : rebond marque, bassin qui tourne avec la jambe avant ; buste tres penche qui tourne contre ; tete qui regarde loin
BOUNCE = {1: -0.08, 4: -0.36, 6: -0.15, 8: 0.05, 9: 0.15, 11: -0.08, 14: -0.36, 16: -0.15, 18: 0.05, 19: 0.15, 21: -0.08}
HIP_TWIST = {1: 10, 4: 7, 6: 0, 9: -5, 11: -10, 14: -7, 16: 0, 19: 5, 21: 10}
for f in sorted(BOUNCE):
    A.key_loc(arm, "LowerTorso", t_of(f), 0, 0.15, BOUNCE[f])
twist_frames = sorted(HIP_TWIST)
for f in twist_frames:
    t = t_of(f)
    down = 1.0 if f in (4, 14) else 0.0
    A.key_rot(arm, "LowerTorso", t, -16 - 3 * down, 0, HIP_TWIST[f])
    A.key_rot(arm, "UpperTorso", t, -20 - 3 * down, 3 * math.sin(2 * math.pi * (f - 1) / CYCLE), -1.4 * HIP_TWIST[f])
    A.key_rot(arm, "Head", t, 30 + 3 * down, 0, 0.6 * HIP_TWIST[f])

# ---- bras en opposition (grands balancements, coude plie), 2 a 3 images de retard sur les jambes
UPPER_R = {1: -60, 4: -70, 6: -48, 9: 15, 11: 55, 14: 62, 16: 45, 19: -15, 21: -60}
ELBOW_R = {1: 35, 4: 30, 6: 40, 9: 70, 11: 85, 14: 90, 16: 80, 19: 50, 21: 35}
for s, side in ((-1, "Left"), (1, "Right")):
    for f in sorted(UPPER_R):
        src = f if s > 0 else shift(f)
        if f == CYCLE + 1:
            src = 1 if s > 0 else shift(1)
        t = t_of(f)
        A.key_rot(arm, f"{side}UpperArm", t, UPPER_R[src], -s * 18, 0)
        A.key_rot(arm, f"{side}LowerArm", t, ELBOW_R[src], 0, 0)
        A.key_rot(arm, f"{side}Hand", t, 10, 0, 0)

A.make_cyclic([arm] + list(foot_t.values()))
# jambes : IK analytique cle image par image (le solveur de Blender plie parfois a l'envers une jambe droite au repos)
for s, side in ((-1, "Left"), (1, "Right")):
    miss = A.bake_two_bone(arm, f"{side}UpperLeg", f"{side}LowerLeg", foot_t[s], knee_pole[s], range(1, CYCLE + 2))
    print(f"LEG_IK {side} ecart_max_cheville_cible={miss:.3f} studs (jambe tendue a la poussee)", flush=True)
A.make_cyclic([arm])
arm["met_anim_name"] = NAME
arm["met_anim_start"], arm["met_anim_end"] = 1, CYCLE + 1
arm["met_anim_loop"] = True
arm["met_anim_priority"] = "Movement"         # comme les mouvements du joueur ; passe au-dessus de Idle et Core
sc.frame_start, sc.frame_end = 1, CYCLE + 1

# controle : plus bas point du corps sur le cycle, et pied droit aux images d'appui a plat (4 et 6) : talon et pointe
low, low_at = 1e9, None
for f in range(1, CYCLE + 2):
    sc.frame_set(f)
    for p, ob in parts.items():
        if p not in RIG.SIZES:
            continue
        z = min((ob.matrix_world @ v.co).z for v in ob.data.vertices) / A.U
        if z < low:
            low, low_at = z, (p, f)
print(f"GROUND min_z={low:.3f} studs ({low_at[0]} image {low_at[1]})", flush=True)
for f in (4, 6):
    sc.frame_set(f)
    ob = parts["RightFoot"]
    bottom = [ob.matrix_world @ v.co for v in ob.data.vertices if v.co.z < 0]
    heel = min(bottom, key=lambda v: v.y)
    toe = max(bottom, key=lambda v: v.y)
    pitch = math.degrees(math.atan2(toe.z - heel.z, toe.y - heel.y))
    print(f"FOOT_FLAT image {f} : talon z={heel.z / A.U:.3f} pointe z={toe.z / A.U:.3f} studs, bascule du dessous={pitch:.2f} deg",
          flush=True)

out = os.path.join(root, "assets", "blender", "characters", "anim_run_r15.blend")
bpy.ops.wm.save_as_mainfile(filepath=out, compress=True)
print("ANIM_SAVED", os.path.relpath(out, root), flush=True)

if "--preview" in argv:
    mapping = A.preview_stage(sc, floor_checker=True)
    # sol qui defile sous le personnage a la vitesse des pieds en appui (2,4 studs en 8 images = 9 studs/s)
    speed = 2.4 / (8 / A.FPS)
    n = 3 * CYCLE + 1
    for f, off in ((1, 0.0), (n, speed * (n - 1) / A.FPS)):
        mapping.inputs["Location"].default_value[1] = off / 2.0   # unites du damier = 2 studs
        mapping.inputs["Location"].keyframe_insert("default_value", frame=f)
    for fc in A.fcurves(mapping.id_data):
        for kp in fc.keyframe_points:
            kp.interpolation = "LINEAR"
    A.camera(sc, (-10.0, 4.5, 4.2), (0, 0.4, 2.3), lens=40)         # trois-quarts avant-gauche, presque de profil
    pdir = os.path.join(root, "assets", "animations", "r15", "preview")
    tmp = os.path.join(os.environ.get("TEMP", root), "met_r15_run_frames")
    A.render_preview(sc, os.path.join(pdir, f"{NAME}.mp4"), 1, n, tuple(t_of(f) for f in (1, 4, 6, 9, 11, 16)),
                     os.path.join(pdir, f"{NAME}_planche.png"), tmp)
    sc.frame_start, sc.frame_end = 1, CYCLE + 1
    print("PREVIEW_DONE", flush=True)
