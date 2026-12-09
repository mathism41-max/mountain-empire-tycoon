# cine_heritage_shot2.py : ESSAI de cinematique animee dans Blender, rejouee dans Roblox (demande du createur, 2026-12-09).
# Plan 2 de « L'heritage » (Steve au boulon), 8 s a 30 images/s : camera animee avec de vraies courbes (anticipation,
# arc, ralentis : skill motion-design), poulie qui se met a tourner, perche qui part sur le cable, lanterne qui s'allume.
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
#
# Usage : blender --background --factory-startup --python tools/blender/cine_heritage_shot2.py -- <racine> [--stills] [--video]
#   (sans option : construit et enregistre assets/blender/cinematics/heritage_shot2.blend ; --stills : 6 images de controle ;
#    --video : apercu 640 x 288 (16/9 moins les bandes noires de 10 % du jeu) en MP4, sinon suite de PNG).
# Export vers Roblox : tools/blender/export_cinematic_camera.py (lit le manifeste scene["met_cine"] ecrit ici).
#
# Repere : tout est pose dans le repere du KIT (HeritageLiftRules) : origine = pied de la poulie (gare aval), +X = « right »
# du kit, +Z (Roblox) = vers le haut de la ligne, -Z = vers l'aval. Blender : x = X, y = -Z, z = Y (facade +Y Blender =
# -Z Roblox), metres (1 stud = 0,28 m). Places : HeritageLiftRules (cabane en (-17 ; -5) tournee de pi, lanternes cote +7
# a 8 + 12 k, echelle 0,6), HeritageScene (camera du plan 2, repere Stand de la poulie), LiftRules (pylones tous les
# 40 m de jeu = 100 studs), pose BoltReach de Config/HeritageCinematic.
import bpy, sys, os, math, json, random
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import kit_sheet as S

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
U = K.STUD
FPS, SECONDS = 30, 8.0
F0, F1 = 1, 1 + int(FPS * SECONDS)          # 241 images : t = (f - 1) / 30, de 0 a 8 s inclus
BLEND = os.path.join(root, "assets", "blender", "cinematics", "heritage_shot2.blend")
OUT = os.path.join(root, "assets", "blender", "cinematics", "preview")
MODULE = "src/shared/Config/CinematicTracks/HeritageShot2Track.luau"   # pas Config/Cinematics/ : conflit avec Config/Cinematics.luau (ModuleNames.spec)
ASPECT, LETTERBOX = 16 / 9, 0.1               # HeritageCinematic.Framing.Letterbox (part de la hauteur, chaque bande)


def kit(x, y, z):
    """Point du repere du kit (studs, Roblox) -> Blender (metres)."""
    return Vector((x * U, -z * U, y * U))


def fr(t):
    return F0 + t * FPS


# ----------------------------------------------------------------------------------------------- terrain du plan
def ground_y(z):
    """Sol du kit (studs) : plat autour de la poulie, puis pente de 18 % vers l'amont (raccord doux de 15 a 30)."""
    if z <= 15:
        return 0.0
    if z <= 30:
        return 0.18 * (z - 15) ** 2 / 30
    return 0.18 * (z - 22.5)


CABLE_DROP = (4.13, 3.95, 4.5)            # reperes CableDropLeft / Right de la poulie (studs)
PYLON_Z = (100.0, 200.0)                  # LiftRules : un pylone tous les 40 m de jeu (StudsPerMeter 2,5)


def pylon_scale():
    """HeritageLiftRules.PylonScale : brins du pylone de l'Art (demi-largeur 1,65 m, brin 1,4 m) ramenes a +/-4,13 studs."""
    half_strand = (1.65 / U) * (1.4 / 1.65)
    s = 4.13 / half_strand
    return s, (6.08 / U) * s * (5.5 / 6.08)


PYL_S, PYL_CABLE = pylon_scale()
CABLE_TOP = ground_y(PYLON_Z[0]) + PYL_CABLE
CABLE_SLOPE = (CABLE_TOP - CABLE_DROP[1]) / (PYLON_Z[0] - CABLE_DROP[2])


def cable_y(a):
    return CABLE_DROP[1] + CABLE_SLOPE * (a - CABLE_DROP[2])


def build_ground(sc):
    xs = [-260 + 10 * i for i in range(53)]
    zs = [-200 + 8 * j for j in range(76)]
    verts = [kit(x, ground_y(z), z) for z in zs for x in xs]
    nx = len(xs)
    faces = [(j * nx + i, j * nx + i + 1, (j + 1) * nx + i + 1, (j + 1) * nx + i) for j in range(len(zs) - 1) for i in range(nx - 1)]
    me = bpy.data.meshes.new("Ground")
    me.from_pydata(verts, [], faces)
    for p in me.polygons:
        p.use_smooth = True
    m = bpy.data.materials.new("M_GroundSnow")
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*K.hex_rgb("EEF2F8"), 1)
    b.inputs["Roughness"].default_value = 0.85
    me.materials.append(m)
    ob = bpy.data.objects.new("Ground", me)
    sc.collection.objects.link(ob)
    # massifs lointains (fond du plan, pas dans le jeu : le jeu a son propre horizon)
    snow = K.material("Snow")
    rock = K.material("Stone") if "Stone" in K.PALETTE else snow
    rng = random.Random(7)
    for k, (x, z, h, r) in enumerate([(-520, 900, 420, 520), (60, 1100, 520, 600), (560, 850, 380, 480), (-900, 600, 300, 520),
                                      (900, 500, 340, 520), (-650, -700, 300, 520), (420, -800, 360, 560), (0, -1100, 420, 640)]):
        me = bpy.data.meshes.new(f"Peak{k}")
        n = 14
        vs = [kit(0, 0, 0)]
        ring = []
        for i in range(n):
            a = 2 * math.pi * i / n + rng.uniform(-0.2, 0.2)
            rr = r * rng.uniform(0.75, 1.1)
            ring.append(kit(math.cos(a) * rr, 0, math.sin(a) * rr))
        top = kit(rng.uniform(-0.1, 0.1) * r, h, rng.uniform(-0.1, 0.1) * r)
        me.from_pydata([top] + ring, [], [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)])
        me.materials.append(snow)
        ob = bpy.data.objects.new(f"Peak{k}", me)
        ob.location = kit(x, ground_y(z) - 4, z)
        sc.collection.objects.link(ob)


# ----------------------------------------------------------------------------------------------- objets du jeu
def place(objs, at, yaw_deg=0.0, scale=1.0):
    """Pose un modele importe (pivot = origine du FBX) a `at` (kit, studs), tourne autour de Y Roblox, a l'echelle."""
    M = Matrix.Translation(kit(*at)) @ Matrix.Rotation(R(yaw_deg), 4, "Z") @ Matrix.Scale(scale, 4)
    for o in objs:
        o.matrix_world = M @ o.matrix_world


def load(coll, rel):
    objs = S.import_fbx_piece(root, rel, coll)
    for o in objs:
        o.hide_render = o.name.split(".")[0].endswith("_Anchor")
    return objs


def copy_objs(objs, coll):
    out = []
    for o in objs:
        c = o.copy()
        coll.objects.link(c)
        out.append(c)
    return out


JOINTS = [("Root", "HumanoidRootPart", "LowerTorso"), ("Waist", "LowerTorso", "UpperTorso"), ("Neck", "UpperTorso", "Head"),
          ("LeftShoulder", "UpperTorso", "LeftUpperArm"), ("LeftElbow", "LeftUpperArm", "LeftLowerArm"),
          ("LeftWrist", "LeftLowerArm", "LeftHand"), ("RightShoulder", "UpperTorso", "RightUpperArm"),
          ("RightElbow", "RightUpperArm", "RightLowerArm"), ("RightWrist", "RightLowerArm", "RightHand"),
          ("LeftHip", "LowerTorso", "LeftUpperLeg"), ("LeftKnee", "LeftUpperLeg", "LeftLowerLeg"),
          ("LeftAnkle", "LeftLowerLeg", "LeftFoot"), ("RightHip", "LowerTorso", "RightUpperLeg"),
          ("RightKnee", "RightUpperLeg", "RightLowerLeg"), ("RightAnkle", "RightLowerLeg", "RightFoot")]
C3 = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))   # Roblox (X, Y, Z) -> Blender (x, y, z) = (X, -Z, Y)

# Pose BoltReach (Config/HeritageCinematic.Poses, degres, repere des articulations R15) + l'epaule droite que le jeu
# anime (Strokes.EmileBolt) figee bras tendu vers le boulon. Pas d'animation de personnage dans cet essai.
BOLT_REACH = {"Waist": (-12, 0, 0), "Neck": (-18, 0, 0), "LeftShoulder": (50, 0, -6), "LeftElbow": (35, 0, 0),
              "RightShoulder": (62, 0, 8), "RightElbow": (20, 0, 0), "LeftHip": (6, 0, 0), "RightHip": (6, 0, 0),
              "LeftKnee": (-10, 0, 0), "RightKnee": (-10, 0, 0), "LeftAnkle": (4, 0, 0), "RightAnkle": (4, 0, 0)}


def pose_character(objs, rig, pose):
    J = {j["name"]: Vector((j["pos"][0], -j["pos"][2], j["pos"][1])) * U for j in rig["joints"]}
    M = {"HumanoidRootPart": Matrix.Identity(4)}
    for jn, p0, p1 in JOINTS:
        x, y, z = pose.get(jn, (0, 0, 0))
        Rr = Euler((R(x), R(y), R(z)), "XYZ").to_matrix()           # CFrame.Angles(x, y, z) = Rx * Ry * Rz
        Rb = (C3 @ Rr @ C3.transposed()).to_4x4()
        M[p1] = M[p0] @ Matrix.Translation(J[jn]) @ Rb @ Matrix.Translation(-J[jn])
    for o in objs:
        part = o.name.split(".")[0].split("_R15_v2_")[-1].split("_")[0]
        if part in M:
            o.matrix_world = M[part] @ o.matrix_world


def build_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.name = "HeritageShot2"
    K.setup_render(sc, res=(640, int(round(640 / ASPECT * (1 - 2 * LETTERBOX)))), samples=16)
    for o in [o for o in sc.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(o)
    try:
        sc.view_settings.view_transform = "AgX"
        sc.view_settings.look = "AgX - Base Contrast"
    except Exception:
        pass
    sc.view_settings.exposure = 0.0
    # Lumiere « photo doree » (etalonnage G1 : 16 h 15, soleil bas et chaud, ombres longues)
    sun_d = bpy.data.lights.new("Sun", "SUN")
    sun_d.energy = 4.2
    sun_d.color = K.hex_rgb("FFC98E")
    sun_d.angle = R(2.5)
    sun = bpy.data.objects.new("Sun", sun_d)
    sun.rotation_euler = Euler((R(74), 0, R(-128)), "XYZ")      # soleil bas (16 deg) cote aval-droit du kit
    sc.collection.objects.link(sun)
    w = sc.world
    nt = w.node_tree
    bg = next(n for n in nt.nodes if n.type == "BACKGROUND")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    nt.links.new(tc.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs["Z"], ramp.inputs["Fac"])
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (*K.hex_rgb("F2D2A2"), 1)
    ramp.color_ramp.elements[1].position = 0.45
    ramp.color_ramp.elements[1].color = (*K.hex_rgb("8EAFD6"), 1)
    nt.links.new(ramp.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 1.1

    build_ground(sc)
    coll = bpy.data.collections.new("Shot2")
    sc.collection.children.link(coll)

    anchor = bpy.data.objects.new("MET_Anchor_PulleyFoot", None)          # pied de la gare (poulie) = repere du kit
    anchor.empty_display_type = "ARROWS"
    coll.objects.link(anchor)

    # Poulie d'Emile (gare aval) : roue sur un pivot anime (repere HubAxis), le reste fixe.
    pulley = load(coll, "assets/models/heritage_cine/pulley_new.fbx")
    wheel = bpy.data.objects.new("Anim_Wheel", None)
    wheel.location = kit(0, 3.75, 0)
    coll.objects.link(wheel)
    bpy.context.view_layer.update()
    for o in pulley:
        if "_Wheel_" in o.name:
            mw = o.matrix_world.copy()
            o.parent = wheel
            o.matrix_parent_inverse = wheel.matrix_world.inverted()
            o.matrix_world = mw

    # Cabane du levier : HeritageLiftRules.CabinOffset (-17 ; -5), demi-tour (CabinYaw = pi).
    cabin = load(coll, "assets/models/heritage_cine/lever_cabin_new.fbx")
    place(cabin, (-17, ground_y(-5), -5), 180)

    # Lanternes de la ligne : cote +7, a 8 + 12 k, echelle 0,6, tournees vers la ligne (LookVector = -right).
    lamp_src = load(coll, "assets/models/heritage_cine/oldstreetlamp.fbx")
    S.preview_materials(root, lamp_src, extra_alpha={"GlassDark": 0.55})     # vitres a 0,5 de transparence comme dans le jeu
    lamps = []
    for k in range(5):
        z = 8 + 12 * k
        objs = lamp_src if k == 0 else copy_objs(lamp_src, coll)
        if k:
            for o, s in zip(objs, lamp_src):
                o.matrix_world = s.matrix_world.copy()
        lamps.append(objs)
    for k, objs in enumerate(lamps):
        place(objs, (7, ground_y(8 + 12 * k), 8 + 12 * k), 90, 0.6)

    # Pylones de l'Art (LiftRules : tous les 100 studs), reduits pour que leurs brins tombent a +/-4,13.
    pyl_src = load(coll, "assets/models/lift/lift_pylon.fbx")
    for k, z in enumerate(PYLON_Z):
        objs = pyl_src if k == 0 else copy_objs(pyl_src, coll)
        if k:
            for o, s in zip(objs, pyl_src):
                o.matrix_world = s.matrix_world.copy()
        place(objs, (0, ground_y(z), z), 180, PYL_S)

    # Cables (deux brins) : des reperes CableDrop de la poulie aux galets des pylones.
    steel = K.material("Iron")
    for side in (-1, 1):
        pts = [(side * CABLE_DROP[0], CABLE_DROP[1], CABLE_DROP[2])] + [(side * 4.13, ground_y(z) + PYL_CABLE, z) for z in PYLON_Z]
        for p, q in zip(pts, pts[1:]):
            a, b = kit(*p), kit(*q)
            d = b - a
            bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.08 * U, depth=d.length, location=(a + b) / 2)
            cyl = bpy.context.active_object
            cyl.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
            cyl.data.materials.append(steel)
            for c in list(cyl.users_collection):
                c.objects.unlink(cyl)
            coll.objects.link(cyl)

    # Steve jeune (modele R15 v2 de l'Art) au repere Stand de la poulie, face a la poulie, pose BoltReach figee.
    steve = load(coll, "assets/models/heritage_cine/emile_young_r15_v2.fbx")
    atlas = bpy.data.materials.new("M_CineCharacters")          # atlas du jeu (MET_Cine_Characters_Color.png, UV du modele)
    atlas.use_nodes = True
    nt = atlas.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.join(root, "assets/textures/heritage_cine/MET_Cine_Characters_Color.png"))
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.8
    for o in steve:
        o.data.materials[0] = atlas
    rig = json.load(open(os.path.join(root, "assets/models/heritage_cine/rig_emile_young_r15_v2.json"), encoding="utf-8"))
    pose_character(steve, rig, BOLT_REACH)
    place(steve, (0, 0, -5.514), 180)

    # Sapins (fond), hors du couloir de la ligne et de la cabane.
    fir_src = load(coll, "assets/models/kit_vegetation/fir_snow_xl.fbx")
    rng = random.Random(11)
    spots = []
    while len(spots) < 26:
        x, z = rng.uniform(-150, 150), rng.uniform(-150, 230)
        if abs(x) < 26 and z > -40:
            continue
        if math.hypot(x + 17, z + 5) < 18 or math.hypot(x, z) < 30:
            continue
        if all(math.hypot(x - a, z - b) > 16 for a, b in spots):
            spots.append((x, z))
    for k, (x, z) in enumerate(spots):
        objs = fir_src if k == 0 else copy_objs(fir_src, coll)
        if k:
            for o, s in zip(objs, fir_src):
                o.matrix_world = s.matrix_world.copy()
        place(objs, (x, ground_y(z) - 0.5, z), rng.uniform(0, 360), rng.uniform(0.45, 0.65))

    # Perche (modele de l'Art), accrochee au brin montant (gauche, PercheSide = -1) par son repere Clamp.
    perche = load(coll, "assets/models/heritage_cine/perche_new.fbx")
    clamp = bpy.data.objects.new("Anim_PercheClamp", None)
    coll.objects.link(clamp)
    pole = bpy.data.objects.new("Anim_Perche", None)                       # pivot du modele (exporte)
    coll.objects.link(pole)
    pole.parent = clamp
    PS = 0.34
    pole.location = (0, 0, -19.54 * U * PS)
    pole.scale = (PS, PS, PS)
    for o in perche:
        o.parent = pole
    # l'import FBX remet la cadence de la scene a celle du fichier (24) : 30 images/s fixees ici, apres les imports
    sc.render.fps, sc.render.fps_base = FPS, 1.0
    sc.frame_start, sc.frame_end = F0, F1
    return sc, coll, anchor, wheel, clamp, pole, lamps


# ----------------------------------------------------------------------------------------------- animation
def key(obj, path, t, value, index=-1, interp="BEZIER", easing="AUTO"):
    if index >= 0:
        getattr(obj, path)[index] = value
    else:
        if path.startswith("["):
            obj[path[2:-2]] = value
        else:
            setattr(obj, path, value)
    obj.keyframe_insert(data_path=path, index=index, frame=fr(t))
    fc = fcurve(obj, path, max(index, 0))
    for kp in fc.keyframe_points:
        if abs(kp.co.x - fr(t)) < 1e-3:
            kp.interpolation = interp
            kp.easing = easing
    return fc


def fcurve(idb, path, index=0):
    ad = idb.animation_data
    act = ad.action
    try:
        fcs = act.fcurves
    except AttributeError:   # actions en couches (Blender 4.4+) : canal du slot
        fcs = act.layers[0].strips[0].channelbag(ad.action_slot).fcurves
    for fc in fcs:
        if fc.data_path == path and fc.array_index == index:
            return fc
    raise KeyError(path)


def shape(fc, segs):
    """Courbes de motion design sur la F-courbe : pour chaque segment (t0, t1, sortie, entree), poignees a plat dont la
    longueur est une part de la duree : sortie = depart lent (slow in), entree = arrivee lente (slow out, ralenti)."""
    pts = {round(kp.co.x, 3): kp for kp in fc.keyframe_points}
    for t0, t1, out_share, in_share in segs:
        a, b = pts[round(fr(t0), 3)], pts[round(fr(t1), 3)]
        a.interpolation = "BEZIER"
        a.handle_right_type = "FREE"
        b.handle_left_type = "FREE"
        d = b.co.x - a.co.x
        a.handle_right = (a.co.x + d * out_share, a.co.y)
        b.handle_left = (b.co.x - d * in_share, b.co.y)
    fc.update()


def add_driver(obj, path, index, expr, var_obj, var_path):
    fc = obj.driver_add(path, index) if index >= 0 else obj.driver_add(path)
    drv = fc.driver
    drv.type = "SCRIPTED"
    drv.expression = expr                      # expression simple (aucun Python execute : evaluateur interne)
    v = drv.variables.new()
    v.name = "t"
    v.type = "SINGLE_PROP"
    v.targets[0].id = var_obj
    v.targets[0].data_path = var_path
    return fc


# Ancres du mouvement de camera (repere du kit, studs) : orbite autour du boulon.
PIVOT = (0.0, 4.2, -3.55)                 # repere BoltTop de la poulie, un peu sous le boulon


def animate(sc, coll, wheel, clamp, pole, lamps):
    # ---- camera : orbite (arc) + bras (distance, hauteur) + cible + focale. Une piste par grandeur, cles peu nombreuses.
    orbit = bpy.data.objects.new("CamOrbit", None)
    orbit.location = kit(*PIVOT)
    coll.objects.link(orbit)
    cam_d = bpy.data.cameras.new("Cam_Shot2")
    cam_d.sensor_fit = "HORIZONTAL"
    cam_d.sensor_width = 36.0
    cam_d.clip_start = 0.05
    cam_d.clip_end = 2000.0
    cam = bpy.data.objects.new("Cam_Shot2", cam_d)
    coll.objects.link(cam)
    cam.parent = orbit
    target = bpy.data.objects.new("CamTarget", None)
    coll.objects.link(target)
    focus = bpy.data.objects.new("Anim_Focus", None)
    coll.objects.link(focus)
    tr = cam.constraints.new("TRACK_TO")
    tr.target = target
    tr.track_axis = "TRACK_NEGATIVE_Z"
    tr.up_axis = "UP_Y"
    sc.camera = cam
    cam_d.dof.use_dof = True
    cam_d.dof.focus_object = focus
    cam_d.dof.aperture_fstop = 2.8

    # Orbite phi (angle dans le plan du kit, depuis +X vers +Z) : depart = camera actuelle du plan 2 (HeritageScene :
    # kit (-6,4 ; 5 ; 0,9) -> phi 145,2 deg, r 7,8, h 0,8). Anticipation : petit recul de 4 deg (0 -> 0,7 s), puis l'arc
    # passe derriere l'epaule de Steve jusqu'a 238 deg (la ligne qui monte se revele), lent au depart, long ralenti.
    # Blender : phi Roblox (de +X vers +Z) = rotation de -phi autour de z Blender.
    key(orbit, "rotation_euler", 0.0, -R(145.2), 2)
    key(orbit, "rotation_euler", 0.7, -R(141.0), 2)
    fc = key(orbit, "rotation_euler", 8.0, -R(238.0), 2)
    shape(fc, [(0.0, 0.7, 0.5, 0.5), (0.7, 8.0, 0.38, 0.55)])
    # Bras : distance r (x local) et hauteur h (z local). Recouvrement : la hauteur part 0,2 s avant, la distance 0,2 s apres.
    for t, r_, in_ in ((0.0, 7.8, None), (0.7, 7.55, None), (8.0, 9.6, None)):
        key(cam, "location", t if t != 8.0 else 8.0, r_ * U, 0)
    fc = fcurve(cam, "location", 0)
    shape(fc, [(0.0, 0.7, 0.5, 0.5), (0.7, 8.0, 0.45, 0.5)])
    # Hauteur : anticipation vers le bas (0,8 -> 0,6), puis la grue monte au-dessus de la roue (2,7) pour reveler la ligne.
    for t, h in ((0.0, 0.8), (0.6, 0.6), (8.0, 2.7)):
        key(cam, "location", t, h * U, 2)
    shape(fcurve(cam, "location", 2), [(0.0, 0.6, 0.5, 0.5), (0.6, 8.0, 0.35, 0.55)])
    # Cible (ou regarde la camera) : suit l'arc avec 0,25 s de retard (follow-through), des mains de Steve vers la ligne.
    tgt = [(0.0, (0.0, 4.2, -4.8)), (0.95, (0.0, 4.2, -4.8)), (8.0, (1.5, 4.4, 9.0))]
    for i in range(3):
        for t, p in tgt:
            key(target, "location", t, kit(*p)[i], i)
        shape(fcurve(target, "location", i), [(0.95, 8.0, 0.42, 0.55)])
    # Focale : 45 deg verticaux (plan 2 actuel) -> 48 deg en fin d'arc (la ligne entre dans le cadre).
    for t, v in ((0.0, 45.0), (1.0, 45.0), (8.0, 48.0)):
        hf = 2 * math.atan(math.tan(R(v) / 2) * ASPECT)
        key(cam_d, "lens", t, 18.0 / math.tan(hf / 2))
    shape(fcurve(cam_d, "lens"), [(1.0, 8.0, 0.4, 0.5)])
    # Mise au point : sur le boulon, puis bascule sur la ligne (perche, lanterne) pendant l'arc (5,0 -> 6,2 s).
    for i in range(3):
        for t, p in ((0.0, (0.0, 4.37, -3.55)), (5.0, (0.0, 4.37, -3.55)), (6.2, (1.0, 6.0, 16.0))):
            key(focus, "location", t, kit(*p)[i], i, interp="SINE", easing="EASE_IN_OUT")

    # ---- la remontee repart : « travel » = studs de cable deroules (une seule grandeur pour la roue et la perche).
    lift = bpy.data.objects.new("Anim_Lift", None)
    coll.objects.link(lift)
    # (l'interpolation d'une cle regle le segment qui la SUIT)
    key(lift, '["travel"]', 0.0, 0.0, interp="CONSTANT")
    key(lift, '["travel"]', 3.6, 0.0, interp="SINE", easing="EASE_IN_OUT")       # anticipation : le cable se tend
    key(lift, '["travel"]', 3.9, -0.12, interp="QUAD", easing="EASE_IN")         # demarrage (vitesse 0 -> 5 studs/s)
    key(lift, '["travel"]', 5.4, 3.63, interp="LINEAR")                          # cable a vitesse constante (mecanique)
    key(lift, '["travel"]', 8.0, 3.63 + 5.0 * 2.6)
    # roue : rayon des brins 4,13 studs ; sens : le brin gauche (x = -4,13) monte vers +Z, rotation + autour de Y Roblox.
    add_driver(wheel, "rotation_euler", 2, "t / 4.13", lift, '["travel"]')
    # perche : accrochee au brin montant, depart a 14 studs de la poulie.
    A0 = 14.0
    add_driver(clamp, "location", 0, f"{-4.13 * U}", lift, '["travel"]')
    add_driver(clamp, "location", 1, f"-({A0} + t) * {U}", lift, '["travel"]')
    add_driver(clamp, "location", 2, f"({CABLE_DROP[1]} + {CABLE_SLOPE:.5f} * ({A0} + t - {CABLE_DROP[2]})) * {U}", lift, '["travel"]')
    # balancement : le bas de la perche reste en arriere au demarrage puis la depasse et s'amortit (follow-through).
    for t, a in ((0.0, 0.0), (3.9, 0.0), (4.55, 12.0), (5.25, -4.5), (5.9, 1.6), (6.6, 0.0)):
        key(clamp, "rotation_euler", t, R(a), 0)
    fc = fcurve(clamp, "rotation_euler", 0)
    for kp in fc.keyframe_points:
        kp.interpolation = "SINE"
        kp.easing = "EASE_IN_OUT"

    # ---- lanterne n° 1 : s'allume quand la remontee est lancee (deux pulsations douces, pas de clignotement rapide).
    lamp = bpy.data.objects.new("Anim_Lamp1", None)
    coll.objects.link(lamp)
    for t, g, it in ((0.0, 0.0, "CONSTANT"), (5.5, 0.0, "SINE"), (5.72, 0.55, "SINE"), (5.9, 0.18, "CUBIC"), (6.7, 1.0, "CUBIC"),
                     (8.0, 1.0, "CONSTANT")):
        key(lamp, '["glow"]', t, g, interp=it, easing="EASE_IN_OUT" if it == "SINE" else "EASE_OUT")
    bulb = next(o for o in lamps[0] if o.name.split(".")[0].endswith("_Light"))
    off = bpy.data.materials.new("M_LampOff")                 # les autres lanternes restent eteintes dans ce plan
    off.use_nodes = True
    ob_ = next(n for n in off.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    ob_.inputs["Base Color"].default_value = (*K.hex_rgb("6B5A44"), 1)
    ob_.inputs["Roughness"].default_value = 0.4
    for objs in lamps:
        for o in objs:
            if o.name.split(".")[0].endswith("_Light"):
                o.data.materials[0] = off
    bulb.data = bulb.data.copy()                 # maillage propre a la lanterne n° 1 (les autres restent eteintes)
    m = bpy.data.materials.new("M_Lamp1_Glow")
    m.use_nodes = True
    bulb.data.materials[0] = m
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*K.hex_rgb("E8C79A"), 1)
    b.inputs["Emission Color"].default_value = (*K.hex_rgb("FFB65C"), 1)
    fc = m.node_tree.driver_add(f'nodes["{b.name}"].inputs[{list(b.inputs).index(b.inputs["Emission Strength"])}].default_value')
    fc.driver.type = "SCRIPTED"
    fc.driver.expression = "t * 60.0"
    v = fc.driver.variables.new()
    v.name, v.type = "t", "SINGLE_PROP"
    v.targets[0].id = lamp
    v.targets[0].data_path = '["glow"]'
    pl_d = bpy.data.lights.new("Lamp1Light", "POINT")
    pl_d.color = K.hex_rgb("FFB65C")
    pl_d.shadow_soft_size = 0.05
    pl = bpy.data.objects.new("Lamp1Light", pl_d)
    pl.location = kit(7, ground_y(8) + 15.98 * 0.6, 8)
    coll.objects.link(pl)
    fc = pl_d.driver_add("energy")
    fc.driver.type = "SCRIPTED"
    fc.driver.expression = "t * 250.0"
    v = fc.driver.variables.new()
    v.name, v.type = "t", "SINGLE_PROP"
    v.targets[0].id = lamp
    v.targets[0].data_path = '["glow"]'

    # ---- reperes de temps (synchronisation des sons, exportes dans Events)
    for name, t in (("BoltLastTurn", 3.2), ("LiftStart", 3.6), ("CableMoving", 4.0), ("LampOn", 5.5), ("End", 8.0)):
        sc.timeline_markers.new(name, frame=int(round(fr(t))))
    return cam


MANIFEST = {
    "name": "HeritageShot2Track",
    "title": "Plan 2 de « L'héritage » : Steve au boulon (essai Blender)",
    "module": MODULE,
    "camera": "Cam_Shot2",
    "anchor": "MET_Anchor_PulleyFoot",
    "anchor_doc": "pied de la poulie d'Émile (gare aval du téléski) = kitFoot de HeritageScene / TrackModels.buildHeritage "
                  "(LookVector vers l'aval, +Z vers le haut de la ligne)",
    "aspect": ASPECT,
    "letterbox": LETTERBOX,
    "focus": "Anim_Focus",
    "objects": {"Perche": {"object": "Anim_Perche", "model": "MET_Cine_Perche_New", "folder": "Cinematic",
                           "doc": "perche du téléski sur le brin montant (pivot du modèle, échelle Scale)"}},
    "values": {"WheelDeg": {"object": "Anim_Wheel", "path": "rotation_euler[2]", "scale": 180 / math.pi, "digits": 1,
                            "doc": "rotation de la roue de la poulie autour de Y (degrés, cumulés) : pièces *_Wheel_* autour du repère HubAxis"},
               "CableTravel": {"object": "Anim_Lift", "path": '["travel"]', "scale": 1.0, "digits": 3,
                               "doc": "câble déroulé depuis le départ (studs) : avance des perches sur le VRAI câble du jeu (perche de la piste Objects.Perche partie à 14 studs de la poulie)"},
               "LampGlow": {"object": "Anim_Lamp1", "path": '["glow"]', "scale": 1.0, "digits": 3,
                            "doc": "lanterne n° 1 de la ligne (HeritageLamp_1) : 0 = éteinte, 1 = allumée (Neon + PointLight)"}},
}


def main():
    sc, coll, anchor, wheel, clamp, pole, lamps = build_scene()
    animate(sc, coll, wheel, clamp, pole, lamps)
    sc["met_cine"] = json.dumps(MANIFEST, ensure_ascii=False)
    assert sc.render.fps == FPS and sc.render.fps_base == 1.0, "cadence"
    tris = sum(K.tri_count(o) for o in sc.objects if o.type == "MESH" and not o.name.startswith(("Ground", "Peak")))
    print(f"SCENE_BUILT objects={len(sc.objects)} tris_props={tris} frames={F0}..{F1} fps={FPS} res="
          f"{sc.render.resolution_x}x{sc.render.resolution_y} cable_slope={CABLE_SLOPE:.4f} pylon_scale={PYL_S:.3f}", flush=True)
    os.makedirs(os.path.dirname(BLEND), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND, compress=True)
    print("BLEND_SAVED", os.path.relpath(BLEND, root), flush=True)
    os.makedirs(OUT, exist_ok=True)
    if "--stills" in argv:
        for t in (0.0, 0.7, 2.5, 4.5, 6.0, 8.0):
            sc.frame_set(int(round(fr(t))))
            p = os.path.join(OUT, f"shot2_t{t:.1f}.png")
            sc.render.filepath = p
            bpy.ops.render.render(write_still=True)
        S.save_grid([os.path.join(OUT, f"shot2_t{t:.1f}.png") for t in (0.0, 0.7, 2.5, 4.5, 6.0, 8.0)], 3,
                    os.path.join(OUT, "shot2_planche.png"))
        print("STILLS_DONE", flush=True)
    if "--video" in argv:
        render_video(sc)


def render_video(sc):
    st = sc.render.image_settings
    kind = "PNG"
    try:
        if hasattr(st, "media_type"):
            st.media_type = "VIDEO"
        st.file_format = "FFMPEG"
        sc.render.ffmpeg.format = "MPEG4"
        sc.render.ffmpeg.codec = "H264"
        sc.render.ffmpeg.constant_rate_factor = "MEDIUM"
        sc.render.filepath = os.path.join(OUT, "heritage_shot2_preview.mp4")
        kind = "MP4"
    except Exception as e:
        print("FFMPEG indisponible :", e, flush=True)
        if hasattr(st, "media_type"):
            st.media_type = "IMAGE"
        st.file_format = "PNG"
        sc.render.filepath = os.path.join(OUT, "frames", "shot2_")
    sc.render.use_file_extension = kind == "PNG"
    bpy.ops.render.render(animation=True)
    print(f"VIDEO_DONE {kind} {sc.render.filepath}", flush=True)


main()
