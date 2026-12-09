# render_hud_icons.py : icones du HUD (priorite 1, retour des testeurs DEC-073 point 7). Proprietaire : art-blender-artist.
# Usage : blender --background --factory-startup --python tools/blender/render_hud_icons.py -- <racine> [Cle Cle ...]
#   sans cle : les 17 icones (dont Banknote, FreeHands, SteveSkis, 2026-12-09) + le medaillon vide + la planche de controle.
# Sorties : assets/textures/ui/icons/MET_Icon_<Cle>.png (512 x 512, RGBA, fond transparent, sans texte)
#           assets/textures/ui/icons/MET_Icon_Medallion.png (medaillon vide cuir et laiton, 512 x 512)
#           assets/textures/ui/icons/_planche.png (les 15 a 72 et 36 px : medaillon, fonds clair et sombre)
# Style « Carnet d'Emile » (DEC-076, planche assets/references/objets/101_interface-carnet-emile_CHOISIE.jpg) :
#   pictogramme dessine facon gravure a l'encre : petits objets 3D construits ici, rendus en aplats a 3 tons
#   (ombre, moyen, lumiere ; reflet brosse sur le laiton et l'acier), hachures diagonales a l'encre dans les ombres,
#   traits interieurs d'encre (limites entre pieces et aretes vives, passes ID et normales) et contour brun fonce
#   #3B2416 calcule sur la silhouette (lisible a 36 px). Teintes naturelles : cuir brun, laiton brosse, creme, sapin.
#   Le medaillon n'est pas dans l'icone (pose par l'interface). Aucune image externe, aucune police, aucun texte.
import bpy, bmesh, sys, os, math, random
import numpy as np
from mathutils import Matrix, Vector, Euler

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ROOT = os.path.abspath(argv[0] if argv else os.getcwd())
ONLY = argv[1:]
OUT = os.path.join(ROOT, "assets", "textures", "ui", "icons")
TMP = os.path.join(os.environ.get("TEMP", ROOT), "met_hud_icons")
os.makedirs(OUT, exist_ok=True)
os.makedirs(TMP, exist_ok=True)

SIZE = 512
OUTLINE_PX = 13          # contour : ~1 px a 36 px, 2 px a 72 px
INNER_PX = 2.6           # demi-largeur des traits interieurs (~5 px a 512)
FILL = 0.88              # part du cadre occupee par l'objet (le reste : contour, marge)
R = math.radians

# Couleurs (sRGB), teintes naturelles du carnet d'Emile (DEC-076) ; les cles gardent leur role d'origine.
C = {
    "Ink": "3B2416", "Night": "1B2A4E", "Snow": "F6F1E6", "Frost": "C9D6EA",
    "Lantern": "F2B45C", "Gold": "E3B54F", "GoldDeep": "9C6E2A", "Brass": "C9A04E", "BrassDeep": "8E6A2E",
    "Pine": "4F7A4A", "Red": "A8402F", "RedLight": "B84A36", "Blue": "52708F",
    "Wood": "8A5A33", "WoodLight": "B9824F", "WoodDark": "6B4528", "Paper": "F1E6CC", "Pencil": "8A7660",
    "Fir": "56744A", "Steel": "9C9F9E", "SteelLight": "C4C7C2", "Iron": "54493F", "IronDark": "3E342C",
    "Jacket": "52708F", "Skin": "E0B795", "Helmet": "F2EBDD", "Ice": "E6EDEF", "BootLeather": "8E5B34",
    "PaintFir": "4F6B45", "Flame": "FFF1C9", "Leather": "6B4128", "LeatherLight": "8A5634", "Cream": "F1E6CC",
    "Felt": "5A3A24",
    "Note": "5E8E57", "NoteDeep": "3E6A3E", "NoteLight": "9CC08A",   # billet vert (decision du createur, 2026-12-09)
}
METAL = {"Gold", "GoldDeep", "Brass", "BrassDeep", "Steel", "SteelLight", "Iron", "IronDark"}
SHADE = (0.66, 0.86, 1.04)     # tons ombre / moyen / lumiere (multiplicateurs de la couleur de base)
T_SHADOW, T_LIGHT = 0.40, 0.78  # seuils sur l'eclairement diffus (sonde : ombre ~0,23, plein soleil ~1,0)
HATCH_SCALE, HATCH_ALPHA = 28.0, 0.38  # hachures : ~8 px d'ecart a 512 px


def srgb_to_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def lin(hexs):
    h = hexs.lstrip("#")
    return tuple(srgb_to_lin(int(h[i:i + 2], 16) / 255.0) for i in (0, 2, 4))


def srgb01(hexs):
    h = hexs.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float32)


# ------------------------------------------------------------------------------------------------ scene
_MATS = {}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _MATS.clear()
    sc = bpy.context.scene
    try:
        sc.render.engine = "BLENDER_EEVEE"
    except TypeError as e:
        print("ENGINE", e)
        sc.render.engine = "BLENDER_EEVEE_NEXT"
    try:
        sc.eevee.taa_render_samples = 64
    except Exception:
        pass
    sc.render.resolution_x = sc.render.resolution_y = SIZE
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    try:
        sc.view_settings.view_transform = "Standard"
        sc.view_settings.look = "None"
    except Exception:
        pass
    world = bpy.data.worlds.new("MET_IconWorld")
    sc.world = world
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (1.0, 1.0, 1.0, 1.0)
    bg.inputs["Strength"].default_value = 0.3
    sun_d = bpy.data.lights.new("Sun", "SUN")
    sun_d.energy = 3.0
    sun_d.angle = R(6)
    sun = bpy.data.objects.new("Sun", sun_d)
    L = Vector((-1.0, -1.25, 1.35))
    sun.rotation_euler = (-L).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(sun)
    root = bpy.data.objects.new("Root", None)
    sc.collection.objects.link(root)
    return sc, root


def mat(key, rough=0.5, metal=None, emit=0.0, spec=None, hexs=None):
    """Materiau « gravure » : diffus -> 3 tons constants x couleur, reflet brosse (metaux), hachures en ombre."""
    hexs = hexs or C[key]
    metal = (key in METAL) if metal is None else metal
    name = f"M_{key}_{hexs}_{emit}"
    if name in _MATS:
        return _MATS[name]
    m = bpy.data.materials.new(name)
    nt = m.node_tree
    for n in list(nt.nodes):
        if n.type != "OUTPUT_MATERIAL":
            nt.nodes.remove(n)
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    N, Lk = nt.nodes.new, nt.links.new
    base = (*lin(hexs), 1.0)
    em = N("ShaderNodeEmission")
    Lk(em.outputs[0], out.inputs["Surface"])
    m.diffuse_color = base
    if emit > 0:  # verre de lanterne, flamme : aplat lumineux
        em.inputs["Color"].default_value = base
        em.inputs["Strength"].default_value = 1.0
        _MATS[name] = m
        return m

    def ramp(src, stops):
        r = N("ShaderNodeValToRGB")
        r.color_ramp.interpolation = "CONSTANT"
        els = r.color_ramp.elements
        els[0].position, els[0].color = stops[0][0], (*([stops[0][1]] * 3), 1.0)
        els[1].position, els[1].color = stops[1][0], (*([stops[1][1]] * 3), 1.0)
        for pos, v in stops[2:]:
            e = els.new(pos)
            e.color = (*([v] * 3), 1.0)
        Lk(src, r.inputs["Fac"])
        return r

    def mix(a, b, fac, blend="MIX"):
        x = N("ShaderNodeMix")
        x.data_type = "RGBA"
        x.blend_type = blend
        if isinstance(fac, float):
            x.inputs[0].default_value = fac
        else:
            Lk(fac, x.inputs[0])
        for sock, v in ((6, a), (7, b)):
            if isinstance(v, tuple):
                x.inputs[sock].default_value = v
            else:
                Lk(v, x.inputs[sock])
        return x.outputs[2]

    dif = N("ShaderNodeBsdfDiffuse")
    s2r = N("ShaderNodeShaderToRGB")
    Lk(dif.outputs[0], s2r.inputs[0])
    light = s2r.outputs["Color"]
    tones = ramp(light, [(0.0, SHADE[0]), (T_SHADOW, SHADE[1]), (T_LIGHT, SHADE[2])])
    col = mix(base, tones.outputs["Color"], 1.0, "MULTIPLY")
    if metal:  # reflet brosse : bande claire nette
        gl = N("ShaderNodeBsdfGlossy")
        gl.inputs["Roughness"].default_value = 0.32
        g2r = N("ShaderNodeShaderToRGB")
        Lk(gl.outputs[0], g2r.inputs[0])
        hl = ramp(g2r.outputs["Color"], [(0.0, 0.0), (0.55, 0.6)])
        hi = tuple(min(1.0, c * 1.6 + 0.06) for c in base[:3]) + (1.0,)
        col = mix(col, hi, hl.outputs["Color"])
    # hachures diagonales a l'encre, seulement dans le ton d'ombre
    tc = N("ShaderNodeTexCoord")
    wv = N("ShaderNodeTexWave")
    wv.wave_type = "BANDS"
    wv.bands_direction = "DIAGONAL"
    wv.inputs["Scale"].default_value = HATCH_SCALE
    Lk(tc.outputs["Window"], wv.inputs["Vector"])
    lines = ramp(wv.outputs["Fac"], [(0.0, 0.0), (0.74, HATCH_ALPHA)])
    shadow = ramp(light, [(0.0, 1.0), (T_SHADOW, 0.0)])
    mul = N("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    Lk(lines.outputs["Color"], mul.inputs[0])
    Lk(shadow.outputs["Color"], mul.inputs[1])
    col = mix(col, (*lin(C["Ink"]), 1.0), mul.outputs[0])
    Lk(col, em.inputs["Color"])
    _MATS[name] = m
    return m


def _finish(name, bm, m, loc, rot, scale, parent, bevel, seg, smooth, harden=True, cutters=()):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = smooth
    ob.location = loc
    ob.rotation_euler = rot
    ob.scale = scale
    ob.parent = parent
    for cut in cutters:
        b = ob.modifiers.new("Cut", "BOOLEAN")
        b.operation = "DIFFERENCE"
        b.object = cut
        try:
            b.solver = "EXACT"
        except Exception:
            pass
    if bevel > 0:
        bv = ob.modifiers.new("Bevel", "BEVEL")
        bv.width = bevel
        bv.segments = seg
        bv.limit_method = "ANGLE"
        bv.angle_limit = R(35)
        bv.use_clamp_overlap = True
        if smooth and harden:
            bv.harden_normals = True
    return ob


def box(name, size, loc, m, rot=(0, 0, 0), parent=None, bevel=0.06, seg=3):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Diagonal((size[0], size[1], size[2], 1.0)))
    return _finish(name, bm, m, loc, rot, (1, 1, 1), parent, bevel, seg, True)


def cyl(name, r, depth, loc, m, rot=(0, 0, 0), parent=None, bevel=0.05, seg=3, verts=64, r2=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=verts, radius1=r,
                          radius2=r if r2 is None else r2, depth=depth)
    return _finish(name, bm, m, loc, rot, (1, 1, 1), parent, bevel, seg, True)


def sphere(name, r, loc, m, scale=(1, 1, 1), rot=(0, 0, 0), parent=None, cutters=()):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=64, v_segments=32, radius=r)
    return _finish(name, bm, m, loc, rot, scale, parent, 0, 0, True, cutters=cutters)


def torus(name, Rr, r, loc, m, rot=(0, 0, 0), parent=None, nu=64, nv=20, arc=(0.0, 2 * math.pi), scale=(1, 1, 1)):
    """Tore dans le plan XY local (axe Z). arc partiel : tube ouvert (bouts fermes par des disques)."""
    bm = bmesh.new()
    full = abs(arc[1] - arc[0] - 2 * math.pi) < 1e-6
    nring = nu if full else nu + 1
    rings = []
    for i in range(nring):
        a = arc[0] + (arc[1] - arc[0]) * i / nu
        ring = []
        for j in range(nv):
            b = 2 * math.pi * j / nv
            rr = Rr + r * math.cos(b)
            ring.append(bm.verts.new((rr * math.cos(a), rr * math.sin(a), r * math.sin(b))))
        rings.append(ring)
    for i in range(nu):
        a, b2 = rings[i], rings[(i + 1) % nring]
        for j in range(nv):
            bm.faces.new((a[j], a[(j + 1) % nv], b2[(j + 1) % nv], b2[j]))
    if not full:
        bm.faces.new(rings[0])
        bm.faces.new(list(reversed(rings[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _finish(name, bm, m, loc, rot, scale, parent, 0, 0, True)


def prism(name, pts, depth, m, loc=(0, 0, 0), rot=(0, 0, 0), parent=None, bevel=0.05, seg=3, smooth=True):
    """Polygone 2D (x, z) extrude selon Y (face avant vers la camera, en -Y)."""
    bm = bmesh.new()
    fr = [bm.verts.new((x, -depth / 2, z)) for x, z in pts]
    bk = [bm.verts.new((x, depth / 2, z)) for x, z in pts]
    n = len(pts)
    bm.faces.new(fr)
    bm.faces.new(list(reversed(bk)))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((fr[i], bk[i], bk[j], fr[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _finish(name, bm, m, loc, rot, (1, 1, 1), parent, bevel, seg, smooth)


def ring_prism(name, outer, hole_r, depth, m, loc=(0, 0, 0), rot=(0, 0, 0), parent=None, bevel=0.05, seg=3):
    """Polygone 2D (x, z) perce d'un trou rond, en quads (pas de n-gone ni de booleen : ombrage propre)."""
    bm = bmesh.new()
    inner = [(hole_r * math.cos(math.atan2(z, x)), hole_r * math.sin(math.atan2(z, x))) for x, z in outer]
    n = len(outer)
    lay = {}
    for key, pts in (("o", outer), ("i", inner)):
        for side, y in (("f", -depth / 2), ("b", depth / 2)):
            lay[key + side] = [bm.verts.new((x, y, z)) for x, z in pts]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((lay["of"][i], lay["of"][j], lay["if"][j], lay["if"][i]))
        bm.faces.new((lay["ob"][j], lay["ob"][i], lay["ib"][i], lay["ib"][j]))
        bm.faces.new((lay["of"][i], lay["ob"][i], lay["ob"][j], lay["of"][j]))
        bm.faces.new((lay["if"][j], lay["ib"][j], lay["ib"][i], lay["if"][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _finish(name, bm, m, loc, rot, (1, 1, 1), parent, bevel, seg, True)


def tube(name, pts, radius, m, parent=None, res=6):
    """Tube le long d'une polyligne (x, y, z)."""
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = radius
    cu.bevel_resolution = res
    cu.use_fill_caps = True
    sp = cu.splines.new("POLY")
    sp.points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        sp.points[i].co = (p[0], p[1], p[2], 1.0)
    cu.materials.append(m)
    ob = bpy.data.objects.new(name, cu)
    bpy.context.scene.collection.objects.link(ob)
    ob.parent = parent
    return ob


def cutter(name, kind, size, loc, rot=(0, 0, 0), parent=None):
    bm = bmesh.new()
    if kind == "cyl":
        bmesh.ops.create_cone(bm, cap_ends=True, segments=64, radius1=size[0], radius2=size[0], depth=size[1])
    else:
        bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Diagonal((size[0], size[1], size[2], 1.0)))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = rot
    ob.parent = parent
    ob.hide_render = True
    ob.display_type = "WIRE"
    return ob


def star_pts(n, ro, ri, start=90.0, cx=0.0, cz=0.0):
    pts = []
    for i in range(2 * n):
        a = R(start) + math.pi * i / n
        r = ro if i % 2 == 0 else ri
        pts.append((cx + r * math.cos(a), cz + r * math.sin(a)))
    return pts


# ------------------------------------------------------------------------------------------------ icones
def icon_gift(root):
    red, redl, gold = mat("Red", 0.5), mat("RedLight", 0.5), mat("Gold", 0.35)
    box("Box", (2.6, 2.2, 2.0), (0, 0, -0.45), red, parent=root, bevel=0.1)
    box("Lid", (2.95, 2.55, 0.62), (0, 0, 0.82), redl, parent=root, bevel=0.12)
    box("RibbonY", (0.52, 2.62, 2.68), (0, 0, -0.13), gold, parent=root, bevel=0.06)
    box("RibbonX", (3.02, 0.52, 2.68), (0, 0, -0.13), gold, parent=root, bevel=0.06)
    for s in (-1, 1):
        torus(f"Loop{s}", 0.5, 0.15, (s * 0.52, 0.0, 1.62), gold, rot=(R(90), R(-s * 32), 0), parent=root,
              scale=(1.0, 0.62, 1.0))
    sphere("Knot", 0.26, (0, -0.02, 1.25), gold, parent=root)
    root.rotation_euler = (R(16), 0, R(24))


def icon_journal(root):
    cover, paper, line, ribbon, pine = (mat("PaintFir", 0.6), mat("Paper", 0.8), mat("Pencil", 0.7),
                                        mat("Red", 0.5), mat("Pine", 0.45))
    for s in (-1, 1):
        rot = (0, 0, R(s * 13))
        # demi-couverture et bloc de pages, pivot sur le dos (x = 0)
        hc = box(f"Cover{s}", (2.15, 0.14, 2.9), (s * 1.075, 0.12, 0), cover, parent=None, bevel=0.05)
        hp = box(f"Pages{s}", (2.0, 0.26, 2.66), (s * 1.02, -0.07, 0), paper, parent=None, bevel=0.07)
        pivot = bpy.data.objects.new(f"Half{s}", None)
        bpy.context.scene.collection.objects.link(pivot)
        pivot.parent = root
        pivot.rotation_euler = rot
        hc.parent = hp.parent = pivot
        for k in range(4):
            if s == 1 and k == 0:
                continue
            x0 = s * 1.05
            ln = 1.32 if k % 2 == 0 else 1.05
            b = box(f"Line{s}{k}", (ln, 0.04, 0.11), (x0, -0.22, 0.75 - k * 0.48), line,
                    bevel=0.02)
            b.parent = pivot
        if s == 1:
            ck = prism("Check", [(-0.42, 0.05), (-0.28, 0.2), (-0.1, 0.02), (0.36, 0.48), (0.5, 0.34), (-0.1, -0.26)],
                       0.1, pine, loc=(1.0, -0.24, 0.82), bevel=0.03)
            ck.parent = pivot
    box("Spine", (0.2, 0.3, 2.9), (0, 0.18, 0), cover, parent=root, bevel=0.06)
    prism("Ribbon", [(-0.12, 0.0), (0.12, 0.0), (0.12, -0.9), (0.0, -0.75), (-0.12, -0.9)], 0.05, ribbon,
          loc=(0.05, -0.15, -1.3), parent=root, bevel=0.0)
    root.rotation_euler = (R(-6), 0, R(0))


def icon_station(root):
    fir, snow, trunk, gold = mat("Fir", 0.8), mat("Snow", 0.7), mat("WoodDark", 0.8), mat("Gold", 0.35)
    cyl("Trunk", 0.3, 0.7, (0, 0, -2.0), trunk, parent=root, bevel=0.04)
    tiers = [(1.8, 1.65, -1.72), (1.42, 1.5, -0.85), (1.05, 1.4, -0.02)]
    for i, (r, h, z0) in enumerate(tiers):
        cyl(f"Tier{i}", r, h, (0, 0, z0 + h / 2), fir, parent=root, bevel=0.06, r2=0.0, verts=48)
        f = 0.44
        cyl(f"Cap{i}", r * f * 1.12, h * f, (0, 0, z0 + h - h * f / 2 + 0.01), snow, parent=root, bevel=0.05,
            r2=0.0, verts=48)
        # bourrelet de neige au bord du gradin (arrondi)
        torus(f"Rim{i}", r * 0.93, 0.11, (0, 0, z0 + 0.12), snow, parent=root, nv=12)
    top = tiers[-1][2] + tiers[-1][1]
    prism("Star", star_pts(5, 0.62, 0.27), 0.28, gold, loc=(0, -0.1, top + 0.2), parent=root, bevel=0.05)
    root.rotation_euler = (R(12), 0, 0)


def icon_settings(root):
    white = mat("Brass", 0.4)
    n, ro, rr = 8, 1.95, 1.52
    pitch = 2 * math.pi / n
    pts = []
    for i in range(n):
        a = i * pitch
        wt, wb = pitch * 0.2, pitch * 0.29
        pts += [(ro * math.cos(a - wt), ro * math.sin(a - wt)), (ro * math.cos(a + wt), ro * math.sin(a + wt))]
        pts.append((rr * math.cos(a + wb), rr * math.sin(a + wb)))
        steps = 6
        for k in range(1, steps):
            b = a + wb + (pitch - 2 * wb) * k / steps
            pts.append((rr * math.cos(b), rr * math.sin(b)))
        pts.append((rr * math.cos(a + pitch - wb), rr * math.sin(a + pitch - wb)))
    pts = [(x, z) for x, z in pts]
    ring_prism("Gear", pts, 0.66, 0.6, white, parent=root, bevel=0.1, seg=3)
    torus("HubRing", 0.86, 0.17, (0, -0.3, 0), white, rot=(R(90), 0, 0), parent=root, nv=16)
    root.rotation_euler = (R(8), 0, R(-8))


def icon_build(root):
    wood, grip, steel = mat("BootLeather", 0.6), mat("WoodDark", 0.7), mat("Steel", 0.35)
    cyl("Handle", 0.22, 3.4, (0, 0, -0.45), wood, parent=root, bevel=0.06)
    cyl("Grip", 0.26, 1.0, (0, 0, -1.75), grip, parent=root, bevel=0.08)
    box("Head", (1.9, 0.86, 0.92), (0.2, 0, 1.35), steel, parent=root, bevel=0.12)
    cyl("Face", 0.6, 0.5, (1.3, 0, 1.35), steel, rot=(0, R(90), 0), parent=root, bevel=0.1)
    cyl("Collar", 0.3, 0.5, (0, 0, 0.78), steel, parent=root, bevel=0.06)
    prism("Claw", [(-0.7, 1.8), (-0.7, 0.9), (-1.05, 0.98), (-1.35, 0.8), (-1.5, 0.55), (-1.5, 0.98),
                   (-1.2, 1.45)], 0.7, steel, parent=root, bevel=0.1)
    root.rotation_euler = (R(10), R(-38), R(14))


def icon_party(root):
    gold, red = mat("Gold", 0.4), mat("Red", 0.5)
    cone = bpy.data.objects.new("ConeRoot", None)
    bpy.context.scene.collection.objects.link(cone)
    cone.parent = root
    cone.location = (-0.75, 0, -0.75)
    cone.rotation_euler = (0, R(-40), 0)
    h, rt, rb = 2.7, 1.0, 0.12
    c = cyl("Cone", rb, h, (0, 0, 0), gold, parent=cone, bevel=0.05, r2=rt, verts=48)
    for i, t in enumerate((0.3, 0.62)):
        z = -h / 2 + t * h
        r = rb + (rt - rb) * t
        cyl(f"Band{i}", r + 0.04, 0.34, (0, 0, z), red, parent=cone, bevel=0.02,
            r2=r + 0.04 + (rt - rb) * 0.34 / h, verts=48)
    torus("Rim", rt + 0.02, 0.1, (0, 0, h / 2), red, parent=cone, nv=12)
    rnd = random.Random(7)
    cols = [mat("Blue", 0.4), mat("Pine", 0.45), mat("Red", 0.5), mat("Snow", 0.6), mat("Gold", 0.4)]
    spots = [(0.2, 0.95), (0.75, 1.45), (1.3, 0.95), (0.05, 1.75), (1.45, 1.75), (0.95, 0.3), (0.65, 2.2),
             (1.85, 1.25), (1.1, 2.15)]
    for i, (x, z) in enumerate(spots):
        mm = cols[i % len(cols)]
        if i % 3 == 0:
            cyl(f"Dot{i}", 0.2, 0.1, (x, -0.3, z), mm, rot=(R(90), 0, 0), parent=root, bevel=0.03, verts=24)
        else:
            box(f"Bit{i}", (0.42, 0.1, 0.24), (x, -0.3, z), mm, rot=(R(rnd.uniform(-25, 25)), R(rnd.uniform(-70, 70)), 0),
                parent=root, bevel=0.03)
    pts = []
    for i in range(32):
        t = i / 31
        pts.append((-0.1 + t * 2.0, -0.2, 0.15 + t * 0.6 + 0.22 * math.sin(t * 8.5)))
    tube("Streamer", pts, 0.09, cols[0], parent=root)
    root.rotation_euler = (R(8), 0, 0)


def icon_speed(root):
    leather, sole, fur, glow, red = (mat("BootLeather", 0.6), mat("IronDark", 0.7), mat("Paper", 0.9),
                                      mat("LeatherLight", 0.5), mat("Red", 0.5))
    box("Sole", (2.75, 1.05, 0.36), (0.3, 0, -1.32), sole, parent=root, bevel=0.12)
    box("Foot", (2.45, 0.98, 0.95), (0.35, 0, -0.75), leather, parent=root, bevel=0.42, seg=5)
    box("Shaft", (1.3, 0.98, 2.0), (-0.32, 0, 0.25), leather, parent=root, bevel=0.28, seg=4)
    box("Band", (1.36, 1.03, 0.22), (-0.32, 0, -0.05), red, parent=root, bevel=0.08)
    box("Cuff", (1.6, 1.15, 0.6), (-0.32, 0, 1.3), fur, parent=root, bevel=0.28, seg=4)
    for i, (z, ln) in enumerate(((0.75, 1.25), (-0.05, 1.7), (-0.85, 1.25))):
        box(f"Streak{i}", (ln, 0.3, 0.3), (-1.15 - ln / 2 - 0.25, 0.1, z), glow, parent=root, bevel=0.149, seg=5)
    root.rotation_euler = (R(10), 0, R(-14))


def icon_coin(root):
    brass, deep = mat("Brass", 0.32), mat("BrassDeep", 0.35)
    cyl("Coin", 1.95, 0.46, (0, 0, 0), brass, rot=(R(90), 0, 0), parent=root, bevel=0.1)
    torus("Rim", 1.7, 0.08, (0, -0.23, 0), brass, rot=(R(90), 0, 0), parent=root, nv=12)
    for i in range(28):  # grenetis
        a = 2 * math.pi * i / 28
        sphere(f"Bead{i}", 0.075,  (1.48 * math.cos(a), -0.235, 1.48 * math.sin(a)), brass, parent=root)
    # sapin en relief : 3 gradins + tronc
    tiers = [(-0.55, 0.62, 0.95), (-0.12, 0.5, 0.72), (0.28, 0.38, 0.5)]
    for k, (z, h, w) in enumerate(tiers):
        prism(f"Fir{k}", [(-w, z), (w, z), (0.0, z + h + 0.2)], 0.16, deep, loc=(0, -0.27 - 0.012 * k, 0), parent=root,
              bevel=0.03)
    prism("Trunk", [(-0.12, -0.9), (0.12, -0.9), (0.12, -0.55), (-0.12, -0.55)], 0.16, deep, loc=(0, -0.27, 0),
          parent=root, bevel=0.02)
    root.rotation_euler = (R(8), 0, R(-28))


def icon_skier(root):
    jacket, red, skin, helmet, strap, lens = (mat("Jacket", 0.6), mat("Red", 0.6), mat("Skin", 0.55),
                                              mat("Helmet", 0.35), mat("IronDark", 0.5), mat("Brass", 0.2))
    cut_body = cutter("CutBody", "box", (6, 6, 3), (0, 0, -3.65), parent=root)
    sphere("Body", 1.6, (0, 0, -1.55), jacket, scale=(1.3, 0.8, 0.78), parent=root, cutters=(cut_body,))
    cyl("Collar", 0.66, 0.55, (0, 0, -0.62), red, parent=root, bevel=0.12)
    sphere("Head", 0.98, (0, 0, 0.32), skin, parent=root)
    cut_helm = cutter("CutHelm", "box", (4, 4, 2), (0, 0, -0.62), parent=root)
    sphere("Helmet", 1.08, (0, 0.02, 0.42), helmet, scale=(1, 1, 0.98), parent=root, cutters=(cut_helm,))
    torus("Strap", 1.03, 0.11, (0, 0, 0.42), strap, parent=root, nv=12)
    box("Frame", (1.7, 0.42, 0.7), (0, -0.82, 0.42), strap, parent=root, bevel=0.2, seg=5)
    box("Lens", (1.5, 0.3, 0.54), (0, -0.98, 0.42), lens, parent=root, bevel=0.17, seg=5)
    sphere("Nose", 0.17, (0, -0.98, -0.02), mat("Skin", 0.5, hexs="D99A80"), parent=root)
    root.rotation_euler = (R(4), 0, R(14))


def icon_flake(root):
    ice = mat("Ice", 0.3)
    cyl("Hub", 0.48, 0.38, (0, 0, 0), ice, rot=(R(90), 0, 0), parent=root, bevel=0.08, verts=6)
    for k in range(6):
        arm = bpy.data.objects.new(f"Arm{k}", None)
        bpy.context.scene.collection.objects.link(arm)
        arm.parent = root
        arm.rotation_euler = (0, R(60 * k), 0)
        box(f"Bar{k}", (0.28, 0.26, 1.98), (0, 0, 1.0), ice, parent=arm, bevel=0.08, seg=4)
        for j, (d, ln) in enumerate(((0.95, 0.7), (1.45, 0.5))):
            for s in (-1, 1):
                ang = R(s * 48)
                cx = math.sin(ang) * ln / 2
                cz = d + math.cos(ang) * ln / 2
                box(f"Br{k}{j}{s}", (0.2, 0.22, ln), (cx, 0, cz), ice, rot=(0, ang, 0), parent=arm, bevel=0.08, seg=4)
    root.rotation_euler = (R(12), 0, R(10))


def icon_lock(root):
    body, shackle, hole = mat("Brass", 0.38), mat("SteelLight", 0.3), mat("Ink", 0.6)
    box("Body", (2.9, 1.05, 2.25), (0, 0, -0.75), body, parent=root, bevel=0.3, seg=4)
    pts = [(-0.86, 0, -0.2), (-0.86, 0, 0.9)]
    for i in range(1, 24):
        a = math.pi - math.pi * i / 24
        pts.append((0.86 * math.cos(a), 0, 0.9 + 0.86 * math.sin(a)))
    pts += [(0.86, 0, 0.9), (0.86, 0, -0.2)]
    tube("Shackle", pts, 0.24, shackle, parent=root, res=8)
    cyl("KeyTop", 0.25, 0.1, (0, -0.53, -0.5), hole, rot=(R(90), 0, 0), parent=root, bevel=0.0, verts=32)
    prism("KeySlot", [(-0.13, -0.55), (-0.08, 0.0), (0.08, 0.0), (0.13, -0.55)], 0.1, hole, loc=(0, -0.53, -0.62),
          parent=root, bevel=0.0)
    root.rotation_euler = (R(8), 0, R(16))


def icon_star(root):
    gold = mat("Gold", 0.35)
    bm = bmesh.new()
    outline = star_pts(5, 2.05, 0.92)
    fr = [bm.verts.new((x, -0.14, z)) for x, z in outline]
    bk = [bm.verts.new((x, 0.14, z)) for x, z in outline]
    top = bm.verts.new((0, -0.82, 0))
    n = len(outline)
    for i in range(n):
        bm.faces.new((top, fr[i], fr[(i + 1) % n]))
        bm.faces.new((fr[i], bk[i], bk[(i + 1) % n], fr[(i + 1) % n]))
    bm.faces.new(list(reversed(bk)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    _finish("Star", bm, gold, (0, 0, 0), (0, 0, 0), (1, 1, 1), root, 0.035, 2, False)
    root.rotation_euler = (R(6), 0, R(10))


def icon_notebook(root):
    cover, paper, cord, cream = mat("Wood", 0.65), mat("Paper", 0.8), mat("Red", 0.55), mat("Paper", 0.75)
    box("CoverF", (2.4, 0.13, 3.1), (0.06, -0.33, 0), cover, parent=root, bevel=0.06)
    box("CoverB", (2.4, 0.13, 3.1), (0.06, 0.33, 0), cover, parent=root, bevel=0.06)
    box("Spine", (0.26, 0.79, 3.1), (-1.08, 0, 0), cover, parent=root, bevel=0.1)
    box("Pages", (2.28, 0.56, 2.94), (0.08, 0, 0), paper, parent=root, bevel=0.04)
    box("Cord", (0.16, 0.86, 3.18), (0.78, 0, 0), cord, parent=root, bevel=0.05)
    prism("Mountain", [(-0.82, -0.36), (-0.32, 0.36), (-0.12, 0.08), (0.22, 0.6), (0.62, -0.36)], 0.06, cream,
          loc=(-0.22, -0.4, 0.25), parent=root, bevel=0.015)
    root.rotation_euler = (R(8), 0, R(-26))


def icon_lantern(root):
    iron, glass, flame = mat("Iron", 0.45), mat("Lantern", 0.3, emit=1.0), mat("Flame", 0.3, emit=1.0)
    box("Base", (1.75, 1.75, 0.28), (0, 0, -1.8), iron, parent=root, bevel=0.07)
    box("Glass", (1.32, 1.32, 2.2), (0, 0, -0.55), glass, parent=root, bevel=0.03)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(f"Post{sx}{sy}", (0.2, 0.2, 2.45), (sx * 0.7, sy * 0.7, -0.55), iron, parent=root, bevel=0.05)
    box("Top", (1.7, 1.7, 0.24), (0, 0, 0.66), iron, parent=root, bevel=0.07)
    cyl("Roof", 1.25, 0.95, (0, 0, 1.25), iron, rot=(0, 0, R(45)), parent=root, bevel=0.06, r2=0.22, verts=4)
    sphere("Knob", 0.2, (0, 0, 1.8), iron, parent=root)
    torus("Ring", 0.42, 0.09, (0, 0, 2.3), iron, rot=(R(90), 0, 0), parent=root, nv=12)
    # flamme sur les deux faces vues (camera a 3/4)
    fl = [(0.0, 0.62), (0.2, 0.1), (0.24, -0.2), (0.12, -0.42), (-0.12, -0.42), (-0.24, -0.2), (-0.2, 0.1)]
    prism("FlameF", fl, 0.04, flame, loc=(0, -0.67, -0.55), parent=root, bevel=0.0)
    prism("FlameS", fl, 0.04, flame, loc=(0.67, 0, -0.55), rot=(0, 0, R(90)), parent=root, bevel=0.0)
    root.rotation_euler = (R(10), 0, R(32))


def icon_banknote(root):
    """Billet vert (decision du createur, 2026-12-09) : liasse de 3 billets en eventail, billet de devant detaille.
    Aucun dessin de vraie monnaie : ni chiffre, ni symbole d'euro ou de dollar, ni portrait, ni drapeau ; embleme = montagne."""
    note, deep, light, cream = mat("Note", 0.6), mat("NoteDeep", 0.6), mat("NoteLight", 0.6), mat("Paper", 0.8)
    W, H = 3.9, 1.9

    def holder(name, ang, loc):
        e = bpy.data.objects.new(name, None)
        bpy.context.scene.collection.objects.link(e)
        e.parent = root
        e.location = loc
        e.rotation_euler = (0, R(ang), 0)
        return e

    for k, (ang, loc) in enumerate(((-17, (0.30, 0.34, 0.42)), (-8, (0.16, 0.17, 0.2)))):
        h = holder(f"Back{k}", ang, loc)
        box(f"NoteB{k}", (W, 0.09, H), (0, 0, 0), deep if k == 0 else note, parent=h, bevel=0.035, seg=2)
    f = holder("Front", 3, (0, 0, 0))
    box("NoteF", (W, 0.1, H), (0, 0, 0), note, parent=f, bevel=0.035, seg=2)
    y = -0.07
    # cadre interieur en relief (4 filets)
    for nm, sz, lc in (("FrT", (W - 0.42, 0.04, 0.09), (0, y, H / 2 - 0.2)), ("FrB", (W - 0.42, 0.04, 0.09), (0, y, -H / 2 + 0.2)),
                       ("FrL", (0.09, 0.04, H - 0.4), (-W / 2 + 0.21, y, 0)), ("FrR", (0.09, 0.04, H - 0.4), (W / 2 - 0.21, y, 0))):
        box(nm, sz, lc, deep, parent=f, bevel=0.015, seg=1)
    # medaillon ovale creme et montagne de la station (embleme invente, sans texte)
    sphere("Oval", 1.0, (0, y - 0.01, 0), cream, scale=(0.78, 0.05, 0.6), parent=f)
    prism("Peak", [(-0.55, -0.32), (-0.18, 0.2), (-0.02, 0.02), (0.2, 0.38), (0.55, -0.32)], 0.05, deep,
          loc=(0, y - 0.07, -0.02), parent=f, bevel=0.012)
    prism("PeakSnow", [(0.07, 0.17), (0.2, 0.38), (0.33, 0.17), (0.2, 0.22)], 0.05, cream,
          loc=(0, y - 0.1, -0.02), parent=f, bevel=0.0)
    # rosaces dans les coins (cercles clairs), bandes guillochees verticales de part et d'autre de l'ovale
    for sx in (-1, 1):
        for sz in (-1, 1):
            cyl(f"Ros{sx}{sz}", 0.2, 0.04, (sx * (W / 2 - 0.55), y - 0.01, sz * (H / 2 - 0.5)), light, rot=(R(90), 0, 0),
                parent=f, bevel=0.01, seg=1, verts=24)
        box(f"Band{sx}", (0.16, 0.04, H - 0.75), (sx * 1.12, y - 0.005, 0), light, parent=f, bevel=0.015, seg=1)
    root.rotation_euler = (R(10), 0, R(-16))



# 2026-12-09 : barre d'objets (src/client/UI/EquipBar.luau, emojis remplaces) : « mains libres » et « skis de Steve ».
def icon_freehands(root):
    """Main ouverte, paume vers nous, doigts un peu ecartes, poignet de laine rouge tricotee (mains libres)."""
    skin, cuff, rib = mat("Skin", 0.55), mat("Red", 0.8), mat("Red", 0.8, hexs="8F3527")
    box("Palm", (1.78, 0.62, 1.72), (0, 0, -0.32), skin, parent=root, bevel=0.32, seg=4)
    fingers = [(-0.62, 1.38, R(-15)), (-0.2, 1.62, R(-4)), (0.22, 1.5, R(6)), (0.6, 1.12, R(17))]
    for k, (x, ln, ang) in enumerate(fingers):
        b = Vector((x, 0, 0.36))
        d = Vector((math.sin(ang), 0, math.cos(ang)))
        c = b + d * (ln / 2)
        cyl(f"Finger{k}", 0.215, ln, tuple(c), skin, rot=(0, ang, 0), parent=root, bevel=0.0, verts=32)
        sphere(f"Tip{k}", 0.215, tuple(b + d * ln), skin, parent=root)
        sphere(f"Knuckle{k}", 0.255, tuple(b), skin, parent=root)
    ta = R(-58)
    tb = Vector((-0.8, 0, -0.6))
    td = Vector((math.sin(ta), 0, math.cos(ta)))
    cyl("Thumb", 0.25, 1.1, tuple(tb + td * 0.55), skin, rot=(0, ta, 0), parent=root, bevel=0.0, verts=32)
    sphere("ThumbTip", 0.25, tuple(tb + td * 1.1), skin, parent=root)
    sphere("ThumbBase", 0.36, tuple(tb), skin, scale=(1, 0.8, 1.15), parent=root)
    cyl("Cuff", 0.98, 0.82, (0, 0.05, -1.55), cuff, parent=root, bevel=0.12, verts=48)
    for k in range(5):
        x = -0.68 + k * 0.34
        box(f"Rib{k}", (0.1, 0.12, 0.74), (x, -0.98 + abs(x) * 0.3, -1.55), rib, parent=root, bevel=0.03)
    root.rotation_euler = (R(6), 0, R(-10))


def _ski(name, m, parent, length=4.8, width=0.66, thick=0.15, bend=1.0, rise=0.42):
    """Ski de bois le long de Z local (talon en bas), spatule relevee vers -Y (vers la camera) et arrondie."""
    bm = bmesh.new()
    n = 28
    z0, z1 = -length / 2, length / 2
    ring = []
    for i in range(n + 1):
        t = i / n
        z = z0 + (z1 - z0) * t
        u = max(0.0, (z - (z1 - bend)) / bend)          # 0 -> 1 sur la spatule
        y = -rise * u * u
        w = width if u < 0.4 else width * max(0.16, math.sqrt(max(0.0, 1 - ((u - 0.4) / 0.62) ** 2)))
        if t < 0.04:                                       # talon arrondi
            w = width * (0.82 + 0.18 * t / 0.04)
        zz = z - 0.12 * u * u                              # la spatule se recourbe un peu vers l'arriere
        ring.append([bm.verts.new((sx * w / 2, y + sy * thick / 2, zz)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    for i in range(n):
        a, b = ring[i], ring[i + 1]
        for j in range(4):
            bm.faces.new((a[j], a[(j + 1) % 4], b[(j + 1) % 4], b[j]))
    bm.faces.new(list(reversed(ring[0])))
    bm.faces.new(ring[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _finish(name, bm, m, (0, 0, 0), (0, 0, 0), (1, 1, 1), parent, 0.035, 2, True, harden=False)


def icon_steveskis(root):
    """Les vieux skis de Steve croises : bois verni miel, fine bande rouge, fixation a cable (acier) et lanieres de cuir."""
    wood, stripe, steel, leather = mat("WoodLight", 0.5), mat("Red", 0.5), mat("SteelLight", 0.3), mat("Leather", 0.6)
    for k, (ang, dy) in enumerate(((R(27), 0.0), (R(-27), -0.2))):
        ski = bpy.data.objects.new(f"Ski{k}", None)
        bpy.context.scene.collection.objects.link(ski)
        ski.parent = root
        ski.rotation_euler = (0, ang, 0)
        ski.location = (0, dy, 0)
        _ski(f"Board{k}", wood, ski)
        box(f"Stripe{k}", (0.15, 0.04, 3.2), (0, -0.085, -0.6), stripe, parent=ski, bevel=0.0)
        box(f"Toe{k}", (0.74, 0.2, 0.42), (0, -0.15, -0.85), steel, parent=ski, bevel=0.05)
        box(f"Heel{k}", (0.36, 0.12, 0.3), (0, -0.12, -1.75), steel, parent=ski, bevel=0.04)
        box(f"Strap{k}", (0.8, 0.14, 0.16), (0, -0.2, -0.53), leather, parent=ski, bevel=0.04)
    root.rotation_euler = (R(-14), 0, R(8))

ICONS = {
    "Gift": (icon_gift, 1.0), "Journal": (icon_journal, 1.0), "Station": (icon_station, 1.0),
    "Settings": (icon_settings, 0.96), "Build": (icon_build, 1.0), "Party": (icon_party, 1.0),
    "Speed": (icon_speed, 1.0), "Coin": (icon_coin, 0.96), "Skier": (icon_skier, 0.98), "Flake": (icon_flake, 1.0),
    "Lock": (icon_lock, 0.96), "Star": (icon_star, 1.0), "Notebook": (icon_notebook, 1.0),
    "Lantern": (icon_lantern, 1.0), "Banknote": (icon_banknote, 0.98),
    "FreeHands": (icon_freehands, 0.96), "SteveSkis": (icon_steveskis, 1.0),
}


# ------------------------------------------------------------------------------------------------ rendu
def frame_camera(sc, fill):
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    xs, zs = [], []
    tris = 0
    for ob in sc.objects:
        if ob.type not in ("MESH", "CURVE") or ob.hide_render:
            continue
        ev = ob.evaluated_get(dg)
        me = ev.to_mesh()
        mw = ob.matrix_world
        co = np.empty(len(me.vertices) * 3, dtype=np.float64)
        me.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3)
        M = np.array(mw)
        w = co @ M[:3, :3].T + M[:3, 3]
        xs += [w[:, 0].min(), w[:, 0].max()]
        zs += [w[:, 2].min(), w[:, 2].max()]
        me.calc_loop_triangles()
        tris += len(me.loop_triangles)
        ev.to_mesh_clear()
    x0, x1, z0, z1 = min(xs), max(xs), min(zs), max(zs)
    cd = bpy.data.cameras.new("Cam")
    cd.type = "ORTHO"
    cd.ortho_scale = max(x1 - x0, z1 - z0) / (FILL * fill)
    cam = bpy.data.objects.new("Cam", cd)
    cam.location = ((x0 + x1) / 2, -30.0, (z0 + z1) / 2)
    cam.rotation_euler = (R(90), 0, 0)
    sc.collection.objects.link(cam)
    sc.camera = cam
    return tris


def load_px(path):
    im = bpy.data.images.load(path)
    px = np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4)
    bpy.data.images.remove(im)
    return px


def save_px(px, path):
    h, w = px.shape[:2]
    im = bpy.data.images.new(os.path.basename(path), w, h, alpha=True)
    im.pixels = np.clip(px, 0, 1).astype(np.float32).ravel()
    im.filepath_raw = path
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)


def dilate(a, r):
    ri = int(math.ceil(r))
    pad = ri + 2
    ap = np.pad(a, pad)
    out = np.zeros_like(a)
    h, w = a.shape
    for dy in range(-ri - 1, ri + 2):
        for dx in range(-ri - 1, ri + 2):
            wgt = min(1.0, max(0.0, r + 0.5 - math.hypot(dx, dy)))
            if wgt <= 0:
                continue
            np.maximum(out, ap[pad + dy:pad + dy + h, pad + dx:pad + dx + w] * wgt, out=out)
    return out


def over(top_rgb, top_a, bot_rgb, bot_a):
    a = top_a + bot_a * (1 - top_a)
    rgb = (top_rgb * top_a[..., None] + bot_rgb * (bot_a * (1 - top_a))[..., None]) / np.maximum(a, 1e-6)[..., None]
    return rgb, a


def flat_pass(sc, kind):
    """Passe sans anticrenelage : 'id' = une couleur unie par objet, 'normal' = normale en espace camera."""
    sc.eevee.taa_render_samples = 1
    sc.render.filter_size = 0.0
    k = 0
    for ob in sc.objects:
        if ob.type not in ("MESH", "CURVE") or ob.hide_render:
            continue
        k += 1
        m = bpy.data.materials.new(f"P_{kind}_{k}")
        nt = m.node_tree
        for n in list(nt.nodes):
            if n.type != "OUTPUT_MATERIAL":
                nt.nodes.remove(n)
        out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        em = nt.nodes.new("ShaderNodeEmission")
        nt.links.new(em.outputs[0], out.inputs["Surface"])
        if kind == "id":
            em.inputs["Color"].default_value = ((k * 0.137) % 1.0, (k * 0.311) % 1.0, (k * 0.071 + 0.2) % 1.0, 1.0)
        else:
            geo = nt.nodes.new("ShaderNodeNewGeometry")
            vt = nt.nodes.new("ShaderNodeVectorTransform")
            vt.vector_type, vt.convert_from, vt.convert_to = "NORMAL", "WORLD", "CAMERA"
            ma = nt.nodes.new("ShaderNodeVectorMath")
            ma.operation = "MULTIPLY_ADD"
            ma.inputs[1].default_value = (0.5, 0.5, 0.5)
            ma.inputs[2].default_value = (0.5, 0.5, 0.5)
            nt.links.new(geo.outputs["Normal"], vt.inputs[0])
            nt.links.new(vt.outputs[0], ma.inputs[0])
            nt.links.new(ma.outputs[0], em.inputs["Color"])
        slots = ob.data.materials
        for i in range(len(slots)):
            slots[i] = m
    sc.view_settings.view_transform = "Standard"


def ink_lines(idpx, npx):
    """Traits interieurs : changement d'objet (passe ID) ou arete vive (ecart de normale > ~40 deg sur 3 px)."""
    a = (idpx[..., 3] > 0.5) & (npx[..., 3] > 0.5)
    e = np.zeros(a.shape, dtype=bool)
    idc = idpx[..., :3]
    for ax in (0, 1):
        d = np.abs(np.diff(idc, axis=ax)).max(axis=2) > 0.02
        both = a[:-1, :] & a[1:, :] if ax == 0 else a[:, :-1] & a[:, 1:]
        if ax == 0:
            e[:-1, :] |= d & both
        else:
            e[:, :-1] |= d & both
    # normales encodees en sRGB (vue Standard) : on les decode avant le produit scalaire
    nl = np.where(npx[..., :3] <= 0.04045, npx[..., :3] / 12.92, ((npx[..., :3] + 0.055) / 1.055) ** 2.4)
    nv = nl * 2 - 1
    nv /= np.maximum(np.linalg.norm(nv, axis=2, keepdims=True), 1e-6)
    st = 3
    for ax in (0, 1):
        if ax == 0:
            dot = (nv[:-st, :] * nv[st:, :]).sum(axis=2)
            ok = a[:-st, :] & a[st:, :]
            e[:-st, :] |= (dot < 0.76) & ok
        else:
            dot = (nv[:, :-st] * nv[:, st:]).sum(axis=2)
            ok = a[:, :-st] & a[:, st:]
            e[:, :-st] |= (dot < 0.76) & ok
    return dilate(e.astype(np.float32), INNER_PX - 1.0)


def postprocess(color_path, id_path, n_path, out_path):
    px = load_px(color_path)
    rgb, a = px[..., :3], px[..., 3]
    ink = np.broadcast_to(srgb01(C["Ink"]), rgb.shape)
    lines = ink_lines(load_px(id_path), load_px(n_path)) * a
    rgb = rgb * (1 - lines[..., None]) + ink * lines[..., None]
    ol = dilate(a, OUTLINE_PX)
    c2, a2 = over(rgb, a, ink, ol)
    save_px(np.concatenate([c2, a2[..., None]], axis=2), out_path)
    ys, xs = np.nonzero(a2 > 0.02)
    return int(min(xs.min(), ys.min(), SIZE - 1 - xs.max(), SIZE - 1 - ys.max()))


def render_icon(key):
    fn, fill = ICONS[key]
    sc, root = reset()
    fn(root)
    tris = frame_camera(sc, fill)
    paths = {}
    for kind in ("color", "id", "normal"):
        if kind != "color":
            flat_pass(sc, kind)
        paths[kind] = os.path.join(TMP, f"raw_{key}_{kind}.png")
        sc.render.filepath = paths[kind]
        bpy.ops.render.render(write_still=True)
    out = os.path.join(OUT, f"MET_Icon_{key}.png")
    margin = postprocess(paths["color"], paths["id"], paths["normal"], out)
    print(f"ICON {key} -> {out} | {SIZE}x{SIZE} | triangles scene {tris} | marge libre {margin} px", flush=True)


def make_medallion():
    """Medaillon vide (cuir surpique, filet de laiton, disque creme), dessine en 2D par champs de distance."""
    n = SIZE
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) + 0.5
    cx = cy = n / 2
    d = np.hypot(xx - cx, yy - cy)
    ang = np.arctan2(yy - cy, xx - cx)
    rng = np.random.default_rng(76)

    def disc(r):
        return np.clip(r - d + 0.5, 0, 1)

    def col(h):
        return srgb01(C[h])

    R0, R1, R2, R3 = 250.0, 238.0, 182.0, 170.0  # bord, cuir, laiton, papier
    img = np.zeros((n, n, 3), dtype=np.float32)
    alpha = disc(R0)
    img[:] = col("Ink")
    # cuir : degrade (lumiere en haut a gauche) + grain
    lt = np.clip(0.5 + 0.5 * ((cx - xx) * 0.6 + (yy - cy) * 0.8) / R0, 0, 1)
    grain = rng.normal(0, 1, (n, n)).astype(np.float32)
    leather = col("Leather")[None, None] * (0.82 + 0.3 * lt[..., None]) * (1 + 0.035 * grain[..., None])
    m1 = disc(R1)
    img = img * (1 - m1[..., None]) + leather * m1[..., None]
    # surpiqure creme en tirets sur le milieu du cuir
    rs = (R1 + R2) / 2 + 2
    dash = (np.mod(ang * rs / 14.0, 1.0) < 0.55).astype(np.float32)
    stitch = np.clip(2.6 - np.abs(d - rs), 0, 1) * dash
    img = img * (1 - stitch[..., None]) + col("Cream")[None, None] * 0.92 * stitch[..., None]
    # filet de laiton brosse (anneau R2..R3+), trait d'encre de part et d'autre
    ring = disc(R2 + 3) - disc(R3)
    brush = 0.9 + 0.22 * np.cos(2 * (ang + 0.7))
    brass = col("Brass")[None, None] * brush[..., None]
    img = img * (1 - ring[..., None]) + brass * ring[..., None]
    for rr in (R2 + 3, R3):
        line = np.clip(2.2 - np.abs(d - rr), 0, 1)
        img = img * (1 - line[..., None]) + col("Ink")[None, None] * line[..., None]
    # papier creme : leger vignettage + grain de papier
    m3 = disc(R3 - 1.5)
    vig = 1.0 - 0.10 * (d / R3) ** 2
    paper = col("Cream")[None, None] * vig[..., None] * (1 + 0.018 * grain[..., None])
    img = img * (1 - m3[..., None]) + paper * m3[..., None]
    # rivets de laiton a 45 deg sur le cuir
    for k in range(4):
        a = math.radians(45 + 90 * k)
        rx, ry = cx + math.cos(a) * (R1 + R2) / 2, cy + math.sin(a) * (R1 + R2) / 2
        dr = np.hypot(xx - rx, yy - ry)
        rv = np.clip(13.5 - dr, 0, 1)
        sh = np.clip(1 - np.hypot(xx - rx + 4, yy - ry - 4) / 12, 0, 1)
        img = img * (1 - rv[..., None]) + (col("Brass")[None, None] * (0.75 + 0.5 * sh[..., None])) * rv[..., None]
        ol = np.clip(2.0 - np.abs(dr - 13), 0, 1)
        img = img * (1 - ol[..., None]) + col("Ink")[None, None] * ol[..., None]
    out = os.path.join(OUT, "MET_Icon_Medallion.png")
    save_px(np.concatenate([np.clip(img, 0, 1), alpha[..., None]], axis=2), out)
    print(f"MEDALLION {out} | {n}x{n} | disque creme utile : diametre {int(2 * R3)} px ({2 * R3 / n:.0%})", flush=True)
    return R3 / R0


# ------------------------------------------------------------------------------------------------ planche
def resample(px, n):
    """Reduction par moyenne de surface (alpha premultiplie)."""
    h, w = px.shape[:2]

    def wmat(src, dst):
        W = np.zeros((dst, src), dtype=np.float64)
        sc = src / dst
        for i in range(dst):
            a, b = i * sc, (i + 1) * sc
            for j in range(int(math.floor(a)), min(src, int(math.ceil(b)))):
                W[i, j] = min(b, j + 1) - max(a, j)
        return W / W.sum(axis=1, keepdims=True)

    Wy, Wx = wmat(h, n), wmat(w, n)
    pm = px.astype(np.float64).copy()
    pm[..., :3] *= pm[..., 3:4]
    out = np.stack([Wy @ pm[..., c] @ Wx.T for c in range(4)], axis=2)
    out[..., :3] /= np.maximum(out[..., 3:4], 1e-6)
    return out.astype(np.float32)


def rounded_rect(h, w, rad):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32) + 0.5
    cx = np.clip(xx, rad, w - rad)
    cy = np.clip(yy, rad, h - rad)
    d = np.hypot(xx - cx, yy - cy)
    return np.clip(rad - d + 0.5, 0, 1)


def make_sheet(keys, out_name="_planche.png"):
    icons = {k: load_px(os.path.join(OUT, f"MET_Icon_{k}.png")) for k in keys}
    med = load_px(os.path.join(OUT, "MET_Icon_Medallion.png"))
    pad, cell = 24, 96
    # (genre, taille, fond) ; « med » : icone posee dans le medaillon (icone = 56 % du medaillon)
    bands = [("med", 72, "Snow"), ("med", 36, "Snow"), ("plain", 72, "Paper"), ("plain", 36, "Paper"),
             ("plain", 72, "Night"), ("plain", 36, "Night"), ("plain", 72, "Frost")]
    bh = [cell if s == 72 else 56 for _, s, _ in bands]
    W = pad * 2 + cell * len(keys)
    H = pad * 2 + sum(bh) + 8 * (len(bands) - 1)
    sheet = np.ones((H, W, 4), dtype=np.float32)
    sheet[..., :3] = srgb01("5A6170")
    y = H - pad  # du haut vers le bas (y Blender = 0 en bas)

    def paste(img, x, yy):
        n = img.shape[0]
        reg = sheet[yy:yy + n, x:x + n, :3]
        al = img[..., 3:4]
        reg[:] = img[..., :3] * al + reg * (1 - al)

    for (kind, s, bgk), hgt in zip(bands, bh):
        y -= hgt
        sheet[y:y + hgt, pad - 8:W - pad + 8, :3] = srgb01(C[bgk])
        for i, k in enumerate(keys):
            if kind == "med":
                ms = int(round(s * 1.25))
                x, yy = pad + i * cell + (cell - ms) // 2, y + (hgt - ms) // 2
                paste(resample(med, ms), x, yy)
                isz = int(round(ms * 0.56))
                paste(resample(icons[k], isz), x + (ms - isz) // 2, yy + (ms - isz) // 2)
            else:
                paste(resample(icons[k], s), pad + i * cell + (cell - s) // 2, y + (hgt - s) // 2)
        y -= 8
    out = os.path.join(OUT, out_name) if not os.path.isabs(out_name) else out_name
    save_px(sheet, out)
    print(f"SHEET {out} | {W}x{H} | ordre : {', '.join(keys)}", flush=True)


ORDER = ["Gift", "Journal", "Station", "Settings", "Build", "Party", "Speed", "Coin", "Skier", "Flake", "Lock",
         "Star", "Notebook", "Lantern", "Banknote", "FreeHands", "SteveSkis"]
# Barre d'objets (2026-12-09) : copies 256 px dans assets/ui/icons/ (images a envoyer) + planche dediee.
EQUIP = ["FreeHands", "SteveSkis"]
todo = ONLY or ORDER
for k in todo:
    if k == "Medallion":
        make_medallion()
    else:
        render_icon(k)
if not ONLY:
    make_medallion()
if os.path.exists(os.path.join(OUT, "MET_Icon_Medallion.png")) and all(os.path.exists(os.path.join(OUT, f"MET_Icon_{k}.png")) for k in ORDER):
    make_sheet(ORDER)
if all(os.path.exists(os.path.join(OUT, f"MET_Icon_{k}.png")) for k in EQUIP) and any(k in todo for k in EQUIP):
    out256 = os.path.join(ROOT, "assets", "ui", "icons")
    os.makedirs(out256, exist_ok=True)
    for k in EQUIP:
        p = os.path.join(out256, f"MET_Icon_{k}.png")
        save_px(resample(load_px(os.path.join(OUT, f"MET_Icon_{k}.png")), 256), p)
        print(f"ICON256 {k} -> {p} | 256x256", flush=True)
    if os.path.exists(os.path.join(OUT, "MET_Icon_Medallion.png")):
        make_sheet(EQUIP, os.path.join(out256, "_planche_barre_objets.png"))
print("DONE", flush=True)
