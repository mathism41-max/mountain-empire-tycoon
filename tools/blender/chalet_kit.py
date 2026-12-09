# chalet_kit.py : outils communs des chalets 2 et 3 (DEC-092), Blender 5.3 headless. Proprietaire : art-blender-artist.
# Utilise par tools/blender/model_refuge_foret.py (chalet 2) et model_lac_gele.py (chalet 3).
# Conventions reprises du grand chalet (model_summit_chalet.py) et du kit village n° 1 (Art Bible §35) :
#  - construction en STUDS, export en METRES ; facade cote +Y Blender = -Z Roblox ; +Z Blender = +Y Roblox ;
#  - tous les morceaux d'un chalet portent le MEME repere `_Anchor` (boite commune) : le code les pose au meme CFrame ;
#  - une MeshPart par (groupe, matiere) ; aucune collision de MeshPart (Parts simples, script de finition genere) ;
#  - textures : uniquement les SurfaceAppearance deja envoyees (bois sombre, bois clair, pierre) ; aucune nouvelle image.
# Contenu : rondins et murs en rondins, encadrements d'ouvertures, pans de toit enneiges, pignons en planches, rendus
# (etats de chantier cumules, styles avec palette d'apercu, interieurs composes avec les kits B/C).
import bpy, bmesh, os, math, json, random
from mathutils import Vector, Matrix

import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S

U = V.U


# =========================================================================================================
# GEOMETRIE
def log_seg(a, key, p0, p1, r, seg=10, cap0=True, cap1=True):
    """Rondin de p0 a p1 (facettes lissees : seg >= 10 pour rester sous l'angle vif de 40 deg). Fil du bois le long."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    if d.length < 1e-4:
        return []
    d.normalize()
    ref = Vector((0, 0, 1)) if abs(d.z) < 0.95 else Vector((1, 0, 0))
    u = d.cross(ref).normalized()
    w = d.cross(u).normalized()
    b = a.bm(key)
    r0, r1 = [], []
    for i in range(seg):
        t = 2 * math.pi * (i + 0.5) / seg
        off = (u * math.cos(t) + w * math.sin(t)) * r
        r0.append(b.verts.new(p0 + off))
        r1.append(b.verts.new(p1 + off))
    for i in range(seg):
        j = (i + 1) % seg
        f = b.faces.new((r0[i], r0[j], r1[j], r1[i]))
        f.smooth = True
    if cap0:
        b.faces.new(list(reversed(r0))).smooth = False
    if cap1:
        b.faces.new(r1).smooth = False
    a.tag(key, r0 + r1, d)
    return r0 + r1


def _cut(span, holes):
    """Intervalle span moins la liste de trous -> segments [(s0, s1, bout0_libre, bout1_libre)]."""
    s0, s1 = span
    hs = sorted((max(h0, s0), min(h1, s1)) for h0, h1 in holes if h1 > s0 and h0 < s1)
    out, cur, free = [], s0, True
    for h0, h1 in hs:
        if h0 > cur + 0.05:
            out.append((cur, h0, free, False))
        cur, free = max(cur, h1), False
    if s1 > cur + 0.05:
        out.append((cur, s1, free, True))
    return out


def log_walls(a, x0, x1, y0, y1, zb, sp, r, i0, i1, openings, ext=1.3, key="WoodLight", seed=0, sill_fill=True,
              sides="FBLR"):
    """Murs en rondins du rectangle [x0 ; x1] x [y0 ; y1] (faces exterieures), rangs i0 a i1 - 1 au pas sp depuis zb.
    Facades F/B (le long de X) : rondin i centre a zb + (i + 0,5) sp ; cotes L/R (le long de Y) : zb + (i + 1) sp
    (decales d'un demi-rang, comme des rondins croises a entailles). Les bouts depassent de `ext` aux angles.
    openings : {cote: [(s0, s1, z0, z1)]} ; z0, z1 sont recales sur les joints du cote. Renvoie les ouvertures recalees."""
    rnd = random.Random(seed)
    snapped = {}
    for side, lst in openings.items():
        off = 0.0 if side in "FB" else 0.5
        out = []
        for s0, s1, z0, z1 in lst:
            q0 = zb + (round((z0 - zb) / sp - off) + off) * sp
            q1 = zb + (round((z1 - zb) / sp - off) + off) * sp
            out.append((s0, s1, max(q0, zb), q1))
        snapped[side] = out
    for side in sides:
        along_x = side in "FB"
        if along_x:
            line = y1 - r if side == "F" else y0 + r
            span = (x0 - ext, x1 + ext)
        else:
            line = x0 + r if side == "L" else x1 - r
            span = (y0 - ext, y1 + ext)
        for i in range(i0, i1):
            zc = zb + (i + 0.5) * sp if along_x else zb + (i + 1) * sp
            holes = [(s0, s1) for s0, s1, z0, z1 in snapped.get(side, []) if z0 < zc < z1]
            for s0, s1, f0, f1 in _cut(span, holes):
                e0 = rnd.uniform(-0.25, 0.15) if f0 else 0.0
                e1 = rnd.uniform(-0.15, 0.25) if f1 else 0.0
                rr = r * rnd.uniform(0.96, 1.04)
                if along_x:
                    log_seg(a, key, (s0 + e0, line, zc), (s1 + e1, line, zc), rr, cap0=f0, cap1=f1)
                else:
                    log_seg(a, key, (line, s0 + e0, zc), (line, s1 + e1, zc), rr, cap0=f0, cap1=f1)
        if sill_fill and i0 == 0 and not along_x:
            # demi-rondin plat sous le 1er rang des cotes (les cotes commencent un demi-pas plus haut)
            t0, t1 = (x0, x0 + 2 * r) if side == "L" else (x1 - 2 * r, x1)
            g = a.group
            a.group = None
            a.bx("Timber", (t0, y0 + 0.02, zb), (t1, y1 - 0.02, zb + sp - r + 0.15))
            a.group = g
    return snapped


def open_frame(a, face, plane, depth, s0, s1, z0, z1, kind="window", trim="WoodLight", glass="Glass", leaf="Timber",
               cross=True, snow=True, tr=0.35):
    """Encadrement d'une ouverture dans un mur epais (depth vers l'interieur) : jambages, linteau, appui enneige,
    vitre a croisillon (kind="window") ou vantail en planches (kind="door"). Les jambages cachent les bouts de rondins."""
    fb = V.fbox
    fb(a, trim, face, plane, s0 - tr, s0, 0.18, -depth - 0.05, z0 - 0.05, z1 + 0.05, grain="z")
    fb(a, trim, face, plane, s1, s1 + tr, 0.18, -depth - 0.05, z0 - 0.05, z1 + 0.05, grain="z")
    fb(a, trim, face, plane, s0 - tr - 0.2, s1 + tr + 0.2, 0.25, -depth - 0.05, z1, z1 + tr + 0.05)
    if snow:
        fb(a, "Snow", face, plane, s0 - tr - 0.15, s1 + tr + 0.15, 0.05, 0.3, z1 + tr + 0.05, z1 + tr + 0.22)
    if kind == "window":
        fb(a, trim, face, plane, s0 - tr - 0.15, s1 + tr + 0.15, 0.55, -depth - 0.05, z0 - 0.4, z0, )
        if snow:
            fb(a, "Snow", face, plane, s0 - tr - 0.1, s1 + tr + 0.1, 0.1, 0.52, z0, z0 + 0.18)
        pm = -depth * 0.45
        fb(a, glass, face, plane, s0, s1, pm + 0.04, pm - 0.04, z0, z1)
        if cross:
            sm = (s0 + s1) / 2
            fb(a, trim, face, plane, sm - 0.09, sm + 0.09, pm + 0.14, pm + 0.04, z0, z1, grain="z")
            zm = z0 + (z1 - z0) * 0.58
            fb(a, trim, face, plane, s0, s1, pm + 0.14, pm + 0.04, zm - 0.08, zm + 0.08)
    else:
        pm = -depth * 0.35
        n = max(3, int(round((s1 - s0) / 1.1)))
        bw = (s1 - s0) / n
        for i in range(n):
            fb(a, leaf, face, plane, s0 + i * bw + 0.03, s0 + (i + 1) * bw - 0.03, pm, pm - 0.25, z0, z1, grain="z")
        for zz in (z0 + 1.0, z1 - 1.4):
            fb(a, "Iron", face, plane, s0 + 0.1, s0 + (s1 - s0) * 0.7, pm + 0.06, pm, zz, zz + 0.18)
        fb(a, "Iron", face, plane, s1 - 0.65, s1 - 0.4, pm + 0.2, pm, z0 + 3.3, z0 + 3.9)
        fb(a, glass, face, plane, (s0 + s1) / 2 - 0.6, (s0 + s1) / 2 + 0.6, pm + 0.03, pm - 0.01, z1 - 2.4, z1 - 1.4)


def quad_slab(a, key, pts, t, up=(0, 0, 1), grain=None, bevel=0.0, smooth=False):
    """Dalle : 4 points (dessous) extrudes de t selon la normale cote `up`. Renvoie les sommets."""
    p = [Vector(q) for q in pts]
    n = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
    if n.dot(Vector(up)) < 0:
        n = -n
    b = a.bm(key)
    lo = [b.verts.new(q) for q in p]
    hi = [b.verts.new(q + n * t) for q in p]
    b.faces.new(lo)
    b.faces.new(list(reversed(hi)))
    for i in range(4):
        j = (i + 1) % 4
        b.faces.new((lo[i], lo[j], hi[j], hi[i]))
    vs = lo + hi
    if grain is not None:
        a.tag(key, vs, Vector(grain))
    if bevel or smooth:
        vs = a._piece(b, vs, smooth, bevel)
    return vs


def gable_roof(a, axis, u0, u1, vc, half, z_wall, pitch, ov_e=2.5, ov_g=2.5, th=0.7, snow=0.8, deck="WoodLight",
               fascia="Timber", snow_key="Snow", icicles=True, ice_n=None, sides=(-1, 1), seed=0, ridge_snow=True):
    """Toit a deux pans enneige. axis = "X" (faitage le long de X) ou "Y". u = le long du faitage ([u0 ; u1] = murs),
    v = en travers (vc = faitage, half = demi-portee aux faces exterieures des murs), z_wall = dessous du voligeage a
    l'aplomb des murs. Voligeage `deck` (dessous visible), rives `fascia`, neige arrondie, faitiere, glacons.
    Renvoie dict(ridge, eave, top, z_under(v), z_top(v))."""
    tp = math.tan(R(pitch))
    cp = math.cos(R(pitch))

    def P(u, v, z):
        return Vector((u, v, z)) if axis == "X" else Vector((v, u, z))

    ridge = z_wall + half * tp
    eave = z_wall - ov_e * tp
    ua, ub = u0 - ov_g, u1 + ov_g
    tv = th / cp
    sv = snow / cp
    for s in sides:
        ve = vc + s * (half + ov_e)
        # voligeage : dessous du faitage au bord d'egout
        pts = [P(ua, vc, ridge), P(ub, vc, ridge), P(ub, ve, eave), P(ua, ve, eave)]
        quad_slab(a, deck, pts, th, grain=P(1, 0, 0) - P(0, 0, 0))
        # rives (planches de bord) le long de l'egout et des pignons
        for uu in (ua, ub):
            q = [P(uu - 0.2, vc, ridge + 0.05), P(uu + 0.2, vc, ridge + 0.05), P(uu + 0.2, ve, eave + 0.05),
                 P(uu - 0.2, ve, eave + 0.05)]
            quad_slab(a, fascia, [x - Vector((0, 0, 0.55)) for x in q], th + 0.55,
                      grain=(P(0, s, -tp) - P(0, 0, 0)))
        # neige : decalee au-dessus du voligeage, debord arrondi
        zt = tv
        sn = [P(ua + 0.1, vc, ridge + zt), P(ub - 0.1, vc, ridge + zt), P(ub - 0.1, ve + s * 0.15, eave + zt - 0.15 * tp),
              P(ua + 0.1, ve + s * 0.15, eave + zt - 0.15 * tp)]
        quad_slab(a, snow_key, sn, snow, bevel=0.22, smooth=True)
        if icicles:
            n = ice_n or max(4, int((ub - ua) / 2.2))
            rnd = random.Random(seed * 7 + (s > 0))
            for i in range(n):
                t = (i + 0.5) / n
                uu = ua + 0.6 + (ub - ua - 1.2) * t
                h = 1.25 * (0.4 + 0.6 * rnd.random())
                c = P(uu, ve + s * 0.05, eave - 0.02)
                a.cone("SnowShade", 0.14, h, tuple(c), rot=(R(180), 0, 0), seg=5, smooth=True)
    if ridge_snow and len(sides) == 2:
        cap_r = (tv + sv) * 0.62
        c0 = P(ua + 0.1, vc, ridge + tv + sv * 0.55)
        c1 = P(ub - 0.1, vc, ridge + tv + sv * 0.55)
        log_seg(a, snow_key, c0, c1, cap_r, seg=10)
    return dict(ridge=ridge, eave=eave, tp=tp, top=ridge + tv + sv,
                z_under=lambda v: ridge - abs(v - vc) * tp, z_top=lambda v: ridge + tv + sv - abs(v - vc) * tp)


def plank_gable(a, face, plane, sc, half, z0, pitch, t=0.5, key="WoodDark", z_cut=None):
    """Pignon triangulaire en planches verticales (fil vertical) dans le plan d'une facade ; base a z0, demi-portee half.
    z_cut : coupe le sommet (pignon partiellement cache par un toit plus bas)."""
    tp = math.tan(R(pitch))
    top = z0 + half * tp
    prof = [(sc - half, z0), (sc + half, z0), (sc, top)]
    if z_cut and z_cut < top:
        w = (z_cut - z0) / tp
        prof = [(sc - half, z0), (sc + half, z0), (sc + half - w, z_cut), (sc - half + w, z_cut)]
    b = a.bm(key)
    p0 = [b.verts.new(V.wp(face, plane, s, 0.0, z)) for s, z in prof]
    p1 = [b.verts.new(V.wp(face, plane, s, -t, z)) for s, z in prof]
    b.faces.new(p0)
    b.faces.new(list(reversed(p1)))
    n = len(prof)
    for i in range(n):
        j = (i + 1) % n
        b.faces.new((p0[i], p0[j], p1[j], p1[i]))
    a.tag(key, p0 + p1, Vector((0, 0, 1)))
    return top


def stone_ring(a, x0, x1, y0, y1, z0, z1, t, key="Stone", gaps=None):
    """Mur de pierre en anneau (faces exterieures [x0 ; x1] x [y0 ; y1], epaisseur t). gaps : {cote: [(s0, s1)]}."""
    gaps = gaps or {}
    runs = {"F": (x0, x1, y1 - t, y1), "B": (x0, x1, y0, y0 + t), "L": (y0 + t, y1 - t, x0, x0 + t),
            "R": (y0 + t, y1 - t, x1 - t, x1)}
    for side, (s0, s1, p0, p1) in runs.items():
        for a0, a1, _, _ in _cut((s0, s1), gaps.get(side, [])):
            if side in "FB":
                a.bx(key, (a0, p0, z0), (a1, p1, z1))
            else:
                a.bx(key, (p0, a0, z0), (p1, a1, z1))


def holed_wall(a, key, face, plane, s0, s1, z0, z1, t, holes, grain="s"):
    """Mur plein d'epaisseur t (vers l'interieur) de s0 a s1, z0 a z1, perce de trous [(h0, h1, hz0, hz1)]."""
    hs = sorted(holes)
    cur = s0
    for h0, h1, hz0, hz1 in hs:
        if h0 > cur + 0.01:
            V.fbox(a, key, face, plane, cur, h0, 0.0, -t, z0, z1, grain=grain)
        if hz0 > z0 + 0.01:
            V.fbox(a, key, face, plane, h0, h1, 0.0, -t, z0, hz0, grain=grain)
        if hz1 < z1 - 0.01:
            V.fbox(a, key, face, plane, h0, h1, 0.0, -t, hz1, z1, grain=grain)
        cur = h1
    if s1 > cur + 0.01:
        V.fbox(a, key, face, plane, cur, s1, 0.0, -t, z0, z1, grain=grain)


def carved_board(a, x, y, z, along_x, key="WoodLight", h=1.0):
    """Planche de garde-corps decoupee (Art Bible §40 : jours en losange entre deux planches voisines)."""
    prof = [(-0.45, 0.0), (0.45, 0.0), (0.45, 1.0 * h), (0.2, 1.45 * h), (0.45, 1.9 * h), (0.45, 2.8 * h),
            (-0.45, 2.8 * h), (-0.45, 1.9 * h), (-0.2, 1.45 * h), (-0.45, 1.0 * h)]
    a.prism(key, prof, 0.18, (x, y, z), rot=(0, 0, 0 if along_x else R(90)))


def carved_rail(a, p0, p1, z, step=1.25, h=1.0, snow=True):
    """Garde-corps a planches decoupees de p0 a p1 (le long de X ou de Y), lisse haute enneigee, poteaux aux bouts."""
    p0, p1 = Vector(p0), Vector(p1)
    along_x = abs(p1.x - p0.x) > abs(p1.y - p0.y)
    L = (p1 - p0).length
    n = max(1, int(L / step))
    for i in range(n):
        q = p0.lerp(p1, (i + 0.5) / n)
        carved_board(a, q.x, q.y, z, along_x, h=h)
    zt = z + 2.8 * h
    if along_x:
        a.bx("WoodLight", (min(p0.x, p1.x), p0.y - 0.3, zt), (max(p0.x, p1.x), p0.y + 0.3, zt + 0.32), grain=(1, 0, 0))
        if snow:
            a.bx("Snow", (min(p0.x, p1.x) + 0.05, p0.y - 0.27, zt + 0.32), (max(p0.x, p1.x) - 0.05, p0.y + 0.27, zt + 0.5))
    else:
        a.bx("WoodLight", (p0.x - 0.3, min(p0.y, p1.y), zt), (p0.x + 0.3, max(p0.y, p1.y), zt + 0.32), grain=(0, 1, 0))
        if snow:
            a.bx("Snow", (p0.x - 0.27, min(p0.y, p1.y) + 0.05, zt + 0.32), (p0.x + 0.27, max(p0.y, p1.y) - 0.05, zt + 0.5))
    for q in (p0, p1):
        a.bx("Timber", (q.x - 0.35, q.y - 0.35, z), (q.x + 0.35, q.y + 0.35, zt + 0.6))


def snowshoe(a, c, ang=0.0, tilt=0.0, s=1.0, frame="Timber", web="Rope"):
    """Raquette a neige traditionnelle (cadre ovale de bois, tressage) ; c = centre ; ang autour de Z, tilt autour de X."""
    rot = (tilt, 0, ang)
    a.cyl(frame, 0.62 * s, 0.14 * s, c, rot=rot, seg=10, scale=(1, 2.1, 1), base=False, smooth=False)
    M = Matrix.Rotation(ang, 3, "Z") @ Matrix.Rotation(tilt, 3, "X")
    c2 = Vector(c) + M @ Vector((0, 0, 0.0))
    a.cyl(web, 0.5 * s, 0.18 * s, tuple(c2), rot=rot, seg=10, scale=(1, 2.05, 1), base=False, smooth=False)
    tail = Vector(c) + M @ Vector((0, -1.55 * s, 0))
    a.box(frame, (0.16 * s, 0.7 * s, 0.12 * s), tuple(tail), rot=rot)


# =========================================================================================================
# RENDUS
def tinted_pbr(root, key, tint):
    """Materiau PBR d'apercu (scan Poly Haven deja envoye) teinte par multiplication (= SurfaceAppearance.Color)."""
    m = V.make_pbr(root, key)
    m.name = f"M_{key}_tint_{tint}"
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    link = next(l for l in nt.links if l.to_node == bsdf and l.to_socket.name == "Base Color")
    src = link.from_socket
    nt.links.remove(link)
    mul = nt.nodes.new("ShaderNodeVectorMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = K.hex_rgb(tint)
    nt.links.new(src, mul.inputs[0])
    nt.links.new(mul.outputs[0], bsdf.inputs["Base Color"])
    return m


_PAL_CACHE = {}


def apply_palette(root, objs, palette):
    """Palette d'un style (apercu Blender) : palette = [dict(match, color?, tint?, maps?, hide?)] ; la 1re regle qui
    correspond au nom de la MeshPart gagne. tint : teinte (multiplication) d'une piece texturee ; maps : cle dont on
    reprend les images (ex. WoodLight pour eclaircir un bois sombre) ; color : couleur unie ; hide : piece cachee."""
    for o in objs:
        k = o.name.split(".")[0].rsplit("_", 1)[-1]
        for rule in palette:
            if rule["match"] in o.name.split(".")[0] + "_":
                if rule.get("hide"):
                    o.hide_render = True
                elif rule.get("tint") and k in V.TEX:
                    k2 = rule.get("maps", k)
                    ck = (k2, rule["tint"])
                    if ck not in _PAL_CACHE or _PAL_CACHE[ck].name not in bpy.data.materials:
                        _PAL_CACHE[ck] = tinted_pbr(root, k2, rule["tint"])
                    o.data.materials[0] = _PAL_CACHE[ck]
                elif rule.get("color"):
                    o.data.materials[0] = V.simple_mat(f"M_pal_{rule['color']}", rule["color"],
                                                       0.25 if k == "Glass" else 0.85,
                                                       emit=0.6 if k in ("Glass", "Light") else 0.0)
                break


_ORIG = {}


def base_materials(root, objs):
    """Materiaux d'apercu de base. Retient le materiau d'origine de chaque objet au 1er appel et le remet ensuite :
    une palette de style (couleur unie) ne deborde plus sur les planches suivantes."""
    for o in objs:
        if o.type != "MESH" or not o.data.materials:
            continue
        p = o.as_pointer()
        if p not in _ORIG:
            _ORIG[p] = o.data.materials[0]
        elif _ORIG[p] is not None and _ORIG[p].name in bpy.data.materials:
            o.data.materials[0] = _ORIG[p]
    S.preview_materials(root, objs)
    for o in objs:
        k = o.name.split(".")[0].rsplit("_", 1)[-1]
        if k == "Light":
            o.data.materials[0] = V.simple_mat("M_Light_glow", "FFB65C", 0.3, emit=2.0)
        elif k == "Glow":
            o.data.materials[0] = V.simple_mat("M_Glow_glow", "6FD0FF", 0.3, emit=1.6)
        elif k == "Anchor":
            o.hide_render = True


def shot(sc, mn, mx, out, label=None, res=(900, 640), samples=32, direction=(0.9, 1.4, 0.75), lens=40, zoom=1.0,
         margin=1.0):
    """Une image : camera cadrant la boite (studs), etiquette facultative."""
    for ob in [o for o in sc.objects if o.type == "CAMERA" or o.name.startswith("Label")]:
        bpy.data.objects.remove(ob)
    S._scene_ready(sc, res, samples)
    cam = K.frame_camera(sc, Vector(mn) * U, Vector(mx) * U, direction=direction, lens=lens, margin=margin,
                         aspect=res[0] / res[1])
    c = (Vector(mn) + Vector(mx)) * U / 2
    cam.location = c + (cam.location - c) / zoom
    if label:
        S.label(sc, label, res[0] / res[1])
    K.render_to(sc, out)
    for ob in [o for o in sc.objects if o.name.startswith("Label")]:
        bpy.data.objects.remove(ob)
    return out


def show_only(all_objs, visible):
    vis = set(id(o) for o in visible)
    for o in all_objs:
        o.hide_render = id(o) not in vis or o.name.split(".")[0].endswith("_Anchor")


def import_piece(root, rel, coll, hidden=True):
    objs = S.import_fbx_piece(root, rel, coll)
    for o in objs:
        o.hide_render = hidden or o.name.split(".")[0].endswith("_Anchor")
    return objs


def place_items(root, coll, items, cache):
    """Compose une liste de pieces de kit (FBX du depot) : items = [dict(asset, fbx, pos (studs Blender), rotz (deg),
    recolor {cle: hex})]. Renvoie les copies (rendu seulement)."""
    out = []
    for it in items:
        rel = it["fbx"]
        if rel not in cache:
            if not os.path.exists(os.path.join(root, rel)):
                print("MISSING", rel, flush=True)
                cache[rel] = []
            else:
                cache[rel] = import_piece(root, rel, coll)
        cps = S.place_copy(cache[rel], coll, it["pos"], it.get("rotz", 0.0))
        rc = it.get("recolor") or {}
        for c in cps:
            k = c.name.split(".")[0].rsplit("_", 1)[-1]
            if k in rc:
                c.data = c.data.copy()
                if k in V.TEX:   # teinte = multiplication : on part du bois clair (rough_wood) pour pouvoir eclaircir
                    c.data.materials[0] = tinted_pbr(root, k if k == "Stone" else "WoodLight", rc[k])
                else:
                    c.data.materials[0] = V.simple_mat(f"M_rc_{rc[k]}", rc[k], 0.8)
        out.extend(cps)
    return out


def items_json(items):
    """Liste de pieces de kit -> contrat pour le code (repere Roblox du pivot du chalet, rotation autour de Y)."""
    return [dict(asset=it["asset"], pos=[round(c, 3) for c in V.rb(it["pos"])], rotY=it.get("rotz", 0.0),
                 recolor=it.get("recolor") or {}) for it in items]


# =========================================================================================================
# Fiche d'import : sections communes aux chalets 2 et 3 (contrat des styles)
def style_sections(chalet_label, json_rel, pieces, ext_styles, int_styles, box_min, box_max, extra=None):
    """Sections de fiche (titre, lignes) decrivant le contrat d'assemblage et des styles pour le code (Lead Luau)."""
    from collections import Counter
    bmn, bmx = V.rb(box_min), V.rb(box_max)
    size = (box_max[0] - box_min[0], box_max[2] - box_min[2], box_max[1] - box_min[1])
    out = []
    L = [f"Tous les morceaux et habillages du {chalet_label} ont **le même pivot** : leur repère `_Anchor` (2 micro-tétraèdres, "
         f"MeshPart `<Modèle>_Anchor`, à rendre invisible et non collisionnable) force une boîte commune de "
         f"{V.fr(size[0])} × {V.fr(size[1])} × {V.fr(size[2])} studs (Roblox, de {V.frv(bmn)} à {V.frv(bmx)} autour du pivot). "
         "Le code pose donc **chaque** modèle avec le même `PivotTo(cfChalet)` : aucun décalage à calculer.",
         "Ordre d'achat : " + " → ".join(f"`{p}`" for p in pieces) + ".",
         f"Contrat lisible par le code : `{json_rel}` (pièces, boîte, chantier, styles, listes de meubles).",
         "Façade (LookVector du pivot) = −Z Roblox ; positions des repères et des meubles dans le repère du pivot, en studs."]
    if extra:
        L += extra
    out.append(("Contrat d'assemblage", ["- " + x for x in L]))
    L = ["Un style extérieur = une **palette** (règles appliquées aux MeshParts des morceaux posés) + un **habillage** facultatif "
         "(Model posé au même CFrame) + d'éventuels morceaux cachés ou soulevés.",
         "Règles de palette, dans l'ordre, **la 1re qui correspond gagne** : `match` est cherché (recherche simple, "
         "`string.find(nom .. \"_\", match, 1, true)`) dans le nom de la MeshPart suivi de `_` :",
         "- `tint` : `SurfaceAppearance.Color` (multiplie la texture) pour une pièce texturée ; **non vérifié dans Studio** "
         "(à contrôler en qualité haute et basse, sinon repli sur `Part.Color` + matière Wood) ;",
         "- `maps` : reprendre les images d'une autre clé (ex. `WoodLight` = rough_wood, bois clair) avant la teinte, pour "
         "éclaircir un bois sombre ;",
         "- `color` : `Part.Color` d'une pièce unie ; `hide` : `Transparency = 1`, `CanCollide`/`CanQuery` faux.",
         "", "| Style | Gratuit | Habillage | Morceaux cachés | Toit soulevé (studs) | Règles de palette |",
         "|---|---|---|---|---|---|"]
    for s in ext_styles:
        rules = "<br>".join(f"`{r['match']}` → " + ", ".join(f"{k} {v}" for k, v in r.items() if k != "match")
                            for r in s["palette"]) or "—"
        L.append(f"| {s['name']} (`{s['id']}`) | {'oui' if s['free'] else 'non'} | "
                 f"{('`' + s['overlay'] + '`') if s['overlay'] else '—'} | "
                 f"{', '.join('`' + h + '`' for h in s.get('hidePieces', [])) or '—'} | {V.fr(s.get('roofLift', 0) or 0)} "
                 f"| {rules} |")
    out.append(("Styles extérieurs", L))
    L = ["Un style intérieur = une liste de pièces du **kit intérieur existant** (lots B et C, `MET_KitIn_*`, déjà exportées) "
         "posées dans le repère du pivot (`pos` en studs Roblox, `rotY` en degrés autour de Y), avec recoloration par clé "
         "(`recolor` : pour une clé texturée, images de `WoodLight` + `SurfaceAppearance.Color` ; sinon `Part.Color`) et une "
         "palette facultative du plancher. Changer de style = détruire la liste précédente, poser la nouvelle.", ""]
    for s in int_styles:
        cnt = Counter(it["asset"] for it in s["items"])
        pal = ("; palette : " + ", ".join(f"`{r['match']}` → {r.get('tint') or r.get('color')}" for r in s["palette"])
               if s["palette"] else "")
        L.append(f"- **{s['name']}** (`{s['id']}`, {'gratuit' if s['free'] else 'payant'}, {len(s['items'])} pièces{pal}) : "
                 + ", ".join(f"{n} × `{a}`" for a, n in cnt.items()) + ".")
    out.append(("Styles intérieurs", L))
    return out
