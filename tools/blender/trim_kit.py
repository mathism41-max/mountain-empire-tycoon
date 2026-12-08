# trim_kit.py : detail « Embellir » des batiments (DEC-070, docs/design/VILLAGE_EMBELLIR.md §5), Blender 5.3 headless.
# Proprietaire : art-blender-artist. Utilise par tools/blender/model_embellir_*.py et model_village_rescue_levels.py.
#
# Regles des modeles `_Trim` (spec §5) : modele ADDITIF pose par-dessus le batiment fini, meme pivot et meme boite
# `_Anchor` ; au plus 3 MeshParts visibles : `_WoodLight` (bois clair texture rough_wood, deja envoye), `_Snow`, et
# `_Garland_Light` (ampoules Neon #FFB65C, aucune PointLight). Constructions en STUDS dans le repere du batiment
# (village_kit : +Y Blender = facade = -Z Roblox). Rien n'est copie d'un autre jeu.
import math
from mathutils import Vector

import village_kit as V
from met_kit import R

WOOD = "WoodLight"
SNOW = "Snow"


# ------------------------------------------------------------------------------------------------ primitives legeres
def bulb(a, c, r=0.2, group="Garland"):
    """Ampoule octaedre (8 triangles), cle Light, groupe nomme (piece <Modele>_Garland_Light)."""
    g = a.group
    a.group = group
    x, y, z = c
    h = r * 1.35
    v = [(x + r, y, z), (x, y + r, z), (x - r, y, z), (x, y - r, z), (x, y, z + h), (x, y, z - h)]
    a.faces("Light", v, [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (1, 0, 5), (2, 1, 5), (3, 2, 5), (0, 3, 5)])
    a.group = g
    return tuple(c)


def bulbs(a, p0, p1, n, sag=0.0, r=0.2, group="Garland"):
    """n ampoules regulierement espacees de p0 a p1 (bouts exclus), chainette facultative."""
    p0, p1 = Vector(p0), Vector(p1)
    out = []
    for i in range(n):
        t = (i + 0.5) / n
        p = p0.lerp(p1, t)
        p.z -= sag * 4 * t * (1 - t)
        out.append(bulb(a, tuple(p), r, group))
    return out


def tri_prism(a, key, pts, nrm, t):
    """Triangle (3 points) extrude de t le long de nrm (8 triangles)."""
    h = Vector(nrm).normalized() * (t / 2)
    pts = [Vector(p) for p in pts]
    v = [tuple(p + h) for p in pts] + [tuple(p - h) for p in pts]
    a.faces(key, v, [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)])


def pillow(a, p0, p1, w, h, key=SNOW):
    """Bourrelet de neige arrondi (profil a 5 points, 16 triangles) le long d'une ligne horizontale p0 -> p1."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    d.z = 0
    d.normalize()
    lat = d.cross(Vector((0, 0, 1))).normalized()
    prof = [(-w / 2, 0.0), (w / 2, 0.0), (w / 2 * 0.8, h * 0.62), (0.0, h), (-w / 2 * 0.8, h * 0.62)]
    v = [tuple(p + lat * l + Vector((0, 0, z))) for p in (p0, p1) for l, z in prof]
    n = len(prof)
    faces = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    a.faces(key, v, faces)


def snow_slab(a, size, c, rot):
    """Plaque de neige posee sur un pan incline (12 triangles)."""
    a.box(SNOW, size, c, rot=rot)


def drift(a, c, sx, sy, h, key=SNOW):
    """Congere basse (tronc de cone a 8 pans, 28 triangles)."""
    a.cone(key, 1.0, h, c, seg=8, scale=(sx, sy, 1.0), rtop=0.42, smooth=True)


def icicles(a, p0, p1, n, hmax=1.0, seed=0.0, r=0.12, key=SNOW):
    """Glacons a 4 pans (6 triangles chacun) sous une rive, de p0 a p1."""
    p0, p1 = Vector(p0), Vector(p1)
    for i in range(n):
        t = (i + 0.5) / n
        h = hmax * (0.45 + 0.55 * abs(math.sin(7.3 * i + seed)))
        a.cone(key, r, h, tuple(p0.lerp(p1, t)), rot=(R(180), 0, 0), seg=4, smooth=False)


def finial(a, x, y, z, h=1.2, key=WOOD, tip=1.0):
    """Epi de faitage : montant et pointe (18 triangles) ; tip = echelle de la pointe."""
    a.box(key, (0.24 * tip, 0.24 * tip, h), (x, y, z + h / 2), grain=(0, 0, 1))
    a.cone(key, 0.3 * tip, 0.55 * tip, (x, y, z + h), seg=4, twist=R(45), smooth=False)


# ------------------------------------------------------------------------------------------------ bois decoupe
def lace(a, p0, p1, n, depth=0.6, t=0.16, board=0.45, key=WOOD, teeth_down=True):
    """Planche de rive decoupee (lambrequin) : planche de p0 a p1 et n dents pendantes. Renvoie le bas des dents."""
    p0, p1 = Vector(p0), Vector(p1)
    d = (p1 - p0).normalized()
    a.beam(key, tuple(p0), tuple(p1), t, board)
    ref = Vector((0, 0, 1)) if abs(d.z) < 0.95 else Vector((1, 0, 0))
    side = d.cross(ref).normalized()
    up = side.cross(d).normalized()
    off = -up * (board / 2 - 0.02)
    for i in range(n):
        q0 = p0.lerp(p1, i / n) + off
        q1 = p0.lerp(p1, (i + 1) / n) + off
        tip = p0.lerp(p1, (i + 0.5) / n) + off + (Vector((0, 0, -depth)) if teeth_down else -up * depth)
        tri_prism(a, key, [q0, q1, tip], side, t)
    return off.z - depth


def batten(a, face, plane, lo, hi, z0, z1, p=0.22, key=WOOD):
    """Echarpe en diagonale (Z de volet) sur un panneau de la facade, de (lo, z0) a (hi, z1)."""
    q0 = V.wp(face, plane, lo + 0.2, p + 0.06, z0 + 0.35)
    q1 = V.wp(face, plane, hi - 0.2, p + 0.06, z1 - 0.35)
    a.beam(key, tuple(q0), tuple(q1), 0.12, 0.28)


def shutters_open(a, face, plane, s, z0, w, h, sw=None, key=WOOD):
    """Volets ouverts rabattus contre le mur de part et d'autre d'une fenetre, avec echarpe (48 triangles)."""
    sw = sw or w / 2
    for sg in (-1, 1):
        lo, hi = sorted((s + sg * (w / 2 + 0.3), s + sg * (w / 2 + 0.3 + sw)))
        V.fbox(a, key, face, plane, lo, hi, 0.02, 0.22, z0 - 0.02, z0 + h + 0.02, grain="z")
        batten(a, face, plane, lo, hi, z0, z0 + h, key=key)


def shutters_closed(a, face, plane, s, z0, w, h, key=WOOD):
    """Volets fermes (2 battants) avec echarpes, devant un mur plein : faux jour de cabane (48 triangles)."""
    for lo, hi in ((s - w / 2, s - 0.03), (s + 0.03, s + w / 2)):
        V.fbox(a, key, face, plane, lo, hi, 0.05, 0.24, z0, z0 + h, grain="z")
        batten(a, face, plane, lo, hi, z0, z0 + h, p=0.24, key=key)


def muntins(a, face, plane, s, z0, w, h, xs=(), zs=(), key=WOOD, p0=0.18, p1=0.32, t=0.13):
    """Petits-bois poses sur une vitre : xs = fractions de largeur (-0,5..0,5), zs = fractions de hauteur (0..1)."""
    for f in xs:
        x = s + f * w
        V.fbox(a, key, face, plane, x - t / 2, x + t / 2, p0, p1, z0, z0 + h, grain="z")
    for f in zs:
        z = z0 + f * h
        V.fbox(a, key, face, plane, s - w / 2, s + w / 2, p0, p1, z - t / 2, z + t / 2)


def lintel(a, face, plane, s, z, w, key=WOOD, snow=True, depth=0.5, hgt=0.5):
    """Linteau de bois en saillie au-dessus d'une baie (z = dessous), bourrelet de neige dessus."""
    V.fbox(a, key, face, plane, s - w / 2, s + w / 2, 0.0, depth, z, z + hgt)
    if snow:
        pillow(a, V.wp(face, plane, s - w / 2 + 0.1, depth * 0.55, z + hgt), V.wp(face, plane, s + w / 2 - 0.1, depth * 0.55, z + hgt),
               depth * 0.85, 0.28)


def flower_box(a, face, plane, s, z_top, w, depth=0.95, hgt=0.65, key=WOOD, p_snow=None):
    """Jardiniere de bois remplie de neige, accrochee sous un appui (28 triangles)."""
    V.fbox(a, key, face, plane, s - w / 2, s + w / 2, 0.0, depth, z_top - hgt, z_top)
    ps = depth * 0.55 if p_snow is None else p_snow
    pillow(a, V.wp(face, plane, s - w / 2 + 0.12, ps, z_top), V.wp(face, plane, s + w / 2 - 0.12, ps, z_top),
           min(depth * 0.8, 2 * (depth - ps) * 0.95), 0.3)


def balcony_f(a, x0, x1, yw, depth, zd, h=2.8, plank=0.7, gap=0.45, key=WOOD, brackets=None, snow=True,
              returns=True, bracket_drop=1.5):
    """Balcon de facade (+Y) de x0 a x1 : platelage, poteaux, lisses, planches decoupees, retours, consoles, neige.
    Renvoie (y avant, z de la lisse haute)."""
    y1 = yw + depth
    a.bx(key, (x0, yw, zd - 0.3), (x1, y1, zd), grain=(1, 0, 0))
    for x in (x0 + 0.2, x1 - 0.2):
        a.bx(key, (x - 0.2, y1 - 0.4, zd), (x + 0.2, y1, zd + h + 0.12), grain=(0, 0, 1))
    a.bx(key, (x0, y1 - 0.45, zd + h - 0.25), (x1, y1 + 0.05, zd + h), grain=(1, 0, 0))
    a.bx(key, (x0 + 0.4, y1 - 0.34, zd + 0.12), (x1 - 0.4, y1 - 0.16, zd + 0.36), grain=(1, 0, 0))
    L = x1 - x0 - 0.8
    n = max(1, int((L + gap) / (plank + gap)))
    step = L / n
    for i in range(n):
        cx = x0 + 0.4 + step * (i + 0.5)
        a.bx(key, (cx - plank / 2, y1 - 0.3, zd + 0.36), (cx + plank / 2, y1 - 0.2, zd + h - 0.25), grain=(0, 0, 1))
    if returns:
        for x in (x0 + 0.2, x1 - 0.2):
            a.bx(key, (x - 0.16, yw, zd + h - 0.22), (x + 0.16, y1 - 0.4, zd + h - 0.02), grain=(0, 1, 0))
            a.bx(key, (x - 0.06, yw + 0.3, zd + 0.36), (x + 0.06, y1 - 0.5, zd + h - 0.25), grain=(0, 0, 1))
    for x in (brackets if brackets is not None else (x0 + 0.5, x1 - 0.5)):
        a.beam(key, (x, yw + 0.05, zd - 0.3 - bracket_drop), (x, y1 - 0.35, zd - 0.25), 0.28, 0.32)
    if snow:
        pillow(a, (x0 + 0.05, y1 - 0.2, zd + h), (x1 - 0.05, y1 - 0.2, zd + h), 0.48, 0.26)
        pillow(a, (x0 + 0.5, y1 - 0.75, zd), (x1 - 0.5, y1 - 0.75, zd), 0.6, 0.22)
    return y1, zd + h


def rafters(a, pts, w=0.3, h=0.45, key=WOOD):
    """Abouts de chevrons : liste de (p_dedans, p_bout) (dessus de chaque piece = sous-face du toit)."""
    for p0, p1 in pts:
        a.beam(key, tuple(p0), tuple(p1), w, h)


def corbel(a, x, yw, z_top, depth=0.55, hgt=0.7, t=0.42, key=WOOD):
    """Console triangulaire sous un bandeau de facade (+Y)."""
    tri_prism(a, key, [(x, yw, z_top), (x, yw, z_top - hgt), (x, yw + depth, z_top)], (1, 0, 0), t)


def chimney_hat(a, x, y, z, w, key=WOOD):
    """Chapeau de cheminee en bois a deux pans sur montants, neige au faitage."""
    for sx in (-1, 1):
        a.bx(key, (x + sx * (w / 2 - 0.12) - 0.12, y - 0.12, z), (x + sx * (w / 2 - 0.12) + 0.12, y + 0.12, z + 0.65),
             grain=(0, 0, 1))
    th = R(30)
    for sx in (-1, 1):
        a.box(key, (w * 0.62, w + 0.5, 0.14), (x + sx * w * 0.26, y, z + 0.82), rot=(0, sx * th, 0), grain=(0, 1, 0))
    pillow(a, (x, y - w / 2 - 0.2, z + 0.98), (x, y + w / 2 + 0.2, z + 0.98), 0.55, 0.22)
