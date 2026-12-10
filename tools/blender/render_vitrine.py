# render_vitrine.py : propositions de vitrine (icones 512 x 512, miniatures 1920 x 1080) rendues dans Blender avec NOS modeles.
# Proprietaire : art-blender-artist. DEC-118 (vitrine du lancement), DEC-050 (aucune marque ni logo), DEC-112 (Steve).
# Propositions seulement : rien n'est envoye sur Roblox sans l'accord du createur.
#
# Usage (un plan par processus, Blender 5.3 headless) :
#   blender --background --factory-startup --python tools/blender/render_vitrine.py -- <racine> <plan> [--quick]
#   plans : iconA iconB iconC mini1 mini2 mini3 planche   (--quick : demi-resolution, peu d'echantillons, pour les essais ;
#   iconC --no-aurora : variante sans aurore boreale -> icone_C_variante_sans_aurore.png)
# Sorties : assets/vitrine/icone_A.png ... icone_C.png, miniature_1.png ... miniature_3.png ;
#           planche : docs/reports/img/vitrine-propositions-2026-12-10.jpg (lit les 6 images deja rendues).
# Images intermediaires (deux moities de la miniature 1) : dossier temporaire du systeme, jamais dans le depot.
#
# Modeles utilises (FBX du depot, rien de telecharge) : heritage_cine (poulie, perches, lanterne, cabane du levier, Steve R15 v2),
# heritage/oldstation (vestiges), kit_chair (telesiege), kit_village (maisons, lampadaires), village (lodge, boutique, cafe),
# v1/hotel_3, vegetation (sapins enneiges), horizon (sommets). Visiteurs : corps R15 en blocs de tools/blender/r15_rig.py
# (memes proportions que les visiteurs du jeu, echarpe seulement, pas de bonnet ni de casque : retour du createur 2026-12-10).
import bpy, bmesh, sys, os, math, random, tempfile
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import kit_sheet as S
import r15_rig as RIG

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv else os.getcwd())
SHOT = argv[1] if len(argv) > 1 else "iconA"
QUICK = "--quick" in argv
NO_AURORA = "--no-aurora" in argv        # icone C sans aurore (en jeu, l'aurore n'est pour l'instant qu'une teinte, DEC-105)
U = K.STUD
OUT = os.path.join(root, "assets", "vitrine")
TMP = os.path.join(tempfile.gettempdir(), "met_vitrine")
os.makedirs(OUT, exist_ok=True)
os.makedirs(TMP, exist_ok=True)
SC = None
LIB = {}


# ============================================================================================ scene, lumiere, compositeur
def new_scene(res, samples):
    global SC
    SC = K.reset_scene()
    LIB.clear()
    _MESH.clear()
    _RMATS.clear()
    sc = SC
    sc.render.engine = "BLENDER_EEVEE"
    q = 0.5 if QUICK else 1.0
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = int(100 * q)
    sc.render.image_settings.file_format = "PNG"
    sc.render.film_transparent = False
    sc.render.filter_size = 1.2
    ee = sc.eevee
    ee.taa_render_samples = 12 if QUICK else samples
    for k, v in (("use_raytracing", True), ("use_shadows", True), ("shadow_ray_count", 2), ("shadow_step_count", 8),
                 ("use_fast_gi", True), ("shadow_resolution_scale", 1.0), ("shadow_pool_size", "1024")):
        try:
            setattr(ee, k, v)
        except Exception:
            pass
    sc.view_settings.view_transform = "AgX"
    try:
        sc.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass
    sc.world = bpy.data.worlds.new("MET_VitrineSky")
    return sc


def sky(stops, strength=1.0, stars=0):
    """Ciel en degrade vertical : stops = [(hauteur -1..1, hex)], du bas vers le haut. stars : etoiles (nuit)."""
    w = SC.world
    w.use_nodes = True
    nt = w.node_tree
    bg = next(n for n in nt.nodes if n.type == "BACKGROUND")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = -1.0
    mr.inputs["From Max"].default_value = 1.0
    nt.links.new(tc.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs["Z"], mr.inputs["Value"])
    nt.links.new(mr.outputs["Result"], ramp.inputs["Fac"])
    els = ramp.color_ramp.elements
    while len(els) < len(stops):
        els.new(0.5)
    for e, (pos, hx) in zip(els, stops):
        e.position = (pos + 1) / 2
        e.color = (*K.hex_rgb(hx), 1)
    col = ramp.outputs["Color"]
    if stars:
        vor = nt.nodes.new("ShaderNodeTexVoronoi")
        vor.inputs["Scale"].default_value = stars
        vor.feature = "F1"
        st = nt.nodes.new("ShaderNodeMapRange")
        st.inputs["From Min"].default_value = 0.035
        st.inputs["From Max"].default_value = 0.0
        st.inputs["To Max"].default_value = 1.4
        st.clamp = True
        nt.links.new(tc.outputs["Generated"], vor.inputs["Vector"])
        nt.links.new(vor.outputs["Distance"], st.inputs["Value"])
        hz = nt.nodes.new("ShaderNodeMapRange")        # pas d'etoiles pres de l'horizon
        hz.inputs["From Min"].default_value = 0.05
        hz.inputs["From Max"].default_value = 0.35
        nt.links.new(sep.outputs["Z"], hz.inputs["Value"])
        m1 = nt.nodes.new("ShaderNodeMath")
        m1.operation = "MULTIPLY"
        nt.links.new(st.outputs["Result"], m1.inputs[0])
        nt.links.new(hz.outputs["Result"], m1.inputs[1])
        add = nt.nodes.new("ShaderNodeMix")
        add.data_type = "RGBA"
        add.blend_type = "ADD"
        add.inputs["Factor"].default_value = 1.0
        nt.links.new(col, add.inputs[6])
        nt.links.new(m1.outputs["Value"], add.inputs[7])
        col = add.outputs[2]
    nt.links.new(col, bg.inputs["Color"])
    bg.inputs["Strength"].default_value = strength


def sun(rot_deg, hexc, energy, angle=2.0):
    d = bpy.data.lights.new("Sun", "SUN")
    d.energy = energy
    d.color = K.hex_rgb(hexc)
    d.angle = R(angle)
    o = bpy.data.objects.new("Sun", d)
    o.rotation_euler = Euler([R(a) for a in rot_deg], "XYZ")
    SC.collection.objects.link(o)
    return o


def point(loc, hexc="FFB65C", energy=60.0, radius=0.15):
    d = bpy.data.lights.new("Pt", "POINT")
    d.energy = energy
    d.color = K.hex_rgb(hexc)
    d.shadow_soft_size = radius
    o = bpy.data.objects.new("Pt", d)
    o.location = loc
    SC.collection.objects.link(o)
    return o


def camera(loc, target, lens=35.0, dof=None):
    cd = bpy.data.cameras.new("Cam")
    cd.lens = lens
    cd.clip_start = 0.05
    cd.clip_end = 6000
    cam = bpy.data.objects.new("Cam", cd)
    cam.location = loc
    cam.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    SC.collection.objects.link(cam)
    SC.camera = cam
    if dof:
        cd.dof.use_dof = True
        cd.dof.focus_distance = (Vector(target) - Vector(loc)).length if dof[0] is None else dof[0]
        cd.dof.aperture_fstop = dof[1]
    return cam


def compositor(bloom=0.5, threshold=1.0, mist=None, vignette=0.25):
    """Bloom (lanternes, fenetres), brume de distance (passe Mist) et vignette douce. mist = (hex, debut m, profondeur m, force)."""
    try:
        ng = bpy.data.node_groups.new("MET_VitrineComp", "CompositorNodeTree")
        ng.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
        SC.compositing_node_group = ng
        SC.render.use_compositing = True
        rl = ng.nodes.new("CompositorNodeRLayers")
        img = rl.outputs["Image"]
        if mist:
            SC.view_layers[0].use_pass_mist = True
            ms = SC.world.mist_settings
            ms.start, ms.depth, ms.falloff = mist[1], mist[2], "QUADRATIC"
            mx = ng.nodes.new("ShaderNodeMix")
            mx.data_type = "RGBA"
            mm = ng.nodes.new("ShaderNodeMath")
            mm.operation = "MULTIPLY"
            ng.links.new(rl.outputs["Mist"], mm.inputs[0])
            mm.inputs[1].default_value = mist[3]
            ng.links.new(mm.outputs[0], mx.inputs["Factor"])
            ng.links.new(img, mx.inputs[6])
            mx.inputs[7].default_value = (*K.hex_rgb(mist[0]), 1)
            img = mx.outputs[2]
        if bloom:
            gl = ng.nodes.new("CompositorNodeGlare")
            gl.inputs["Type"].default_value = "Bloom"
            gl.inputs["Quality"].default_value = "High"
            gl.inputs["Threshold"].default_value = threshold
            gl.inputs["Strength"].default_value = bloom
            gl.inputs["Size"].default_value = 0.75
            ng.links.new(img, gl.inputs["Image"])
            img = gl.outputs["Image"]
        if vignette:
            el = ng.nodes.new("CompositorNodeEllipseMask")
            el.inputs["Size"].default_value = (1.25, 1.25)
            bl = ng.nodes.new("CompositorNodeBlur")
            bl.inputs["Size"].default_value = (300, 300)
            try:
                bl.inputs["Type"].default_value = "Gaussian"
            except Exception:
                pass
            ng.links.new(el.outputs["Mask"], bl.inputs["Image"])
            mr = ng.nodes.new("ShaderNodeMapRange")
            mr.inputs["To Min"].default_value = 1 - vignette
            ng.links.new(bl.outputs["Image"], mr.inputs["Value"])
            mx = ng.nodes.new("ShaderNodeMix")
            mx.data_type = "RGBA"
            mx.blend_type = "MULTIPLY"
            mx.inputs["Factor"].default_value = 1.0
            ng.links.new(img, mx.inputs[6])
            ng.links.new(mr.outputs["Result"], mx.inputs[7])
            img = mx.outputs[2]
        out = ng.nodes.new("NodeGroupOutput")
        ng.links.new(img, out.inputs[0])
        print("VITRINE_COMPOSITOR ok", flush=True)
    except Exception as e:
        print("VITRINE_COMPOSITOR off:", e, flush=True)


def render(path):
    SC.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("VITRINE_RENDER", os.path.relpath(path, root) if path.startswith(root) else path, flush=True)


# ============================================================================================ terrain, neige, chute de neige
def simple_mat(name, hexc, rough=0.8, emit=0.0, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*K.hex_rgb(hexc), 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (*K.hex_rgb(hexc), 1)
        b.inputs["Emission Strength"].default_value = emit
    return m


def snow_mat():
    m = simple_mat("M_VitrineSnow", "EAF1FB", 0.55)
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 9.0
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.12
    nt.links.new(nz.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], b.inputs["Normal"])
    try:
        b.inputs["Subsurface Weight"].default_value = 0.15
        b.inputs["Subsurface Radius"].default_value = (0.6, 0.8, 1.0)
    except Exception:
        pass
    return m


def terrain(hfun, x0, x1, y0, y1, step=2.0, name="Ground"):
    nx = int((x1 - x0) / step) + 1
    ny = int((y1 - y0) / step) + 1
    verts = [(x0 + i * step, y0 + j * step, hfun(x0 + i * step, y0 + j * step)) for j in range(ny) for i in range(nx)]
    faces = [(j * nx + i, j * nx + i + 1, (j + 1) * nx + i + 1, (j + 1) * nx + i) for j in range(ny - 1) for i in range(nx - 1)]
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    for p in me.polygons:
        p.use_smooth = True
    me.materials.append(snow_mat())
    ob = bpy.data.objects.new(name, me)
    SC.collection.objects.link(ob)
    return ob


def bumps(seed=3, amp=0.25, scale=9.0):
    rng = random.Random(seed)
    waves = [(rng.uniform(0.5, 1.5) / scale, rng.uniform(0.5, 1.5) / scale, rng.uniform(0, 6.28)) for _ in range(5)]
    return lambda x, y: amp * sum(math.sin(a * x + p) * math.cos(b * y + p * 0.7) for a, b, p in waves) / 2.5


def snowfall(cam, n, near, far, radius, seed=1, emit=0.6):
    """Flocons dans le champ de la camera (points instancies)."""
    rng = random.Random(seed)
    bpy.context.view_layer.update()
    cd = cam.data
    sx = SC.render.resolution_x / max(SC.render.resolution_x, SC.render.resolution_y)
    sy = SC.render.resolution_y / max(SC.render.resolution_x, SC.render.resolution_y)
    t = 18.0 / cd.lens
    M = cam.matrix_world
    pts = []
    for _ in range(n):
        d = near + (far - near) * rng.random() ** 1.6
        pts.append(M @ Vector((rng.uniform(-1, 1) * t * sx * d * 1.1, rng.uniform(-1, 1) * t * sy * d * 1.1, -d)))
    me = bpy.data.meshes.new("SnowPts")
    me.from_pydata(pts, [], [])
    host = bpy.data.objects.new("SnowPts", me)
    SC.collection.objects.link(host)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=radius)
    fl = bpy.context.active_object
    fl.data.materials.append(simple_mat("M_Flake", "FFFFFF", 0.5, emit=emit))
    fl.parent = host
    fl.visible_shadow = False
    host.visible_shadow = False
    host.instance_type = "VERTS"
    return host


# ============================================================================================ modeles du depot
def lib(rel):
    if rel not in LIB:
        coll = bpy.data.collections.new("LIB")
        SC.collection.children.link(coll)
        objs = S.import_fbx_piece(root, rel, coll)
        S.preview_materials(root, objs)
        for o in objs:
            o.hide_render = True
            o.hide_set(True)
        LIB[rel] = objs
    return LIB[rel]


def put(rel, loc, rotz=0.0, scale=1.0, skip=(), mats=None):
    """Copie d'un FBX du depot posee a loc (metres), tournee de rotz degres, a l'echelle."""
    out = []
    M = Matrix.Translation(Vector(loc)) @ Matrix.Rotation(R(rotz), 4, "Z") @ Matrix.Scale(scale, 4)
    for o in lib(rel):
        n = o.name.split(".")[0]
        if n.endswith("_Anchor") or any(s in n for s in skip):
            continue
        c = o.copy()
        SC.collection.objects.link(c)
        c.matrix_world = M @ o.matrix_world
        c.hide_render = False
        c.hide_set(False)
        if mats:
            k = n.rsplit("_", 1)[-1]
            if k in mats:
                c.data = c.data.copy()
                c.data.materials[0] = mats[k]
        out.append(c)
    return out


def glow_mats(glass=1.0, light=4.0, glassdark=None):
    """Regle l'emission des vitres eclairees et des ampoules du kit (nuit : plus fort)."""
    for m in bpy.data.materials:
        if not m.use_nodes:
            continue
        b = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if b is None:
            continue
        if m.name.startswith("M_Glass") and not m.name.startswith("M_GlassDark"):
            b.inputs["Emission Strength"].default_value = glass
        elif m.name.startswith("M_Light"):
            b.inputs["Emission Strength"].default_value = light
        elif glassdark is not None and m.name.startswith("M_GlassDark"):
            b.inputs["Emission Color"].default_value = (*K.hex_rgb("FFB65C"), 1)
            b.inputs["Emission Strength"].default_value = glassdark


def peaks(items):
    """Sommets de l'horizon du jeu : (fichier, x, y, z, echelle, rotz)."""
    for f, x, y, z, s, r in items:
        put(f"assets/models/horizon/{f}.fbx", (x, y, z), r, s)


def forest(rng, n, xr, yr, hfun, avoid=None, files=("fir_snow_a", "fir_snow_b"), smin=0.8, smax=1.5, xl=0.25):
    for _ in range(n):
        x, y = rng.uniform(*xr), rng.uniform(*yr)
        if avoid and avoid(x, y):
            continue
        if rng.random() < xl:
            put("assets/models/kit_vegetation/fir_snow_xl.fbx", (x, y, hfun(x, y) - 0.2), rng.uniform(0, 360), rng.uniform(0.6, 1.0))
        else:
            f = rng.choice(files)
            put(f"assets/models/vegetation/{f}.fbx", (x, y, hfun(x, y) - 0.2), rng.uniform(0, 360), rng.uniform(smin, smax))


_MESH = {}


def rod(a, b, r, mat, name="Cable", seg=8):
    """Cylindre de a a b (maillage construit sans operateur : rapide meme avec des milliers d'objets)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    key = ("rod", round(r, 4), round(d.length, 3), seg, mat.name)
    if key not in _MESH:
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r, depth=d.length)
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(mat)
        _MESH[key] = me
    o = bpy.data.objects.new(name, _MESH[key])
    SC.collection.objects.link(o)
    o.matrix_world = Matrix.Translation((a + b) / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    return o


def box(c, size, mat, rot=None, name="Box", bevel=0.0):
    """Boite (taille en metres) centree en c, chanfreinee ; maillage partage par taille et matiere."""
    bevel = min(bevel, min(size) * 0.45)
    key = ("box", tuple(round(v, 4) for v in size), round(bevel, 4), mat.name)
    if key not in _MESH:
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        if bevel > 0:
            bmesh.ops.bevel(bm, geom=list(bm.edges) + list(bm.verts), offset=bevel, segments=2, affect="EDGES", profile=0.5)
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(mat)
        _MESH[key] = me
    o = bpy.data.objects.new(name, _MESH[key])
    SC.collection.objects.link(o)
    M = Matrix.Translation(Vector(c))
    if rot is not None:
        M = M @ Euler(rot, "XYZ").to_matrix().to_4x4()
    o.matrix_world = M
    return o


# ============================================================================================ personnages R15
JOINTS = [("Root", "HumanoidRootPart", "LowerTorso"), ("Waist", "LowerTorso", "UpperTorso"), ("Neck", "UpperTorso", "Head"),
          ("LeftShoulder", "UpperTorso", "LeftUpperArm"), ("LeftElbow", "LeftUpperArm", "LeftLowerArm"),
          ("LeftWrist", "LeftLowerArm", "LeftHand"), ("RightShoulder", "UpperTorso", "RightUpperArm"),
          ("RightElbow", "RightUpperArm", "RightLowerArm"), ("RightWrist", "RightLowerArm", "RightHand"),
          ("LeftHip", "LowerTorso", "LeftUpperLeg"), ("LeftKnee", "LeftUpperLeg", "LeftLowerLeg"),
          ("LeftAnkle", "LeftLowerLeg", "LeftFoot"), ("RightHip", "LowerTorso", "RightUpperLeg"),
          ("RightKnee", "RightUpperLeg", "RightLowerLeg"), ("RightAnkle", "RightLowerLeg", "RightFoot")]
C3 = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))   # Roblox (X, Y, Z) -> Blender (X, -Z, Y)


def pose_mats(jpos, pose):
    """Matrices de pose (Blender) par piece, a partir des positions d'articulation (metres Blender) et des angles Roblox."""
    M = {"HumanoidRootPart": Matrix.Identity(4)}
    for jn, p0, p1 in JOINTS:
        x, y, z = pose.get(jn, (0, 0, 0))
        Rr = Euler((R(x), R(y), R(z)), "XYZ").to_matrix()
        Rb = (C3 @ Rr @ C3.transposed()).to_4x4()
        J = jpos[p1]
        M[p1] = M[p0] @ Matrix.Translation(J) @ Rb @ Matrix.Translation(-J)
    return M


def steve(loc, rotz, pose, old=True):
    """Steve (DEC-112) : modele R15 v2 de la cinematique (identifiants internes Emile gardes), pose par articulations."""
    import json
    name = "emile_old_r15_v2" if old else "emile_young_r15_v2"
    rig = json.load(open(os.path.join(root, "assets", "models", "heritage_cine", f"rig_{name}.json"), encoding="utf-8"))
    J = {}
    for j in rig["joints"]:
        p = j["pos"]
        J[j["part1"]] = Vector((p[0], -p[2], p[1])) * U
    M = pose_mats(J, pose)
    if "M_CineCharacters" not in bpy.data.materials:            # atlas du jeu (visage, barbe, bonnet : UV du modele)
        atlas = bpy.data.materials.new("M_CineCharacters")
        atlas.use_nodes = True
        nt = atlas.node_tree
        b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(os.path.join(root, "assets/textures/heritage_cine/MET_Cine_Characters_Color.png"))
        nt.links.new(tex.outputs["Color"], b.inputs["Base Color"])
        b.inputs["Roughness"].default_value = 0.8
    atlas = bpy.data.materials["M_CineCharacters"]
    objs = put(f"assets/models/heritage_cine/{name}.fbx", (0, 0, 0))
    for o in objs:
        o.data = o.data.copy()
        o.data.materials[0] = atlas
    G = Matrix.Translation(Vector(loc)) @ Matrix.Rotation(R(rotz), 4, "Z")
    for o in objs:
        part = o.name.split(".")[0].split("_R15_v2_")[-1].split("_")[0]
        o.matrix_world = G @ M.get(part, Matrix.Identity(4)) @ o.matrix_world
    return objs


_RMATS = {}


def rmat(hexc, rough=0.65):
    if hexc not in _RMATS:
        _RMATS[hexc] = simple_mat("M_R15_" + hexc, hexc, rough)
    return _RMATS[hexc]


def visitor(loc, rotz, look, pose, skis=None, poles=False, tilt=(0.0, 0.0)):
    """Visiteur R15 en blocs (memes tailles que le rig du jeu) : veste, pantalon, echarpe, cheveux ; skis et batons en option.
    look : dict jacket, pants, scarf, skin, hair (hex). tilt : (pente avant, inclinaison laterale) en degres."""
    C = RIG.centers()
    Jr = RIG.joints()
    J = {k: RIG.rb(v) for k, v in Jr.items()}
    M = pose_mats(J, pose)
    keys = {"Head": "skin", "UpperTorso": "jacket", "LowerTorso": "pants", "LeftUpperArm": "jacket", "RightUpperArm": "jacket",
            "LeftLowerArm": "jacket", "RightLowerArm": "jacket", "LeftHand": "gloves", "RightHand": "gloves",
            "LeftUpperLeg": "pants", "RightUpperLeg": "pants", "LeftLowerLeg": "pants", "RightLowerLeg": "pants",
            "LeftFoot": "boots", "RightFoot": "boots"}
    lk = {"skin": "E8B894", "pants": "2B2D33", "gloves": "2B2D33", "boots": "1C1C1E", "hair": "4A2E1E", "scarf": "C8282E"}
    lk.update(look)
    parts = []

    def blk(p, size_studs, center_studs, key, bevel=0.06):
        sx, sy, sz = (s * U for s in (size_studs[0], size_studs[2], size_studs[1]))
        o = box(RIG.rb(center_studs), (sx, sy, sz), rmat(lk[key] if key in lk else key), name=f"Vis_{p}", bevel=bevel * U)
        o.matrix_world = M[p] @ o.matrix_world
        parts.append(o)
        return o
    for p, size in RIG.SIZES.items():
        if p == "HumanoidRootPart":
            continue
        blk(p, size, C[p], keys[p], 0.18 if p == "Head" else 0.06)
    hc, hs = C["Head"], RIG.SIZES["Head"]
    for s in (-1, 1):
        blk("Head", (0.14, 0.24, 0.04), hc + Vector((s * 0.25, 0.1, -hs[2] / 2 - 0.01)), "1A1A20", 0)
    blk("Head", (0.42, 0.07, 0.04), hc + Vector((0, -0.25, -hs[2] / 2 - 0.01)), "6B2E2A", 0)
    blk("Head", (hs[0] + 0.1, 0.38, hs[2] + 0.1), hc + Vector((0, hs[1] / 2 - 0.08, 0.04)), "hair", 0.1)
    blk("Head", (hs[0] + 0.1, 0.9, 0.3), hc + Vector((0, 0.05, hs[2] / 2 - 0.05)), "hair", 0.08)
    ut = C["UpperTorso"]
    blk("UpperTorso", (1.5, 0.38, 1.2), ut + Vector((0, 0.72, 0)), "scarf", 0.12)
    blk("UpperTorso", (0.38, 0.9, 0.16), ut + Vector((0.35, 0.2, -0.6)), "scarf", 0.04)
    blk("UpperTorso", (0.08, 1.2, 0.04), ut + Vector((0, -0.1, -0.52)), "1B1B20", 0)   # fermeture de la veste
    if skis:
        for f in ("LeftFoot", "RightFoot"):
            fc = C[f]
            blk(f, (0.42, 0.1, 6.2), Vector((fc.x, 0.0, -0.7)), skis, 0.04)
            blk(f, (0.42, 0.1, 0.6), Vector((fc.x, 0.12, -3.6)), skis, 0.04)
    if poles:
        for h, side in (("LeftHand", -1), ("RightHand", 1)):
            hcx = C[h]
            a = RIG.rb(hcx)
            b = RIG.rb(hcx + Vector((side * 0.3, -3.6, 1.0)))
            o = rod(a, b, 0.012, rmat("8E959C", 0.3), name="Pole")
            o.matrix_world = M[h] @ o.matrix_world
            parts.append(o)
    zmin = min((o.matrix_world @ v.co).z for o in parts for v in o.data.vertices)
    G = (Matrix.Translation(Vector(loc)) @ Matrix.Rotation(R(rotz), 4, "Z") @ Matrix.Rotation(R(tilt[0]), 4, "X")
         @ Matrix.Rotation(R(tilt[1]), 4, "Y") @ Matrix.Translation((0, 0, -zmin)))
    for o in parts:
        o.matrix_world = G @ o.matrix_world
    return parts


SKI = {"Waist": (-16, 0, 0), "Neck": (12, 0, 0), "LeftShoulder": (28, 0, -14), "RightShoulder": (28, 0, 14),
       "LeftElbow": (45, 0, 0), "RightElbow": (45, 0, 0), "LeftHip": (38, 0, -3), "RightHip": (38, 0, 3),
       "LeftKnee": (-52, 0, 0), "RightKnee": (-52, 0, 0), "LeftAnkle": (14, 0, 0), "RightAnkle": (14, 0, 0)}
SKI_JOY = {**SKI, "RightShoulder": (20, 0, 120), "RightElbow": (0, 0, 40), "Waist": (-8, 0, 0)}
WALK_A = {"LeftShoulder": (-22, 0, -4), "RightShoulder": (22, 0, 4), "LeftElbow": (15, 0, 0), "RightElbow": (25, 0, 0),
          "LeftHip": (22, 0, 0), "RightHip": (-18, 0, 0), "LeftKnee": (-8, 0, 0), "RightKnee": (-22, 0, 0), "RightAnkle": (10, 0, 0)}
WALK_B = {"LeftShoulder": (22, 0, -4), "RightShoulder": (-22, 0, 4), "LeftElbow": (25, 0, 0), "RightElbow": (15, 0, 0),
          "LeftHip": (-18, 0, 0), "RightHip": (22, 0, 0), "LeftKnee": (-22, 0, 0), "RightKnee": (-8, 0, 0), "LeftAnkle": (10, 0, 0)}
STAND = {"LeftShoulder": (0, 0, -6), "RightShoulder": (0, 0, 6)}
WAVE = {"RightShoulder": (-10, 0, 115), "RightElbow": (0, 0, 55), "LeftShoulder": (6, 0, -6), "Neck": (4, 6, 0)}
SIT = {"LeftHip": (90, 0, -4), "RightHip": (90, 0, 4), "LeftKnee": (-85, 0, 0), "RightKnee": (-85, 0, 0),
       "LeftShoulder": (30, 0, -4), "RightShoulder": (30, 0, 4), "LeftElbow": (30, 0, 0), "RightElbow": (30, 0, 0)}
JACKETS = ["C8282E", "2F6FD6", "E8772E", "F2C230", "2FA84F", "7A3FB0", "F2F2EE", "1B2A4E", "D6407A", "19A3A3"]
SCARVES = ["C8282E", "F2F2EE", "F2C230", "2F6FD6", "2FA84F", "E8772E"]
SKIS = ["F2F2EE", "C8282E", "1A1A1A", "2F6FD6", "F2C230"]


def look(rng):
    j = rng.choice(JACKETS)
    s = rng.choice([c for c in SCARVES if c != j])
    return {"jacket": j, "scarf": s, "pants": rng.choice(["2B2D33", "1B2A4E", "3A3A40", "4A3A2A"]),
            "skin": rng.choice(["F2C9A0", "E8B894", "C68B62", "8D5A3B", "F5D5B8"]),
            "hair": rng.choice(["4A2E1E", "1E1A18", "8A5A34", "D9B26A", "5B3A29"])}


# ============================================================================================ elements de station
LAMP = "assets/models/heritage_cine/oldstreetlamp.fbx"
PULLEY = "assets/models/heritage_cine/pulley_new.fbx"


def chair_line(p0, p1, h0, h1, n_pylons, n_chairs, rng, riders=True, iron=None):
    """Telesiege du kit (pylone A, siege A) entre p0 et p1 (x, y) au sol h0/h1 : cables, sieges avec passagers."""
    a, b = Vector((*p0, h0)), Vector((*p1, h1))
    d = (b - a)
    yaw = math.degrees(math.atan2(d.y, d.x)) - 90
    side = Vector((-d.y, d.x, 0)).normalized()
    cab = rmat("2A2D33", 0.4)
    tops = []
    for i in range(n_pylons):
        t = (i + 0.5) / n_pylons
        p = a + d * t
        put("assets/models/kit_chair/pylon_a.fbx", p, yaw)
        tops.append(p + Vector((0, 0, 5.25)))
    pts = [a + Vector((0, 0, 4.0))] + tops + [b + Vector((0, 0, 4.0))]
    for s in (-1, 1):
        for q0, q1 in zip(pts[:-1], pts[1:]):
            rod(q0 + side * s * 1.45, q1 + side * s * 1.45, 0.025, cab)
    for i in range(n_chairs):
        t = (i + 0.5) / n_chairs
        s = 1 if i % 2 == 0 else -1
        seg = min(int(t * (len(pts) - 1)), len(pts) - 2)
        u = t * (len(pts) - 1) - seg
        c = pts[seg].lerp(pts[seg + 1], u) + side * s * 1.45 - Vector((0, 0, 2.48))
        put("assets/models/kit_chair/seat_a.fbx", c, yaw + (0 if s > 0 else 180))
        if riders:
            fwd = Vector((math.cos(R(yaw + 90 + (0 if s > 0 else 180))), math.sin(R(yaw + 90 + (0 if s > 0 else 180))), 0))
            lat = Vector((-fwd.y, fwd.x, 0))
            for k in range(rng.choice([1, 2, 2, 3])):
                off = (k - 1) * 0.55 + rng.uniform(-0.05, 0.05)
                visitor(c + lat * off + fwd * 0.05 + Vector((0, 0, 0.35)), yaw + (0 if s > 0 else 180), look(rng), SIT,
                        skis=rng.choice(SKIS))


# ============================================================================================ plans
def shot_iconA():
    """Icone A : le teleski de Steve restaure, sous la neige, a l'heure bleue ; la lanterne allumee, la grande poulie rouge."""
    sc = new_scene((512, 512), 96)
    sky([(-1, "1E2C55"), (0.0, "E7A47C"), (0.045, "7E8AB8"), (0.25, "2E4A8C"), (1, "101A36")], 0.55, stars=260)
    sun((82, 0, 200), "FFC28A", 0.55, 3)
    sun((35, 0, 60), "8FAEF0", 0.95, 8)
    h = lambda x, y: (0.0 if y > -6 else 0.16 * (y + 6) ** 2 / 20 if y > -16 else 0.16 * (-y - 11)) * 1.0 + bumps(4, 0.18)(x, y)
    terrain(h, -60, 60, -170, 30, 1.5)
    put(PULLEY, (0, 0, 0), 0, 1.0)
    # ligne du teleski vers l'amont (-Y) : pylones du teleski, cable, perches repliees
    cab = rmat("1C1C1E", 0.4)
    drops = [Vector((-1.16, -1.26, 1.1)), Vector((1.16, -1.26, 1.1))]
    pyl = []
    for k, yy in enumerate((-28.0, -56.0, -84.0, -112.0)):
        g = h(0, yy)
        put("assets/models/lift/lift_pylon.fbx", (0, yy, g), 0, 0.72)
        pyl.append(g + 6.09 * 0.72 - 0.15)
    for s, dp in zip((-1, 1), drops):
        q = dp
        for k, yy in enumerate((-28.0, -56.0, -84.0, -112.0)):
            nq = Vector((s * 1.16, yy, pyl[k]))
            rod(q, nq, 0.02, cab)
            q = nq
    for k, (yy, s) in enumerate([(-12, 1), (-20, -1), (-38, 1), (-46, -1), (-66, 1), (-74, -1), (-94, 1), (-102, -1)]):
        seg = 0 if yy > -28 else int((-yy - 28) // 28) + 1
        y0 = 0 if seg == 0 else -28 * seg
        z0 = 1.1 if seg == 0 else pyl[seg - 1]
        z1 = pyl[seg] if seg < len(pyl) else pyl[-1]
        y1 = -28 * (seg + 1)
        z = z0 + (z1 - z0) * (yy - y0) / (y1 - y0) if seg < 4 else z1
        put("assets/models/lift/lift_tbar_retracted.fbx", (s * 1.16, yy, z - 1.75), 0, 0.75)
    put(LAMP, (-1.45, -0.35, 0), 25, 0.75)
    point((-1.45, -0.35, 0.75 * 4.47), "FFB65C", 260, 0.05)
    point((-1.2, -0.2, 2.0), "FFB65C", 35, 0.3)
    put(LAMP, (-2.4, -30, h(-2.4, -30)), 0, 0.62)
    point((-2.4, -30, h(-2.4, -30) + 2.77), "FFB65C", 40, 0.08)
    put(LAMP, (-2.4, -58, h(-2.4, -58)), 0, 0.62)
    point((-2.4, -58, h(-2.4, -58) + 2.77), "FFB65C", 40, 0.08)
    rng = random.Random(11)
    forest(rng, 160, (-60, 60), (-165, 20), h, avoid=lambda x, y: abs(x) < 9 or (abs(x) < 14 and y > -10))
    peaks([("peak_b", -120, -900, -10, 1.3, 20), ("peak_a", 380, -1250, -10, 1.6, 0), ("far_range_a", -500, -1500, -10, 1.8, 0)])
    glow_mats(glass=2.5, light=14.0, glassdark=1.2)
    cam = camera((1.55, 2.75, 2.2), (-0.75, -3.2, 1.6), lens=24)
    snowfall(cam, 700, 1.4, 30, 0.008, seed=3, emit=0.35)
    compositor(bloom=0.8, threshold=0.9, mist=("4A5C8E", 25, 500, 0.7), vignette=0.35)
    render(os.path.join(OUT, "icone_A.png"))


def shot_iconB():
    """Icone B : Steve (R15 v2, sa tenue de la cinematique) salue devant sa station restauree, fin d'apres-midi doree."""
    sc = new_scene((512, 512), 96)
    sky([(-1, "8FA6CC"), (0.0, "F6D2A8"), (0.05, "A9C6EC"), (0.22, "5F8FD6"), (1, "2F5FAF")], 0.9)
    sun((76, 0, 128), "FFC07E", 4.0, 2.5)
    h = lambda x, y: (0.0 if y > -10 else 0.12 * (-y - 10)) + bumps(8, 0.12)(x, y)
    terrain(h, -60, 60, -160, 20, 1.5)
    steve((0, 0, 0), -16, WAVE, old=True)
    put("assets/models/heritage_cine/lever_cabin_new.fbx", (-3.3, -5.6, h(-3.3, -5.6)), 32, 1.0)
    point((-3.3 + 0.6, -5.6 + 1.6, 2.3), "FFB65C", 40, 0.1)
    put(PULLEY, (2.8, -7.5, 0), 20, 1.0)
    for k, yy in enumerate((-30.0, -58.0, -86.0)):
        put("assets/models/lift/lift_pylon.fbx", (2.8, yy, h(2.8, yy)), 0, 0.72)
    put(LAMP, (1.2, -5.0, 0), 0, 0.7)
    point((1.2, -5.0, 3.1), "FFB65C", 30, 0.05)
    put(LAMP, (-5.5, -14.0, h(-5.5, -14)), 0, 0.7)
    put("assets/models/heritage_cine/bench_old.fbx", (-4.6, -3.2, 0), 160, 1.0)
    rng = random.Random(5)
    forest(rng, 140, (-60, 60), (-155, 10), h, avoid=lambda x, y: (abs(x) < 9 and y > -22) or (abs(x - 2.8) < 5))
    peaks([("peak_c", -200, -800, -10, 1.4, 10), ("peak_a", 300, -1100, -10, 1.6, 0), ("far_range_b", 0, -1500, -10, 2.0, 0)])
    glow_mats(glass=1.6, light=10.0, glassdark=0.8)
    cam = camera((0.62, 1.85, 1.52), (0.08, 0, 1.5), lens=54, dof=(None, 1.6))
    snowfall(cam, 260, 1.2, 20, 0.006, seed=9, emit=0.2)
    compositor(bloom=0.5, threshold=1.2, mist=("C9D6EA", 40, 900, 0.35), vignette=0.25)
    render(os.path.join(OUT, "icone_B.png"))


def aurora(center, width, base, height, hexc="3FE0A0", strength=3.0, seed=2, waves=3):
    """Aurore boreale (Art Bible §12 : rare la nuit) : ruban ondule, emission additive degradee vers le haut."""
    rng = random.Random(seed)
    n = 80
    ph = [rng.uniform(0, 6.28) for _ in range(3)]
    verts, faces = [], []
    for i in range(n + 1):
        t = i / n
        x = center[0] + (t - 0.5) * width
        y = center[1] + 60 * math.sin(t * waves * 3.1 + ph[0]) + 25 * math.sin(t * 11 + ph[1])
        z0 = base + 30 * math.sin(t * 5 + ph[2])
        verts += [(x, y, z0), (x, y + 20, z0 + height)]
        if i:
            k = 2 * i
            faces.append((k - 2, k, k + 1, k - 1))
    me = bpy.data.meshes.new("Aurora")
    me.from_pydata(verts, [], faces)
    me.uv_layers.new(name="UV")
    for poly in me.polygons:
        for li in poly.loop_indices:
            vi = me.loops[li].vertex_index
            me.uv_layers[0].data[li].uv = ((vi // 2) / n, vi % 2)
    m = bpy.data.materials.new("M_Aurora")
    m.use_nodes = True
    nt = m.node_tree
    for nd in list(nt.nodes):
        if nd.type != "OUTPUT_MATERIAL":
            nt.nodes.remove(nd)
    outn = next(nd for nd in nt.nodes if nd.type == "OUTPUT_MATERIAL")
    uv = nt.nodes.new("ShaderNodeUVMap")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(uv.outputs["UV"], sep.inputs[0])
    ramp = nt.nodes.new("ShaderNodeValToRGB")          # vertical : pied net et lumineux, sommet qui s'efface
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (0, 0, 0, 1)
    ramp.color_ramp.elements[1].position = 1.0
    ramp.color_ramp.elements[1].color = (0, 0, 0, 1)
    e1 = ramp.color_ramp.elements.new(0.08)
    e1.color = (1, 1, 1, 1)
    nt.links.new(sep.outputs["Y"], ramp.inputs["Fac"])
    nz = nt.nodes.new("ShaderNodeTexNoise")            # rideaux verticaux le long du ruban
    nz.inputs["Scale"].default_value = 30.0
    nz.inputs["Detail"].default_value = 2.0
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (1.0, 0.03, 1.0)
    nt.links.new(uv.outputs["UV"], mp.inputs["Vector"])
    nt.links.new(mp.outputs["Vector"], nz.inputs["Vector"])
    mul = nt.nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    nt.links.new(ramp.outputs["Color"], mul.inputs[0])
    nt.links.new(nz.outputs["Fac"], mul.inputs[1])
    mul2 = nt.nodes.new("ShaderNodeMath")
    mul2.operation = "MULTIPLY"
    nt.links.new(mul.outputs[0], mul2.inputs[0])
    mul2.inputs[1].default_value = strength
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*K.hex_rgb(hexc), 1)
    nt.links.new(mul2.outputs[0], em.inputs["Strength"])
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    add = nt.nodes.new("ShaderNodeAddShader")
    nt.links.new(tr.outputs[0], add.inputs[0])
    nt.links.new(em.outputs[0], add.inputs[1])
    nt.links.new(add.outputs[0], outn.inputs["Surface"])
    try:
        m.surface_render_method = "BLENDED"
    except Exception:
        pass
    me.materials.append(m)
    ob = bpy.data.objects.new("Aurora", me)
    ob.visible_shadow = False
    SC.collection.objects.link(ob)
    return ob


def warm(x, y, z, e=120, r=0.6):
    point((x, y, z), "FFA24A", e, r)


def shot_iconC():
    """Icone C : la station de nuit, fenetres ambre, lampadaires, aurore boreale rare au-dessus des sommets."""
    sc = new_scene((512, 512), 96)
    sky([(-1, "0E1630"), (0.0, "34497A"), (0.06, "22335F"), (0.3, "142044"), (1, "0A1026")], 0.7, stars=320)
    sun((48, 0, 30), "9FB4E8", 0.85, 1.0)
    h = lambda x, y: (0.0 if y > -12 else 0.08 * (y + 12) ** 2 / 10 if y > -22 else 0.16 * (-y - 17)) + bumps(2, 0.15)(x, y)
    terrain(h, -90, 90, -260, 60, 2.0)
    put("assets/models/kit_village/house_c.fbx", (0, 0, 0), 0)
    warm(-1.0, 5.0, 2.0, 160)
    warm(1.5, 4.0, 5.5, 90)
    put("assets/models/kit_village/house_a.fbx", (-12.0, -5.0, 0), 12)
    warm(-12.0, 0.0, 2.5, 120)
    put("assets/models/kit_village/house_b.fbx", (11.5, -4.0, 0), -14)
    warm(11.5, 0.5, 2.0, 120)
    put("assets/models/village/lodge.fbx", (-3.5, -18.0, h(-3.5, -18)), 8)
    warm(-3.5, -14.5, h(-3.5, -18) + 2.5, 120)
    put("assets/models/v1/hotel_3.fbx", (12.0, -24.0, h(12, -24)), -10)
    warm(12.5, -19.0, h(12, -24) + 4, 260, 1.5)
    put("assets/models/kit_chair/stationbottom_a.fbx", (-16.0, -26.0, h(-16, -26)), 0)
    warm(-16.0, -23.0, h(-16, -26) + 3, 100)
    for x, y in ((-3.6, 7.5), (3.6, 7.5), (-7.5, 2.5), (7.2, 3.0), (-1.8, -9.5), (5.0, -12.5)):
        put("assets/models/kit_village/lamp_street.fbx", (x, y, h(x, y)), 0)
        point((x, y, h(x, y) + 3.1), "FFB65C", 45, 0.05)
    rng = random.Random(21)
    chair_line((-16.0, -30.0), (-40.0, -200.0), h(-16, -30), h(-40, -200), 5, 8, rng, riders=False)
    forest(rng, 260, (-90, 90), (-250, 50), h, avoid=lambda x, y: (abs(x) < 22 and -32 < y < 14) or (abs(x + 28 - (y + 30) * 0.14) < 7 and y < -20))
    peaks([("peak_b", -260, -900, -10, 1.5, 20), ("peak_a", 220, -1150, -10, 1.8, 0), ("peak_d", 700, -900, -10, 1.3, 40),
           ("far_range_a", -650, -1400, -10, 2.0, 0)])
    if not NO_AURORA:
        aurora((-150, -1900, 0), 4200, 640, 900, hexc="22D98A", strength=2.1, waves=4)
    glow_mats(glass=4.0, light=12.0, glassdark=0.0)
    cam = camera((6.5, 19.5, 6.8), (0.0, -6.0, 6.2), lens=28)
    snowfall(cam, 500, 2.0, 40, 0.011, seed=4, emit=0.25)
    compositor(bloom=0.9, threshold=0.8, mist=("1E2C55", 60, 1200, 0.65), vignette=0.35)
    render(os.path.join(OUT, "icone_C_variante_sans_aurore.png" if NO_AURORA else "icone_C.png"))


def ski_track(x, y, hfun, length=14.0, amp=0.9, period=7.0, phase=0.0, hexc="D3DEEE"):
    """Trace de ski (ruban fin) qui remonte la pente depuis le skieur en (x, y) : le monde garde la marque des visiteurs."""
    n = int(length / 0.4)
    verts, faces = [], []
    for i in range(n + 1):
        t = i * 0.4
        cx = x + amp * math.sin(t / period * 2 * math.pi + phase) * min(1.0, t / 2.0)
        cy = y - t
        for s_ in (-0.06, 0.06):
            verts.append((cx + s_, cy, hfun(cx + s_, cy) + 0.015))
        if i:
            k = 2 * i
            faces.append((k - 2, k - 1, k + 1, k))
    me = bpy.data.meshes.new("Track")
    me.from_pydata(verts, [], faces)
    me.materials.append(rmat(hexc, 0.9))
    o = bpy.data.objects.new("Track", me)
    o.visible_shadow = False
    SC.collection.objects.link(o)


def spray(x, y, z, rng, n=26, r=0.6):
    """Gerbe de neige soulevee derriere un skieur (particules figees)."""
    m = rmat("FFFFFF", 0.6)
    for _ in range(n):
        d = Vector((rng.gauss(0, r * 0.5), rng.uniform(0, r * 1.6), abs(rng.gauss(0, r * 0.6))))
        o = box((x + d.x, y - 0.4 - d.y, z + 0.05 + d.z), (0.06, 0.06, 0.06), m, rot=(rng.random(), rng.random(), rng.random()),
                name="Spray", bevel=0.02)
        o.visible_shadow = False


def piste_poles(pts, hfun, hexc):
    m = rmat(hexc, 0.4)
    for x, y in pts:
        z = hfun(x, y)
        rod((x, y, z - 0.2), (x, y, z + 1.5), 0.03, m, name="Jalon")


def shot_mini2():
    """Miniature 2 : la foule de skieurs et les remontees, apres-midi dore ; chaque visiteur est un R15 aux couleurs du jeu."""
    sc = new_scene((1920, 1080), 64)
    sky([(-1, "8FA6CC"), (0.0, "F4CFA2"), (0.05, "B5CCEB"), (0.25, "6E9BDA"), (1, "3A6AB8")], 0.9)
    sun((74, 0, 128), "FFC07E", 4.6, 2.0)
    h = lambda x, y: (0.0 if y > -4 else 0.2 * (y + 4) ** 2 / 16 if y > -12 else 0.2 * (-y - 8)) + bumps(6, 0.2, 12)(x, y)
    terrain(h, -110, 110, -320, 40, 2.0)
    rng = random.Random(42)
    # remontees : telesiege a gauche (gare aval du kit) et sa ligne qui monte vers les sommets
    put("assets/models/kit_chair/stationbottom_a.fbx", (-17.0, -6.0, h(-17, -6)), 0)
    chair_line((-17.0, -10.0), (-30.0, -260.0), h(-17, -10), h(-30, -260), 6, 22, rng, riders=True)
    put("assets/models/kit_chair/stationtop_a.fbx", (-30.0, -262.0, h(-30, -262)), 0)
    # village au pied des pistes (droite)
    put("assets/models/village/cafe.fbx", (17.0, 4.0, 0), -32)
    put("assets/models/village/shop.fbx", (24.0, -6.0, 0), -55)
    put("assets/models/kit_village/house_c.fbx", (27.0, 9.0, 0), -40)
    for x, y in ((11.0, 6.0), (13.0, -3.0)):
        put("assets/models/kit_village/lamp_street.fbx", (x, y, 0), 0)
    # piste bleue balisee et foule de skieurs qui descend vers la camera
    piste_poles([(-8.5 - 0.02 * y, y) for y in range(-10, -200, -14)], h, "2F6FD6")
    piste_poles([(14.0 + 0.03 * y, y) for y in range(-14, -200, -14)], h, "2F6FD6")
    slope = math.degrees(math.atan(0.2))
    spots = []
    while len(spots) < 46:
        y = -rng.uniform(4, 120) ** 1.0
        x = rng.uniform(-6, 12) + 0.01 * y
        if all(math.hypot(x - a, (y - b) * 0.8) > 2.2 for a, b in spots):
            spots.append((x, y))
    spots += [(-1.5, 6.5), (3.2, 3.0), (-4.5, 1.0), (4.6, -2.5)]           # premier plan : des skieurs proches
    for i, (x, y) in enumerate(spots):
        flat = y > -4
        pose = rng.choice([SKI, SKI, SKI, SKI_JOY]) if y < 4 else SKI_JOY
        rz = rng.uniform(-25, 25)
        visitor((x, y, h(x, y) - 0.03), rz, look(rng), pose, skis=rng.choice(SKIS), poles=pose is SKI,
                tilt=(0 if flat else -slope * 0.9, -rz * 0.3))
        if i % 2 == 0 or y > -30:
            ski_track(x, y - 0.8, h, length=rng.uniform(10, 26), phase=rng.uniform(0, 6))
        if y > -40 and rng.random() < 0.6:
            spray(x, y, h(x, y), rng)
    # file d'attente devant la gare aval
    for k in range(9):
        x, y = -12.5 + (k % 3) * 1.1, 1.0 - (k // 3) * 1.3 + rng.uniform(-0.2, 0.2)
        visitor((x, y, h(x, y)), 180 + rng.uniform(-15, 15), look(rng), STAND, skis=rng.choice(SKIS))
    forest(rng, 340, (-110, 110), (-310, 30), h, avoid=lambda x, y: (-24 < x + 0.06 * y < 20) or (x > 8 and y > -20))
    peaks([("peak_c", -420, -1700, -10, 1.5, 10), ("peak_a", 150, -2000, -10, 1.9, 0), ("peak_e", 800, -1700, -10, 1.4, 30),
           ("far_range_b", -1100, -2200, -10, 2.2, 0)])
    glow_mats(glass=1.2, light=8.0)
    cam = camera((3.0, 19.0, 3.4), (-3.5, -30.0, 6.2), lens=36)
    compositor(bloom=0.4, threshold=1.3, mist=("C9D6EA", 80, 2000, 0.6), vignette=0.22)
    render(os.path.join(OUT, "miniature_2.png"))


def text_obj(body, loc, size, hexc, emit=0.0, extrude=0.02, face=None, outline=None, align="CENTER"):
    """Texte 3D (police par defaut de Blender) tourne vers la camera ; outline = (hex, epaisseur m) en contour sombre."""
    cu = bpy.data.curves.new("Txt", "FONT")
    cu.body = body
    cu.size = size
    cu.extrude = extrude
    cu.align_x = align
    cu.align_y = "CENTER"
    if outline:
        cu.offset = 0.0
    ob = bpy.data.objects.new("Txt", cu)
    ob.data.materials.append(simple_mat("M_Txt_" + hexc, hexc, 0.5, emit=emit))
    SC.collection.objects.link(ob)
    ob.location = loc
    ang = math.atan2(face[0] - loc[0], -(face[1] - loc[1])) if face else 0.0
    ob.rotation_euler = (R(90), 0, ang)
    ob.visible_shadow = False
    res = [ob]
    if outline:
        cu2 = cu.copy()
        cu2.offset = outline[1]
        cu2.extrude = extrude * 0.5
        o2 = bpy.data.objects.new("TxtOutline", cu2)
        o2.data.materials.clear()
        o2.data.materials.append(simple_mat("M_TxtOut_" + outline[0], outline[0], 0.6))
        SC.collection.objects.link(o2)
        back = Vector((math.sin(ang), -math.cos(ang), 0)) * -0.03
        o2.location = Vector(loc) + back
        o2.rotation_euler = ob.rotation_euler
        o2.visible_shadow = False
        res.append(o2)
    return res


def gain(loc, amount, cam_loc, scale=1.0):
    """Gain d'argent comme dans le jeu : billet vert (DEC-081) et montant en vert (DEC-112), vrais prix de Config.Economy."""
    ang = math.atan2(cam_loc[0] - loc[0], -(cam_loc[1] - loc[1]))
    Rz = Matrix.Rotation(ang, 4, "Z")
    side = (Rz @ Vector((1, 0, 0)))
    toward = (Rz @ Vector((0, -1, 0)))
    bill_c = Vector(loc) - side * 0.75 * scale
    rot = (0, 0, ang)
    box(bill_c, (0.95 * scale, 0.03 * scale, 0.5 * scale), simple_mat("M_Bill", "2E9E4F", 0.5, emit=0.6), rot=rot, name="Bill",
        bevel=0.04 * scale).visible_shadow = False
    box(bill_c + toward * 0.018 * scale, (0.78 * scale, 0.01 * scale, 0.36 * scale), simple_mat("M_BillIn", "6FD48C", 0.5, emit=0.7),
        rot=rot, name="Bill", bevel=0.02 * scale).visible_shadow = False
    box(bill_c + toward * 0.026 * scale, (0.2 * scale, 0.01 * scale, 0.2 * scale), simple_mat("M_BillC", "1F7A3A", 0.5, emit=0.5),
        rot=rot, name="Bill", bevel=0.09 * scale).visible_shadow = False
    text_obj(amount, Vector(loc) + side * 0.35 * scale, 0.62 * scale, "3FE070", emit=2.2, extrude=0.03 * scale, face=cam_loc,
             outline=("0E3B1D", 0.05 * scale), align="LEFT")


def shot_mini3():
    """Miniature 3 : l'argent qui rentre, honnetement : les visiteurs paient forfait, location et cafe aux vrais prix du jeu."""
    sc = new_scene((1920, 1080), 64)
    sky([(-1, "8FA6CC"), (0.0, "FFC48A"), (0.06, "F0C9A8"), (0.2, "8EAEDD"), (1, "3F6AB2")], 0.9)
    sun((80, 0, 112), "FFB26A", 4.4, 2.0)
    h = lambda x, y: (0.0 if y > -30 else 0.2 * (-y - 30)) + bumps(12, 0.1, 10)(x, y)
    terrain(h, -110, 110, -300, 60, 2.0)
    rng = random.Random(7)
    cam_loc = Vector((2.0, 24.0, 4.2))
    # rue du village (dallage de neige tassee) : cafe a gauche, location et boutique a droite, telesiege au fond
    put("assets/models/village/cafe.fbx", (-10.0, -2.0, 0), -70)
    put("assets/models/buildings/rental_l2_v2.fbx", (11.0, 0.0, 0), 75)
    put("assets/models/village/shop.fbx", (11.5, 12.0, 0), 88)
    put("assets/models/kit_village/house_a.fbx", (-11.0, 12.0, 0), -85)
    put("assets/models/kit_chair/stationbottom_a.fbx", (0.0, -20.0, 0), 0)
    chair_line((0.0, -24.0), (-12.0, -240.0), 0.0, h(-12, -240), 6, 20, rng, riders=True)
    put("assets/models/v1/hotel_3.fbx", (-16.0, -26.0, 0), -20)
    put("assets/models/village/lodge.fbx", (17.0, -22.0, 0), 20)
    for x, y in ((-4.5, 14.0), (4.5, 6.0), (-4.5, 0.0), (4.5, -9.0), (-4.5, -12.0)):
        put("assets/models/kit_village/lamp_street.fbx", (x, y, 0), 0)
        point((x, y, 3.1), "FFB65C", 30, 0.05)
    # visiteurs qui marchent, skis a la main ou non, et file a la gare
    for k in range(26):
        x, y = rng.uniform(-3.2, 3.4), rng.uniform(-14, 16)
        rz = rng.choice([0, 180]) + rng.uniform(-30, 30)
        visitor((x, y, 0), rz, look(rng), rng.choice([WALK_A, WALK_B, STAND]))
    for k in range(10):
        x, y = -1.6 + (k % 3) * 1.1, -14.5 + (k // 3) * 1.2
        visitor((x, y, 0), 180 + rng.uniform(-12, 12), look(rng), STAND, skis=rng.choice(SKIS))
    for k in range(5):
        x, y = -6.5 + rng.uniform(-1.5, 1.5), -1.0 + rng.uniform(-3, 3)
        visitor((x, y, 0), rng.uniform(0, 360), look(rng), STAND)
    forest(rng, 300, (-110, 110), (-290, 50), h, avoid=lambda x, y: (abs(x) < 26 and y > -40) or abs(x + 0.05 * y) < 9)
    peaks([("peak_c", -420, -1500, -10, 1.5, 10), ("peak_a", 150, -1800, -10, 1.8, 0), ("peak_e", 800, -1500, -10, 1.4, 30)])
    # gains (vrais prix de Config.Economy.Prices : forfait 5 €, location 3 €, cafe 2,50 € au niveau 2)
    gain((1.6, -19.0, 8.0), "+5 €", cam_loc, 3.0)          # forfait, au-dessus de la gare du telesiege
    gain((9.0, 0.5, 7.0), "+3 €", cam_loc, 2.0)            # location de skis
    gain((-4.8, 4.0, 6.0), "+2,50 €", cam_loc, 1.5)        # cafe (niveau 2)
    gain((0.4, -12.5, 3.4), "+5 €", cam_loc, 1.3)         # un visiteur de la file qui passe la barriere
    glow_mats(glass=1.6, light=9.0)
    cam = camera(tuple(cam_loc), (-0.5, -12.0, 4.0), lens=30)
    compositor(bloom=0.55, threshold=1.0, mist=("E9C9B0", 80, 1600, 0.6), vignette=0.25)
    render(os.path.join(OUT, "miniature_3.png"))


def mini1_half(state):
    """Meme cadrage, deux etats : 'before' = vestiges de la station de Steve (froid, vide) ; 'after' = la station qui a grandi."""
    before = state == "before"
    sc = new_scene((1920, 1080), 64)
    if before:
        sky([(-1, "6E7890"), (0.0, "AEB8C9"), (0.2, "8796B0"), (1, "56647E")], 0.9)
        sun((62, 0, 140), "D6E0F0", 1.6, 10)
    else:
        sky([(-1, "8FA6CC"), (0.0, "FFC48A"), (0.06, "F2C6A6"), (0.22, "86A9DC"), (1, "3866B2")], 0.9)
        sun((79, 0, 118), "FFB874", 4.6, 2.0)
    h = lambda x, y: (0.0 if y > -18 else 0.18 * (y + 18) ** 2 / 20 if y > -28 else 0.18 * (-y - 23)) + bumps(15, 0.15, 10)(x, y)
    terrain(h, -120, 120, -320, 60, 2.0)
    rng = random.Random(3)
    cam_loc = (3.0, 19.0, 5.0)
    if before:
        put("assets/models/heritage/oldstation.fbx", (0.0, -4.0, 0), 55)
        put("assets/models/heritage_cine/pulley_rusty.fbx", (-7.5, -10.0, 0), 15)
        put("assets/models/heritage_cine/lever_rusty.fbx", (5.5, 2.0, 0), -20)
        put(LAMP, (-4.0, 6.0, 0), 0, 0.62)
        o = put(LAMP, (4.5, 9.0, 0), 0, 0.62)
        for ob in o:
            ob.matrix_world = Matrix.Translation((4.5, 9.0, 0)) @ Matrix.Rotation(R(-14), 4, "Y") @ Matrix.Translation((-4.5, -9.0, 0)) @ ob.matrix_world
        for k, yy in enumerate((-40.0, -75.0)):
            put("assets/models/lift/lift_pylon.fbx", (-7.5, yy, h(-7.5, yy)), 8, 0.72)
        forest(rng, 200, (-120, 120), (-310, 50), h, avoid=lambda x, y: abs(x) < 30 and y > -60, files=("fir_snow_a", "fir_snow_b"))
        glow_mats(glass=0.0, light=0.0)
    else:
        put("assets/models/village/lodge.fbx", (0.0, -4.0, 0), -8)
        put(PULLEY, (-7.5, -10.0, 0), 15)
        put("assets/models/heritage_cine/lever_cabin_new.fbx", (5.5, 2.0, 0), -20)
        put("assets/models/v1/hotel_3.fbx", (16.0, -16.0, 0), -25)
        put("assets/models/kit_village/house_c.fbx", (-17.0, -2.0, 0), 20)
        put("assets/models/kit_village/house_a.fbx", (17.0, 6.0, 0), -40)
        put("assets/models/village/cafe.fbx", (-15.0, 12.0, 0), 35)
        put("assets/models/kit_chair/stationbottom_a.fbx", (-24.0, -22.0, h(-24, -22)), 10)
        chair_line((-24.0, -26.0), (-60.0, -280.0), h(-24, -26), h(-60, -280), 6, 22, rng, riders=True)
        for k, yy in enumerate((-40.0, -75.0, -110.0)):
            put("assets/models/lift/lift_pylon.fbx", (-7.5 - 0.1 * (yy + 10), yy, h(-7.5, yy)), 8, 0.72)
        for x, y in ((-4.0, 6.0), (4.5, 9.0), (-9.0, 2.0), (9.5, -4.0), (-3.0, 16.0), (6.5, 18.0)):
            put("assets/models/kit_village/lamp_street.fbx", (x, y, 0), 0)
            point((x, y, 3.1), "FFB65C", 30, 0.05)
        for k in range(34):
            x, y = rng.uniform(-12, 12), rng.uniform(-8, 20)
            if abs(x) < 5 and -9 < y < 1:
                continue
            visitor((x, y, h(x, y)), rng.uniform(0, 360), look(rng), rng.choice([WALK_A, WALK_B, STAND, WAVE]),
                    skis=rng.choice([None, None] + SKIS))
        slope = math.degrees(math.atan(0.18))
        for k in range(22):
            x, y = rng.uniform(-30, 25), rng.uniform(-40, -120)
            rz = rng.uniform(-25, 25)
            visitor((x, y, h(x, y)), rz, look(rng), rng.choice([SKI, SKI_JOY]), skis=rng.choice(SKIS), tilt=(-slope * 0.9, -rz * 0.3))
            ski_track(x, y - 0.8, h, length=rng.uniform(12, 30), phase=rng.uniform(0, 6))
        forest(rng, 220, (-120, 120), (-310, 50), h, avoid=lambda x, y: (abs(x) < 30 and y > -60) or abs(x + 24 + (y + 26) * 0.14) < 8)
        glow_mats(glass=2.0, light=10.0)
        for x, y, z in ((0.0, -1.0, 2.5), (16.0, -12.0, 4.0), (-17.0, 1.0, 2.5)):
            point((x, y, z), "FFA24A", 120, 0.8)
    peaks([("peak_c", -420, -1500, -10, 1.5, 10), ("peak_a", 150, -1800, -10, 1.8, 0), ("peak_e", 800, -1500, -10, 1.4, 30)])
    cam = camera(cam_loc, (0.0, -10.0, 3.2), lens=30)
    cam.data.shift_x = 0.28 if before else -0.21        # meme lieu : a gauche dans l'avant, a droite dans l'apres
    if before:
        snowfall(cam, 700, 1.5, 45, 0.009, seed=8, emit=0.1)
        compositor(bloom=0.0, mist=("A9B3C6", 30, 600, 0.55), vignette=0.35)
    else:
        compositor(bloom=0.55, threshold=1.0, mist=("E9C9B0", 80, 1600, 0.6), vignette=0.2)
    path = os.path.join(TMP, f"mini1_{state}.png")
    render(path)
    return path


def srgb(hx):
    return (int(hx[0:2], 16) / 255, int(hx[2:4], 16) / 255, int(hx[4:6], 16) / 255, 1.0)


def load_px(path):
    import numpy as np
    im = bpy.data.images.load(path)
    w, h = im.size
    a = np.empty(w * h * 4, dtype=np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return a.reshape(h, w, 4), w, h


def save_px(arr, path, fmt="PNG", quality=90):
    import numpy as np
    h, w = arr.shape[:2]
    im = bpy.data.images.new("out", w, h, alpha=False)
    im.pixels.foreach_set(np.ascontiguousarray(arr, dtype=np.float32).ravel())
    im.filepath_raw = path
    im.file_format = fmt
    if fmt == "JPEG":
        bpy.context.scene.render.image_settings.quality = quality
    im.save()
    bpy.data.images.remove(im)
    print("VITRINE_SAVE", os.path.relpath(path, root), f"{w}x{h}", flush=True)


def shot_mini1():
    """Miniature 1 : la station qui grandit. Avant (gauche, vestiges) / apres (droite), coupure en biais et fleche."""
    import numpy as np
    pa = mini1_half("before")
    pb = mini1_half("after")
    A, w, h = load_px(pa)
    B, _, _ = load_px(pb)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    split = w * 0.46 + (yy - h / 2) * 0.22          # image Blender : y vers le haut ; la coupure penche vers la droite en haut
    out = np.where((xx < split)[..., None], A, B)
    d = xx - split
    shadow = (np.abs(d - 0.006 * w) < 0.006 * w)[..., None]
    out = np.where(shadow, out * 0.55, out)
    line = (np.abs(d) < 0.0028 * w)[..., None]
    out = np.where(line, np.array([1, 1, 1, 1], np.float32), out)
    # medaillon et fleche (vers la droite : avant -> apres)
    cx, cy, r = w * 0.46, h * 0.5, 0.052 * h * 1.0
    dist = np.hypot(xx - cx, yy - cy)
    out = np.where((dist < r * 1.18)[..., None], np.array(srgb("1B2A4E"), np.float32), out)
    out = np.where((dist < r * 1.05)[..., None], np.array([1, 1, 1, 1], np.float32), out)
    u, v = (xx - cx) / r, (yy - cy) / r
    stem = (np.abs(v) < 0.14) & (u > -0.55) & (u < 0.1)
    head = (u > 0.0) & (u < 0.55 - np.abs(v) * 0.95) & (np.abs(v) < 0.55)
    arrow = stem | head
    col = np.array(srgb("2FA84F"), np.float32)
    out = np.where(arrow[..., None], col, out)
    out[..., 3] = 1.0
    save_px(out, os.path.join(OUT, "miniature_1.png"))


def scaled_px(path, w, h):
    import numpy as np
    im = bpy.data.images.load(path)
    im.scale(w, h)
    a = np.empty(w * h * 4, dtype=np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return a.reshape(h, w, 4)


def make_planche():
    """Planche de comparaison : les 3 icones a 512 px et a 150 px (taille de la page de decouverte), les 3 miniatures reduites."""
    import numpy as np
    K.reset_scene()
    g, ic, small, mw, mh = 24, 512, 150, 512, 288
    W = 3 * ic + 4 * g
    H = g + ic + g + small + g + mh + g
    out = np.zeros((H, W, 4), np.float32)
    out[...] = srgb("1B2A4E")
    icons = [os.path.join(OUT, f"icone_{k}.png") for k in "ABC"]
    minis = [os.path.join(OUT, f"miniature_{k}.png") for k in "123"]

    def paste(arr, x, y_top):
        hh, ww = arr.shape[:2]
        y0 = H - y_top - hh                       # images Blender : origine en bas a gauche
        out[y0:y0 + hh, x:x + ww] = arr
    for i, pth in enumerate(icons):
        x = g + i * (ic + g)
        paste(scaled_px(pth, ic, ic), x, g)
        paste(scaled_px(pth, small, small), x + (ic - small) // 2, g + ic + g)
    for i, pth in enumerate(minis):
        x = g + i * (mw + g)
        paste(scaled_px(pth, mw, mh), x, g + ic + g + small + g)
    out[..., 3] = 1.0
    dst = os.path.join(root, "docs", "reports", "img", "vitrine-propositions-2026-12-10.jpg")
    save_px(out, dst, fmt="JPEG", quality=90)


SHOTS = {"mini1": shot_mini1, "mini3": shot_mini3, "iconA": shot_iconA, "iconB": shot_iconB, "iconC": shot_iconC, "mini2": shot_mini2}

if __name__ == "__main__":
    if SHOT == "planche":
        make_planche()
    else:
        SHOTS[SHOT]()
