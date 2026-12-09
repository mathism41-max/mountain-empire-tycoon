# model_kit_reward.py : KIT DES RECOMPENSES (lot K de l'agent Art permanent, DEC-084, DEC-088, DEC-089 a DEC-091).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_kit_reward.py -- <racine> [--no-render]
# Produit : assets/blender/kit_reward/kit_reward.blend, assets/models/kit_reward/<piece>.fbx (+ _parts.json), planches
#   kit_reward_sheet.png (objets etiquetes, avatar de 5 studs), kit_reward_coffres.png (4 coffres fermes et ouverts),
#   kit_reward_podium.png (podium compose), tools/blender/finish_kit_reward_studio.luau,
#   docs/reports/import-kit-reward-<date>.md, assets/models/kit_reward/kit_summary.json
#
# Commande : lot K de docs/reports/art-inventaire-planches-2026-12-09.md (MaJ 1 et 2, etape U5) :
#  - planche 91 : petit coffre (bois simple), coffre moyen (renforts en fer), grand coffre (dorures et flocon dore) ;
#    le jeu a 4 genres de coffres (Types/Chest.ChestKind, DEC-091) : Pine, Alpine, Summit, Glow (« coffre de l'aurore »,
#    4e coffre sans planche : bois bleu nuit, ferrures d'argent, flocon de cristal de la Lueur, liseres « aurore ») ;
#  - ouverture ANIMABLE : couvercle = groupe `Lid` (pivot `Hinge`), cadenas = groupe `Lock`, lit lumineux a la couleur de
#    la rarete tiree = groupe `Inner` (cle `Rarity`, couleur posee par le code), eclats = groupe `Shards` (cache) ;
#    reperes d'effets : Burst, Reveal, Light, Sparkle_L/R, Lock, Cam ;
#  - planche 42 : podium a 3 marches (chiffres 1, 2, 3 en relief dore), chronometre sur trepied (ecran vierge),
#    3 trophees (or, argent, bronze), table a trophees, barriere de bois. L'arche d'arrivee existe deja
#    (MET_KitSlope_BannerArch_A, MET_Sign_FinishArch_A) : non refaite.
# Aucun texte, logo ni marque (DEC-050) : seuls les chiffres du podium sont modelises (signes universels, pas une marque).
#
# GRILLE (Art Bible §35.1) : pivot au centre, au sol ; l'avant = +Y Blender = -Z Roblox (serrure, chiffres, ecran).
import bpy, sys, os, math, json
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "kit_reward"
PFX = "MET_KitReward_"
LID_OPEN_DEG = 105

KEYS = {
    "Gold": ("E2B03C", "Metal", 0.30, 1.0, False, "or : dorures du grand coffre, chiffres du podium, trophee d'or"),
    "Silver": ("D5DBE3", "Metal", 0.25, 1.0, False, "argent : ferrures du coffre de l'aurore, trophee d'argent"),
    "Bronze": ("B0703A", "Metal", 0.35, 1.0, False, "bronze : trophee de bronze"),
    "WoodRed": ("6E3222", "Wood", 0.60, 0.0, False, "acajou du grand coffre (planche 91)"),
    "NightWood": ("1E2A4A", "Wood", 0.45, 0.0, False, "bois laque bleu nuit du coffre de l'aurore"),
    "Rarity": ("F2EBD3", "Neon", 0.30, 0.0, False, "lit lumineux du coffre : couleur de la rarete tiree, posee par le code"),
    "Aurora": ("59E8B5", "Neon", 0.30, 0.0, False, "liseres « aurore » du coffre de l'aurore (teinte animee par le code)"),
    "Crystal": ("BFE9FF", "Ice", 0.10, 0.0, False, "eclats de cristal (atelier d'eclats) : groupe Shards, cache par defaut"),
    "Display": ("0E0F12", "SmoothPlastic", 0.30, 0.0, False, "ecran noir du chronometre (chiffres en SurfaceGui)"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton : plaques et rivets"),
    "BannerNavy": ("1E3A78", "Fabric", 0.90, 0.0, False, "toile bleu nuit (bandeau de la table a trophees, comme le lot D)"),
}
S.register_keys(KEYS)


def cols(*boxes):
    c = V.Cols()
    for i, (mn, mx) in enumerate(boxes):
        c.add(f"Body_{i + 1}" if len(boxes) > 1 else "Body", mn, mx)
    return c


# =========================================================================================================
# Outils : couvercle bombe (demi-ellipse dans le plan YZ, faitage selon X), tours, chiffres
def ell(Rr, k, zt, phi, off=0.0):
    """Point (y, z) de la demi-ellipse du couvercle (phi = 0 : bord avant +Y ; pi : charniere arriere), decale de `off`
    le long de la normale sortante."""
    p = Vector((Rr * math.cos(phi), k * Rr * math.sin(phi)))
    n = Vector((k * Rr * math.cos(phi), Rr * math.sin(phi)))
    n.normalize()
    q = p + n * off
    return (q.x, zt + q.y)


def ell_normal(Rr, k, phi):
    n = Vector((0.0, k * Rr * math.cos(phi), Rr * math.sin(phi)))
    return n.normalized()


def arc_band(a, key, x0, x1, Rr, k, zt, off0, off1, phi0=0.0, phi1=math.pi, n=10, gap=0.0):
    """Bande courbe (planches du couvercle, cerclages) entre les decalages off0 et off1 de la demi-ellipse."""
    out = []
    for i in range(n):
        pa = phi0 + (phi1 - phi0) * i / n + gap
        pb = phi0 + (phi1 - phi0) * (i + 1) / n - gap
        prof = [ell(Rr, k, zt, pa, off1), ell(Rr, k, zt, pb, off1), ell(Rr, k, zt, pb, off0), ell(Rr, k, zt, pa, off0)]
        out += a.prism_x(key, prof, x0, x1)
    return out


def lid_cap(a, key, x0, x1, Rr, k, zt, off=0.0, m=10):
    prof = [ell(Rr, k, zt, math.pi * i / m, off) for i in range(m + 1)]
    return a.prism_x(key, prof, x0, x1)


def lathe(a, key, prof, seg=12, c=(0.0, 0.0, 0.0)):
    """Solide de revolution d'axe Z (profil (r, z) ferme, de l'axe a l'axe)."""
    b = a.bm(key)
    rings = []
    for r, z in prof:
        if r < 1e-5:
            rings.append([b.verts.new((c[0], c[1], c[2] + z))])
        else:
            rings.append([b.verts.new((c[0] + r * math.cos(2 * math.pi * j / seg), c[1] + r * math.sin(2 * math.pi * j / seg),
                                       c[2] + z)) for j in range(seg)])
    for A, B in zip(rings, rings[1:]):
        if len(A) == 1 and len(B) == 1:
            continue
        for j in range(seg):
            jn = (j + 1) % seg
            if len(A) == 1:
                b.faces.new((A[0], B[j], B[jn]))
            elif len(B) == 1:
                b.faces.new((A[j], A[jn], B[0]))
            else:
                b.faces.new((A[j], A[jn], B[jn], B[j]))
    verts = [v for r in rings for v in r]
    return a._piece(b, verts, True, 0)


# Chiffres en traits (unites : hauteur 1, largeur ~0,6), polylignes dans le plan XZ
def _arc(cx, cz, r, a0, a1, n=8):
    return [(cx + r * math.cos(R(a0 + (a1 - a0) * i / n)), cz + r * math.sin(R(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


DIGITS = {
    "1": [[(0.0, 0.0), (0.0, 1.0)], [(0.0, 1.0), (-0.2, 0.82)], [(-0.22, 0.0), (0.22, 0.0)]],
    "2": [_arc(0.0, 0.70, 0.26, 165, -35, 8) + [(-0.27, 0.0), (0.29, 0.0)]],
    "3": [_arc(0.0, 0.76, 0.22, 150, -90, 8), _arc(0.0, 0.28, 0.28, 90, -150, 9)],
}


def digit(a, key, ch, cx, y, cz, h, stroke=0.15, depth=0.14):
    for line in DIGITS[ch]:
        pts = [Vector((cx - px * h, y + depth / 2, cz + pz * h)) for px, pz in line]  # vu de face, +X est a gauche
        for p0, p1 in zip(pts, pts[1:]):
            d = (p1 - p0).normalized() * stroke * h * 0.5
            a.beam(key, tuple(p0 - d), tuple(p1 + d), depth, stroke * h)


def rivet(a, key, p, normal, r=0.09):
    q = Vector(normal).normalized().to_track_quat("Z", "Y").to_euler()
    a.cone(key, r, r * 0.7, tuple(p), rot=tuple(q), seg=4, smooth=False, twist=R(45))


def spiral_xz(a, key, c, y, r0, r1, a0, turns, w=0.09, seg=8, mirror=1.0):
    pts = []
    for i in range(seg + 1):
        t = i / seg
        ang = a0 + t * turns * 2 * math.pi
        r = r0 + (r1 - r0) * t
        pts.append(Vector((c[0] + mirror * r * math.cos(ang), y, c[1] + r * math.sin(ang))))
    for p0, p1 in zip(pts, pts[1:]):
        a.beam(key, tuple(p0), tuple(p1), 0.07, w)


def snowflake(a, key, L, w=0.12, t=0.08, branches=True, M=None):
    """Flocon a 6 branches dans le plan XY local (z = 0..t), transforme par M."""
    vs = []
    vs += a.cyl(key, 0.2 * L, t, (0, 0, 0), seg=6, smooth=False)
    for j in range(6):
        th = R(90 + 60 * j)
        u = Vector((math.cos(th), math.sin(th), 0))
        vs += a.beam(key, (0, 0, t / 2), tuple(u * L + Vector((0, 0, t / 2))), w, t)
        if branches:
            base = u * (0.55 * L) + Vector((0, 0, t / 2))
            for s in (-1, 1):
                v = Matrix.Rotation(R(s * 45), 3, "Z") @ u
                vs += a.beam(key, tuple(base), tuple(base + v * 0.32 * L), w * 0.8, t)
    if M is not None:
        S.xform(vs, M)
    return vs


def on_lid(Rr, k, zt, phi, lift=0.02):
    """Matrice qui pose un objet construit a plat (plan XY) sur la surface du couvercle a l'angle phi."""
    y, z = ell(Rr, k, zt, phi, lift)
    n = ell_normal(Rr, k, phi)
    alpha = -math.atan2(n.y, n.z)
    return Matrix.Translation(Vector((0.0, y, z))) @ Matrix.Rotation(alpha, 4, "X")


# =========================================================================================================
# 1-4. COFFRES (planche 91 ; 4e genre « Glow » = coffre de l'aurore)
class Chest:
    def __init__(self, W, D, z0, zt, k, wood, trim, inner="Timber", planks=3, lid_planks=5):
        self.W, self.D, self.z0, self.zt, self.k = W, D, z0, zt, k
        self.wood, self.trim, self.inner = wood, trim, inner
        self.planks, self.lid_planks = planks, lid_planks
        self.Rr = D / 2
        self.top = zt + k * self.Rr


def chest_body(a, c, e=0.07, t=0.2):
    W, D, z0, zt = c.W, c.D, c.z0, c.zt
    # caisse creuse (interieur sombre visible a l'ouverture)
    a.bx(c.inner, (-W / 2 + e, -D / 2 + e, z0), (W / 2 - e, D / 2 - e, z0 + t))
    a.bx(c.inner, (-W / 2 + e, D / 2 - e - t, z0 + t), (W / 2 - e, D / 2 - e, zt))
    a.bx(c.inner, (-W / 2 + e, -D / 2 + e, z0 + t), (W / 2 - e, -D / 2 + e + t, zt))
    a.bx(c.inner, (-W / 2 + e, -D / 2 + e + t, z0 + t), (-W / 2 + e + t, D / 2 - e - t, zt))
    a.bx(c.inner, (W / 2 - e - t, -D / 2 + e + t, z0 + t), (W / 2 - e, D / 2 - e - t, zt))
    # planches exterieures (joints sombres de 0,05)
    h = (zt - z0) / c.planks
    g = 0.05
    for i in range(c.planks):
        za, zb = z0 + i * h + g / 2, z0 + (i + 1) * h - g / 2
        for sy in (-1, 1):
            a.bx(c.wood, (-W / 2, sy * D / 2 - (e if sy > 0 else 0), za), (W / 2, sy * D / 2 + (0 if sy > 0 else e), zb),
                 grain=(1, 0, 0))
        for sx in (-1, 1):
            a.bx(c.wood, (sx * W / 2 - (e if sx > 0 else 0), -D / 2 + e, za), (sx * W / 2 + (0 if sx > 0 else e), D / 2 - e, zb),
                 grain=(0, 1, 0))
    # lit lumineux (couleur de la rarete) et eclats (caches)
    g0 = a.group
    a.group = "Inner"
    mz = zt - 0.6
    a.ico("Rarity", 1.0, (0, 0, mz), scale=(W / 2 - e - t - 0.02, D / 2 - e - t - 0.02, 0.5), sub=1)
    a.bx(c.inner, (-W / 2 + e + t, -D / 2 + e + t, z0 + t), (W / 2 - e - t, D / 2 - e - t, mz))
    a.group = "Shards"
    base = mz + 0.3
    for (dx, dy, hh, r, tilt) in ((0.0, 0.0, 1.25, 0.26, 0), (0.35, 0.12, 0.9, 0.2, 18), (-0.32, -0.1, 0.95, 0.2, -20),
                                  (0.12, -0.3, 0.7, 0.16, 25), (-0.15, 0.3, 0.75, 0.17, -15)):
        s = min(W, D) / 2.6
        a.cone("Crystal", r * s, hh * s, (dx * s, dy * s, base), rot=(R(tilt), R(tilt * 0.6), 0), seg=5, smooth=False)
    a.group = g0


def chest_lid(a, c, thick=0.22, cap=0.12, gap=0.025):
    W, Rr, k, zt = c.W, c.Rr, c.k, c.zt
    g0 = a.group
    a.group = "Lid"
    arc_band(a, c.wood, -W / 2 + cap, W / 2 - cap, Rr, k, zt, -thick, 0.0, n=c.lid_planks, gap=gap / Rr)
    arc_band(a, c.inner, -W / 2 + cap, W / 2 - cap, Rr, k, zt, -thick - 0.04, -thick + 0.06, n=c.lid_planks)
    for sx in (-1, 1):
        x0, x1 = (-W / 2, -W / 2 + cap) if sx < 0 else (W / 2 - cap, W / 2)
        lid_cap(a, c.wood, x0, x1, Rr, k, zt)
    a.group = g0


def chest_rims(a, c, key, zs, h=0.16, out=0.05, lid_bands=(), band_w=0.3, band_t=0.06, corners=True, cw=0.22):
    """Cerclages : bandes horizontales du coffre (z), bandes du couvercle (x), cornieres verticales."""
    W, D = c.W, c.D
    for z in zs:
        a.bx(key, (-W / 2 - out, D / 2, z), (W / 2 + out, D / 2 + out, z + h))
        a.bx(key, (-W / 2 - out, -D / 2 - out, z), (W / 2 + out, -D / 2, z + h))
        a.bx(key, (-W / 2 - out, -D / 2, z), (-W / 2, D / 2, z + h))
        a.bx(key, (W / 2, -D / 2, z), (W / 2 + out, D / 2, z + h))
    if corners:
        def bb(p, q):
            a.bx(key, tuple(min(p[i], q[i]) for i in range(3)), tuple(max(p[i], q[i]) for i in range(3)))
        for sx in (-1, 1):
            for sy in (-1, 1):
                x, y = sx * W / 2, sy * D / 2
                bb((x - sx * cw, y, c.z0), (x + sx * out, y + sy * out, c.zt))
                bb((x, y - sy * cw, c.z0), (x + sx * out, y + sy * out, c.zt))
    g0 = a.group
    a.group = "Lid"
    for x in lid_bands:
        arc_band(a, key, x - band_w / 2, x + band_w / 2, c.Rr, c.k, c.zt, 0.0, band_t, n=8)
        for phi in (0.0, math.pi):
            y, z = ell(c.Rr, c.k, c.zt, phi, 0.0)
            sy = 1 if phi == 0.0 else -1
            a.bx(key, (x - band_w / 2, y - (0 if sy > 0 else band_t), c.zt), (x + band_w / 2, y + (band_t if sy > 0 else 0), c.zt + 0.02))
    a.group = g0


def body_bands(a, c, key, xs, band_w=0.3, out=0.06):
    """Bandes verticales du coffre (devant, dessous, derriere) dans le prolongement des bandes du couvercle."""
    for x in xs:
        for sy in (-1, 1):
            y = sy * c.D / 2
            a.bx(key, (x - band_w / 2, min(y, y + sy * out), c.z0), (x + band_w / 2, max(y, y + sy * out), c.zt))


def lock_plate(a, c, key, w=0.55, h=0.75, hasp=True, padlock=False, pad_key=None, ornate=False):
    """Plaque de serrure sur la caisse (trou de serrure), moraillon sur le couvercle (groupe Lid), cadenas (groupe Lock)."""
    y = c.D / 2
    zc = c.zt - h / 2 - 0.12
    a.bx(key, (-w / 2, y, zc - h / 2), (w / 2, y + 0.06, zc + h / 2), bevel=0.02)
    a.bx("Iron", (-0.06, y + 0.06, zc - 0.22), (0.06, y + 0.08, zc + 0.02))
    a.cyl("Iron", 0.09, 0.02, (0, y + 0.06, zc + 0.06), rot=(R(-90), 0, 0), seg=8)
    if ornate:
        for sx in (-1, 1):
            spiral_xz(a, key, (sx * (w / 2 + 0.2), zc + 0.1), y + 0.03, 0.05, 0.22, R(0 if sx > 0 else 180), 0.8, w=0.07,
                      seg=7, mirror=1.0)
    g0 = a.group
    if hasp:
        a.group = "Lid"
        hy, hz = ell(c.Rr, c.k, c.zt, 0.12, 0.0)
        a.bx(key, (-0.17, y + 0.02, zc + 0.05), (0.17, y + 0.1, c.zt + 0.45))
        a.cyl(key, 0.1, 0.4, (-0.2, y + 0.1, c.zt + 0.1), rot=(0, R(90), 0), seg=6)
    lock = (0, y + 0.3, zc - 0.1)
    if padlock:
        a.group = "Lock"
        pk = pad_key or key
        pw = 0.62 if not ornate else 0.75
        a.bx(pk, (-pw / 2, y + 0.14, zc - 0.55), (pw / 2, y + 0.42, zc + 0.05), bevel=0.05)
        a.bx("Iron", (-0.05, y + 0.42, zc - 0.36), (0.05, y + 0.44, zc - 0.14))
        pts = _arc(0.0, zc + 0.05, 0.2, 180, 0, 6)
        for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
            a.beam("Iron", (x0, y + 0.28, z0), (x1, y + 0.28, z1), 0.08, 0.08)
        if ornate:
            a.cone(pk, 0.14, 0.2, (0, y + 0.28, zc - 0.62), rot=(R(180), 0, 0), seg=4, smooth=False)
        lock = (0, y + 0.3, zc - 0.25)
    a.group = g0
    return lock


def side_handles(a, c, key, z=None, w=0.9):
    z = c.z0 + (c.zt - c.z0) * 0.62 if z is None else z
    for sx in (-1, 1):
        x = sx * c.W / 2
        a.bx(key, (min(x, x + sx * 0.06), -0.35, z - 0.2), (max(x, x + sx * 0.06), 0.35, z + 0.2))
        xo = x + sx * 0.28
        a.beam(key, (x + sx * 0.05, -w / 2, z), (xo, -w / 2, z - 0.3), 0.09, 0.09)
        a.beam(key, (x + sx * 0.05, w / 2, z), (xo, w / 2, z - 0.3), 0.09, 0.09)
        a.beam(key, (xo, -w / 2 - 0.04, z - 0.3), (xo, w / 2 + 0.04, z - 0.3), 0.11, 0.11)


def feet(a, c, key, r=0.24):
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (c.W / 2 - 0.3), sy * (c.D / 2 - 0.3)
            a.uvsphere(key, r, (x, y, r), seg=6, rings=4)
            a.cyl(key, r * 0.75, c.z0 - r + 0.02, (x, y, r), seg=6, r2=r * 1.05, caps=False)


def chest_info(c, kind, lock, extra_doc):
    W, D = c.W, c.D
    hinge = (0.0, -c.Rr, c.zt)
    m = {"Hinge": (hinge, None),
         "Burst": ((0.0, 0.0, c.zt - 0.2), (0, 0, 1)),
         "Light": ((0.0, 0.0, c.zt + 0.6), None),
         "Reveal": ((0.0, 0.4, c.top + 2.6), (0, 1, 0)),
         "Sparkle_L": ((-W / 2 - 0.3, 0.3, c.zt + 0.8), None),
         "Sparkle_R": ((W / 2 + 0.3, 0.3, c.zt + 0.8), None),
         "Lock": (lock, (0, 1, 0)),
         "Cam": ((0.0, D / 2 + 7.5 + W, c.top + 3.2), (0, -1, -0.28))}
    doc = [f"Coffre « {kind} » : caisse creuse (intérieur `Timber` visible à l'ouverture), couvercle bombé.",
           "**Ouverture** : toutes les MeshParts dont le nom contient `_Lid_` tournent ensemble autour de l'axe X du repère "
           f"`Hinge` (charnière arrière, haut de la caisse), de 0 à {LID_OPEN_DEG}° (angle positif : le bord avant monte et "
           "part vers l'arrière). Formule Roblox : `part.CFrame = hinge * CFrame.Angles(math.rad(a), 0, 0) * "
           "hinge:ToObjectSpace(part0)` avec `hinge = Markers.Hinge.WorldCFrame` et `part0` le CFrame fermé.",
           "**Lit lumineux** `_Inner_Rarity` (Neon) : couleur de la rareté tirée (Config/Rarities), posée par le code avant "
           "l'ouverture ; **éclats** `_Shards_Crystal` cachés par défaut (doublon converti en éclats).",
           "**Repères d'effets** : `Burst` (gerbe de lumière vers le haut), `Light` (PointLight à la couleur de la rareté), "
           "`Reveal` (objet gagné ou BillboardGui), `Sparkle_L` / `Sparkle_R` (étincelles), `Lock` (cadenas), `Cam` "
           "(caméra conseillée pour le gros plan, regard vers le coffre)."] + extra_doc
    return m, doc


def b_chest_pine(a):
    c = Chest(3.4, 2.3, 0.0, 1.7, 0.75, "WoodLight", "Iron", planks=3, lid_planks=5)
    chest_body(a, c)
    chest_lid(a, c)
    chest_rims(a, c, "Iron", (c.zt - 0.16,), lid_bands=(-c.W / 2 + 0.32, c.W / 2 - 0.32), corners=True, cw=0.2)
    lock = lock_plate(a, c, "Iron", w=0.45, h=0.6, hasp=True)
    for x in (-c.W / 2 + 0.32, c.W / 2 - 0.32):
        for z in (0.35, 1.2):
            rivet(a, "Iron", (x - 0.12, c.D / 2 + 0.05, z), (0, 1, 0))
    g0 = a.group
    a.group = "Lid"
    y, z = ell(c.Rr, c.k, c.zt, math.pi / 2, 0.0)
    a.ico("Snow", 1.0, (0.2, -0.05, z - 0.05), scale=(1.15, 0.75, 0.22), sub=1)
    a.ico("Snow", 1.0, (-0.95, 0.25, z - 0.12), scale=(0.45, 0.35, 0.15), sub=1)
    a.group = g0
    m, doc = chest_info(c, "Pine", lock, ["Planche 91, petit coffre : planches de bois clair texturé, cornières et 2 "
                                          "bandes de fer, moraillon, neige sur le couvercle (groupe `Lid`)."])
    return dict(cols=cols(((-c.W / 2, -c.D / 2, 0), (c.W / 2, c.D / 2, c.top))), markers=m, groups_doc=doc,
                hidden_groups=["Shards"], attrs={"ChestKind": "\"Pine\"", "LidOpenDeg": LID_OPEN_DEG})


def b_chest_alpine(a):
    c = Chest(4.2, 2.8, 0.0, 2.0, 0.8, "WoodDark", "Iron", planks=3, lid_planks=6)
    chest_body(a, c)
    chest_lid(a, c)
    bx_ = (-c.W / 2 + 0.35, -0.9, 0.9, c.W / 2 - 0.35)
    chest_rims(a, c, "Iron", (0.0, c.zt - 0.2), h=0.2, lid_bands=bx_, band_w=0.34, band_t=0.07, corners=True, cw=0.3)
    body_bands(a, c, "Iron", bx_, band_w=0.34)
    lock = lock_plate(a, c, "Iron", w=0.6, h=0.8, hasp=True, padlock=True, pad_key="Iron")
    side_handles(a, c, "Iron")
    for x in bx_:
        for z in (0.45, 1.05, 1.6):
            if abs(x) < 0.3:
                continue
            rivet(a, "Iron", (x, c.D / 2 + 0.07, z), (0, 1, 0))
            rivet(a, "Iron", (x, -c.D / 2 - 0.07, z), (0, -1, 0))
    g0 = a.group
    a.group = "Lid"
    for x in bx_:
        for phi in (0.35, 0.95, 1.57, 2.2, 2.8):
            y, z = ell(c.Rr, c.k, c.zt, phi, 0.07)
            rivet(a, "Iron", (x, y, z), tuple(ell_normal(c.Rr, c.k, phi)))
    a.group = g0
    m, doc = chest_info(c, "Alpine", lock, ["Planche 91, coffre moyen : planches sombres texturées, 4 cerclages de fer "
                                            "rivetés (caisse et couvercle), cornières, poignées latérales, cadenas "
                                            "(groupe `Lock` : à faire tomber ou cacher avant d'ouvrir)."])
    return dict(cols=cols(((-c.W / 2 - 0.3, -c.D / 2, 0), (c.W / 2 + 0.3, c.D / 2, c.top))), markers=m, groups_doc=doc,
                hidden_groups=["Shards"], attrs={"ChestKind": "\"Alpine\"", "LidOpenDeg": LID_OPEN_DEG})


def ornate_chest(a, c, trim, flake_key, flake_L, kind, extra_doc, aurora=False, crown=False):
    chest_body(a, c)
    chest_lid(a, c)
    feet(a, c, trim)
    a.bx(c.inner, (-c.W / 2 + 0.1, -c.D / 2 + 0.1, c.z0 - 0.12), (c.W / 2 - 0.1, c.D / 2 - 0.1, c.z0))
    chest_rims(a, c, trim, (c.z0, c.zt - 0.2), h=0.2, lid_bands=(-c.W / 2 + 0.3, c.W / 2 - 0.3), band_w=0.32, band_t=0.07,
               corners=True, cw=0.32)
    # ecoincons et volutes de la face avant et arriere
    zc = (c.z0 + c.zt) / 2
    for sy in (1,):
        y = sy * (c.D / 2 + 0.03)
        for sx in (-1, 1):
            cx = sx * (c.W / 2 - 1.0)
            spiral_xz(a, trim, (cx, zc + 0.15), y, 0.06, 0.34, R(90), 0.85, w=0.08, seg=8, mirror=sx)
            spiral_xz(a, trim, (cx, zc - 0.35), y, 0.05, 0.24, R(-90), 0.75, w=0.07, seg=7, mirror=-sx)
    lock = lock_plate(a, c, trim, w=0.75, h=0.95, hasp=True, padlock=True, pad_key=trim, ornate=True)
    side_handles(a, c, trim)
    g0 = a.group
    a.group = "Lid"
    snowflake(a, flake_key, flake_L, w=0.13, t=0.09, M=on_lid(c.Rr, c.k, c.zt, R(62), 0.07))
    for sx in (-1, 1):
        y, z = ell(c.Rr, c.k, c.zt, R(62), 0.07)
        M = on_lid(c.Rr, c.k, c.zt, R(62), 0.07)
        vs = []
        for s in (-1, 1):
            pts = [Vector((sx * (flake_L + 0.25 + 0.5 * i / 4), s * 0.18 * math.sin(math.pi * i / 4) + s * 0.05, 0.04))
                   for i in range(5)]
            for p0, p1 in zip(pts, pts[1:]):
                vs += a.beam(trim, tuple(p0), tuple(p1), 0.07, 0.07)
        S.xform(vs, M)
    if aurora:
        a.group = "Lid"
        arc_band(a, "Aurora", -c.W / 2 + 0.55, -c.W / 2 + 0.62, c.Rr, c.k, c.zt, 0.0, 0.05, n=10)
        arc_band(a, "Aurora", c.W / 2 - 0.62, c.W / 2 - 0.55, c.Rr, c.k, c.zt, 0.0, 0.05, n=10)
    if crown:
        a.group = "Lid"
        y, z = ell(c.Rr, c.k, c.zt, math.pi / 2, 0.0)
        a.cyl(trim, 0.22, 0.12, (0, y, z), seg=8)
        a.cone(flake_key, 0.2, 0.75, (0, y, z + 0.12), seg=6, smooth=False, rtop=0.0)
        a.cone(flake_key, 0.2, 0.3, (0, y, z + 0.12), rot=(R(180), 0, 0), seg=6, smooth=False)
    a.group = g0
    if aurora:
        for sy in (-1, 1):
            y = sy * (c.D / 2 + 0.06)
            a.bx("Aurora", (-c.W / 2 + 0.4, min(y, y + sy * 0.02), c.zt - 0.32), (c.W / 2 - 0.4, max(y, y + sy * 0.02), c.zt - 0.26))
    m, doc = chest_info(c, kind, lock, extra_doc)
    return dict(cols=cols(((-c.W / 2 - 0.3, -c.D / 2, 0), (c.W / 2 + 0.3, c.D / 2, c.top))), markers=m, groups_doc=doc,
                hidden_groups=["Shards"], attrs={"ChestKind": f"\"{kind}\"", "LidOpenDeg": LID_OPEN_DEG})


def b_chest_summit(a):
    c = Chest(4.8, 3.2, 0.45, 2.75, 0.85, "WoodRed", "Gold", planks=3, lid_planks=6)
    return ornate_chest(a, c, "Gold", "Gold", 0.75, "Summit",
                        ["Planche 91, grand coffre : acajou, dorures (cerclages, cornières, volutes), flocon doré sur le "
                         "couvercle, cadenas doré ouvragé (groupe `Lock`), pieds boules dorés."])


def b_chest_glow(a):
    c = Chest(5.2, 3.4, 0.5, 2.95, 0.9, "NightWood", "Silver", planks=3, lid_planks=7)
    return ornate_chest(a, c, "Silver", "Glow", 0.85, "Glow",
                        ["Coffre de l'aurore (4e genre, sans planche, dérivé du grand coffre) : bois laqué bleu nuit, "
                         "ferrures d'argent, flocon de cristal **Lueur** (`Glow`, Neon) et cimier de cristal, liserés "
                         "`_Aurora` (Neon, teinte animée par le code : vert, cyan, violet) sur le couvercle et la caisse."],
                        aurora=True, crown=True)


# =========================================================================================================
# 5-9. PODIUM DE COMPETITION (planche 42)
STEPS = {1: (0.0, 3.2), 2: (6.0, 2.3), 3: (-6.0, 1.5)}  # vu de face (-Z Roblox), +X est a gauche : 2 a gauche, 3 a droite
SW, SD = 6.0, 5.0


def b_podium(a):
    for n, (x, h) in STEPS.items():
        x0, x1 = x - SW / 2, x + SW / 2
        a.bx("WoodDark", (x0 + 0.08, -SD / 2 + 0.08, 0), (x1 - 0.08, SD / 2 - 0.08, h - 0.25), grain=(1, 0, 0))
        a.bx("WoodLight", (x0 - 0.05, -SD / 2 - 0.05, h - 0.25), (x1 + 0.05, SD / 2 + 0.05, h), grain=(1, 0, 0), bevel=0.04)
        for sx in (-1, 1):
            for sy in (-1, 1):
                xx, yy = x + sx * (SW / 2 - 0.2), sy * (SD / 2 - 0.2)
                a.bx("Timber", (xx - 0.22, yy - 0.22, 0), (xx + 0.22, yy + 0.22, h - 0.25), grain=(0, 0, 1))
        a.bx("Timber", (x0 + 0.1, SD / 2 - 0.12, 0), (x1 - 0.1, SD / 2 - 0.02, 0.3))
        dh = min(1.6, h * 0.55)
        digit(a, "Gold", str(n), x, SD / 2 - 0.06, (h - 0.25 - dh) / 2, dh, stroke=0.17, depth=0.16)
    # marches arriere du 1er (vue de cote de la planche)
    a.bx("WoodDark", (-SW / 2 + 0.3, -SD / 2 - 1.4, 0), (SW / 2 - 0.3, -SD / 2, 1.05), grain=(1, 0, 0))
    a.bx("WoodLight", (-SW / 2 + 0.25, -SD / 2 - 1.45, 1.05), (SW / 2 - 0.25, -SD / 2, 1.25), grain=(1, 0, 0))
    a.bx("WoodDark", (-SW / 2 + 0.3, -SD / 2 - 0.7, 1.25), (SW / 2 - 0.3, -SD / 2, 2.15), grain=(1, 0, 0))
    a.bx("WoodLight", (-SW / 2 + 0.25, -SD / 2 - 0.75, 2.15), (SW / 2 - 0.25, -SD / 2, 2.35), grain=(1, 0, 0))
    for x in (-6.0, 6.0):
        a.bx("WoodDark", (x - SW / 2 + 0.3, -SD / 2 - 1.2, 0), (x + SW / 2 - 0.3, -SD / 2, 0.75), grain=(1, 0, 0))
        a.bx("WoodLight", (x - SW / 2 + 0.25, -SD / 2 - 1.25, 0.75), (x + SW / 2 - 0.25, -SD / 2, 0.95), grain=(1, 0, 0))
    for x in (-8.7, 8.7):
        V.drift(a, (x, SD / 2 - 0.4, 0), (1.3, 0.9, 0.45), sub=1)
    V.drift(a, (-3.0, SD / 2 + 0.15, 0), (1.2, 0.45, 0.3), sub=1)
    m = {f"Place_{n}": ((x, 0.3, h), (0, 1, 0)) for n, (x, h) in STEPS.items()}
    m["Trophy"] = ((-11.5, 2.0, 0.0), (0, 1, 0))
    c = V.Cols()
    for n, (x, h) in STEPS.items():
        c.add(f"Step_{n}", (x - SW / 2, -SD / 2, 0), (x + SW / 2, SD / 2, h))
    c.add("Back_1", (-SW / 2, -SD / 2 - 1.45, 0), (SW / 2, -SD / 2, 1.25))
    c.add("Back_2", (-SW / 2, -SD / 2 - 0.75, 1.25), (SW / 2, -SD / 2, 2.35))
    for x in (-6.0, 6.0):
        c.add(f"Back_{'L' if x < 0 else 'R'}", (x - SW / 2, -SD / 2 - 1.25, 0), (x + SW / 2, -SD / 2, 0.95))
    return dict(cols=c, markers=m,
                groups_doc=["Podium à 3 marches (planche 42) : caissons de planches sombres texturées, dessus de bois "
                            "clair, poteaux d'angle, chiffres **1, 2, 3 en relief doré** (`_Gold`) sur la face avant, "
                            "marches d'accès à l'arrière, neige au pied.",
                            "Repères `Place_1` (centre, 3,2 studs), `Place_2` (à gauche vu du public, +X, 2,3), `Place_3` (à droite, −X, 1,5) : "
                            "dessus de chaque marche, regard vers le public (−Z Roblox) ; `Trophy` : place conseillée "
                            "de la table à trophées."])


def trophy(a, key, H):
    s = H / 2.4
    a.bx("Timber", (-0.55 * s, -0.55 * s, 0), (0.55 * s, 0.55 * s, 0.5 * s), bevel=0.03)
    a.bx("Brass", (-0.32 * s, 0.55 * s, 0.12 * s), (0.32 * s, 0.58 * s, 0.38 * s))
    prof = [(0, 0), (0.42, 0), (0.42, 0.07), (0.3, 0.12), (0.12, 0.2), (0.08, 0.38), (0.16, 0.44), (0.08, 0.5), (0.12, 0.56),
            (0.3, 0.62), (0.4, 0.75), (0.44, 0.92), (0.46, 1.0), (0.42, 1.0), (0.38, 0.86), (0.26, 0.72), (0, 0.7)]
    lathe(a, key, [(r * 1.9 * s, 0.5 * s + z * 1.9 * s) for r, z in prof], seg=14)
    for sx in (-1, 1):
        pts = []
        for i in range(7):
            t = R(90 - 180 * i / 6)
            pts.append(Vector((sx * (0.42 + 0.2 * math.cos(t)) * 1.9 * s, 0, 0.5 * s + (0.8 + 0.14 * math.sin(t)) * 1.9 * s)))
        for p0, p1 in zip(pts, pts[1:]):
            S.rod(a, key, tuple(p0), tuple(p1), 0.055 * s * 1.9, seg=6)
    return dict(cols=cols(((-0.55 * s, -0.55 * s, 0), (0.55 * s, 0.55 * s, H))), markers={"Plate": ((0, 0.6 * s, 0.25 * s), (0, 1, 0))},
                groups_doc=[f"Trophée ({key}) : coupe tournée à anses sur socle de bois sombre, plaque de laiton vierge "
                            "(repère `Plate`, nom gravé en SurfaceGui si besoin)."])


def b_trophy_gold(a):
    return trophy(a, "Gold", 2.6)


def b_trophy_silver(a):
    return trophy(a, "Silver", 2.2)


def b_trophy_bronze(a):
    return trophy(a, "Bronze", 1.9)


def b_trophy_table(a):
    W, D, H = 5.0, 2.0, 2.6
    a.bx("WoodLight", (-W / 2, -D / 2, H - 0.22), (W / 2, D / 2, H), grain=(1, 0, 0), bevel=0.04)
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.bx("Timber", (sx * (W / 2 - 0.3) - 0.14, sy * (D / 2 - 0.25) - 0.14, 0), (sx * (W / 2 - 0.3) + 0.14, sy * (D / 2 - 0.25) + 0.14, H - 0.22))
        a.bx("Timber", (sx * (W / 2 - 0.3) - 0.08, -D / 2 + 0.3, 0.5), (sx * (W / 2 - 0.3) + 0.08, D / 2 - 0.3, 0.65))
    a.bx("Timber", (-W / 2 + 0.3, -0.07, 0.5), (W / 2 - 0.3, 0.07, 0.65))
    a.bx("BannerNavy", (-W / 2 - 0.02, D / 2, H - 0.9), (W / 2 + 0.02, D / 2 + 0.04, H - 0.2))
    m = {"Trophy_1": ((0, 0, H), (0, 1, 0)), "Trophy_2": ((1.6, 0, H), (0, 1, 0)), "Trophy_3": ((-1.6, 0, H), (0, 1, 0)),
         "Sign": ((0, D / 2 + 0.05, H - 0.55), (0, 1, 0))}
    return dict(cols=cols(((-W / 2, -D / 2, 0), (W / 2, D / 2, H))), markers=m,
                groups_doc=["Table à trophées (planche 42) : plateau de bois clair, pieds sombres à entretoises, bandeau "
                            "de toile bleu nuit VIERGE (repère `Sign`). Repères `Trophy_1` (centre, or), `Trophy_2` "
                            "(à gauche vu de face, argent), `Trophy_3` (à droite, bronze)."])


def b_timer(a):
    top = 6.2
    for j in range(3):
        th = R(90 + 120 * j)
        foot = (1.4 * math.cos(th), 1.4 * math.sin(th), 0.0)
        S.rod(a, "Iron", foot, (0.0, 0.0, 3.2), 0.07, seg=6)
        a.cyl("Rubber", 0.12, 0.1, foot, seg=6)
    a.cyl("Iron", 0.1, top - 2.9, (0, 0, 2.9), seg=8)
    a.cyl("Iron", 0.16, 0.35, (0, 0, 3.0), seg=8)
    W, H, T = 4.2, 1.5, 0.55
    a.bx("WoodLight", (-W / 2, -T / 2, top), (W / 2, T / 2, top + H), grain=(1, 0, 0), bevel=0.06)
    a.bx("Display", (-W / 2 + 0.22, T / 2, top + 0.2), (W / 2 - 0.22, T / 2 + 0.03, top + H - 0.2))
    a.bx("Display", (-W / 2 + 0.22, -T / 2 - 0.03, top + 0.2), (W / 2 - 0.22, -T / 2, top + H - 0.2))
    a.bx("Snow", (-W / 2 + 0.05, -T / 2 + 0.03, top + H), (W / 2 - 0.05, T / 2 - 0.03, top + H + 0.12), bevel=0.04, smooth=True)
    m = {"Display": ((0, T / 2 + 0.04, top + H / 2), (0, 1, 0)), "Display_Back": ((0, -T / 2 - 0.04, top + H / 2), (0, -1, 0))}
    return dict(cols=cols(((-0.3, -0.3, 0), (0.3, 0.3, top + H))), markers=m,
                groups_doc=["Chronomètre de course (planche 42) : trépied de fer à patins, boîtier de bois clair, 2 écrans "
                            "noirs `_Display` (avant et arrière) ; le temps est un SurfaceGui (repères `Display`, "
                            "`Display_Back`, chiffres orange #FFA43A conseillés, police à segments)."])


def b_barrier(a):
    L, H = 8.0, 3.4
    for sx in (-1, 1):
        x = sx * (L / 2 - 0.15)
        a.bx("Timber", (x - 0.15, -0.15, 0.25), (x + 0.15, 0.15, H - 0.3), grain=(0, 0, 1))
        pts = _arc(sx * (L / 2 - 0.45), H - 0.45, 0.3, 0 if sx > 0 else 180, 90, 4)
        for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
            a.beam("Timber", (x0, 0, z0), (x1, 0, z1), 0.3, 0.3)
        a.bx("Timber", (x - 0.12, -1.0, 0), (x + 0.12, 1.0, 0.25), grain=(0, 1, 0))
    a.bx("Timber", (-L / 2 + 0.45, -0.13, H - 0.3), (L / 2 - 0.45, 0.13, H), grain=(1, 0, 0))
    a.bx("Timber", (-L / 2 + 0.3, -0.13, 0.45), (L / 2 - 0.3, 0.13, 0.7), grain=(1, 0, 0))
    n = 15
    for i in range(n):
        x = -L / 2 + 0.6 + (L - 1.2) * i / (n - 1)
        a.bx("WoodLight", (x - 0.1, -0.06, 0.7), (x + 0.1, 0.06, H - 0.3), grain=(0, 0, 1))
    m = {"End_L": ((-L / 2, 0, 0), (-1, 0, 0)), "End_R": ((L / 2, 0, 0), (1, 0, 0))}
    return dict(cols=cols(((-L / 2, -0.2, 0), (L / 2, 0.2, H))), markers=m,
                groups_doc=["Barrière de bois de 8 studs (planche 42) : cadre sombre à coins arrondis, 15 barreaux clairs, "
                            "2 patins. Se met bout à bout (repères `End_L`, `End_R`) ; réemploi : files, courses, fêtes."])


# =========================================================================================================
SPECS = []
ROLE = {}


def add(short, fn, budget, role):
    def builder(a, fn=fn):
        info = fn(a) or {}
        if info.get("cols") is None:
            info["cols"] = V.Cols()
        S.center_box(a)
        return info
    SPECS.append(dict(name=PFX + short, builder=builder, folder="KitReward", budget=budget, file=short.lower(), short=short))
    ROLE[short] = role


add("Chest_Pine", b_chest_pine, 1500, "coffre en pin (petit coffre, planche 91)")
add("Chest_Alpine", b_chest_alpine, 2000, "coffre alpin (coffre moyen à renforts de fer, planche 91)")
add("Chest_Summit", b_chest_summit, 2600, "coffre du sommet (grand coffre doré, planche 91)")
add("Chest_Glow", b_chest_glow, 2900, "coffre de l'aurore (4e genre, DEC-091)")
add("Podium_A", b_podium, 2000, "podium à 3 marches et chiffres dorés (planche 42)")
add("Trophy_Gold", b_trophy_gold, 800, "trophée d'or (planche 42)")
add("Trophy_Silver", b_trophy_silver, 800, "trophée d'argent")
add("Trophy_Bronze", b_trophy_bronze, 800, "trophée de bronze")
add("TrophyTable_A", b_trophy_table, 400, "table à trophées à bandeau vierge")
add("Timer_A", b_timer, 600, "chronomètre sur trépied, écrans vierges (planche 42)")
add("Barrier_8", b_barrier, 700, "barrière de bois de 8 studs (planche 42)")


# =========================================================================================================
# Rendus
GLOW_PREVIEW = {"Rarity": ("F2EBD3", 2.0), "Aurora": ("59E8B5", 2.2), "Glow": ("6FD0FF", 1.8)}
RARITY_DEMO = {"Chest_Pine": "60BA60", "Chest_Alpine": "4682DC", "Chest_Summit": "E2B03C", "Chest_Glow": "F0C85A"}


def glow_mats(objs, rarity_hex=None):
    for o in objs:
        k = o.name.split(".")[0].rsplit("_", 1)[-1]
        if k in GLOW_PREVIEW:
            hx, e = GLOW_PREVIEW[k]
            if k == "Rarity" and rarity_hex:
                hx = rarity_hex
            o.data.materials[0] = V.simple_mat(f"M_{k}_{hx}_glow", hx, 0.3, emit=e)
        elif k == "Crystal":
            o.data.materials[0] = V.simple_mat("M_Crystal_prev", "BFE9FF", 0.05, emit=0.4)


def hinge_of(b):
    return Vector(b["info"]["markers"]["Hinge"][0])


def place_open(b, coll, loc, angle, show_shards=False, rarity_hex=None):
    out = []
    h = hinge_of(b) * U
    Mopen = Matrix.Translation(h) @ Matrix.Rotation(R(angle), 4, "X") @ Matrix.Translation(-h)
    M = Matrix.Translation(Vector(loc) * U)
    for o in b["objs"]:
        n = o.name
        if n.endswith("_Anchor") or "_Lock_" in n or ("_Shards_" in n and not show_shards):
            continue
        c = o.copy()
        c.data = o.data
        coll.objects.link(c)
        c.matrix_world = (M @ Mopen @ o.matrix_world) if "_Lid_" in n else (M @ o.matrix_world)
        c.hide_render = False
        out.append(c)
    if rarity_hex:
        for c in out:
            if c.name.split(".")[0].endswith("_Rarity"):
                c.data = c.data.copy()
                c.data.materials[0] = V.simple_mat(f"M_Rarity_{rarity_hex}", rarity_hex, 0.3, emit=2.2)
    return out


def compose_chests(sc, built, out):
    by = {b["spec"]["short"]: b for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    coll = bpy.data.collections.new("ComposeChests")
    sc.collection.children.link(coll)
    copies = []
    x = 0.0
    for short in ("Chest_Pine", "Chest_Alpine", "Chest_Summit", "Chest_Glow"):
        b = by[short]
        W = b["bbox"][1].x - b["bbox"][0].x
        copies += S.place_copy(b["objs"], coll, (x - W / 2, 0.0, 0), 0, skip=("_Shards_",))
        copies += place_open(b, coll, (x - 1.5 * W - 0.8, 0.0, 0), LID_OPEN_DEG, show_shards=(short == "Chest_Alpine"),
                             rarity_hex=RARITY_DEMO[short])
        x -= 2 * W + 3.0
    copies += V.person(coll, 2.0, 0.0)
    S.render_view(sc, (x + 1.0, -3.0, 0), (3.0, 3.0, 6.0), out, res=(1800, 700), samples=48, direction=(0.0, 1.0, 0.55),
                  lens=45, zoom=2.7)
    for c in copies:
        bpy.data.objects.remove(c)


def compose_podium(sc, built, out):
    by = {b["spec"]["short"]: b["objs"] for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    coll = bpy.data.collections.new("ComposePodium")
    sc.collection.children.link(coll)
    copies = []

    def put(src, x, y, z=0.0, rz=0.0):
        copies.extend(S.place_copy(by[src], coll, (x, y, z), rz))

    put("Podium_A", 0, 0)
    put("TrophyTable_A", -13.0, 3.0, rz=20)
    T = 2.6
    put("Trophy_Gold", -13.0, 3.0, T)
    put("Trophy_Silver", -13.0 + 1.6 * math.cos(R(20)), 3.0 + 1.6 * math.sin(R(20)), T)
    put("Trophy_Bronze", -13.0 - 1.6 * math.cos(R(20)), 3.0 - 1.6 * math.sin(R(20)), T)
    put("Timer_A", -17.5, -2.0, rz=25)
    for i, (x, y, rz) in enumerate(((14.0, 4.0, 0), (20.0, 1.0, -70), (14.0, 10.0, 0), (-21.5, 8.5, 60), (6.0, 11.5, 0),
                                    (-2.0, 11.5, 0))):
        put("Barrier_8", x, y, rz=rz)
    arch = os.path.join("assets", "models", "kit_slope", "bannerarch_a.fbx")
    if os.path.exists(os.path.join(root, arch)):
        new = S.import_fbx_piece(root, arch, coll)
        for o in new:
            o.location = (0, -7.0 * U, 0)
        copies += new
    for n, (x, h) in STEPS.items():
        for o in V.person(coll, x, 0.3):
            o.location.z += h * U
            copies.append(o)
    for o in V.person(coll, -15.5, 6.0):
        copies.append(o)
    S.render_view(sc, (-20, -9, 0), (21, 12, 13), out, res=(1800, 1000), samples=48, direction=(0.25, 1.3, 0.45), lens=38,
                  zoom=1.45)
    for c in copies:
        bpy.data.objects.remove(c)


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
        glow_mats(b["objs"])
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    hg = {b["spec"]["name"]: b["info"].get("hidden_groups", []) for b in built}
    t = S.render_tiles(sc, built, mdir, "kk_tmp", ref, res=(560, 430), samples=24, hidden_groups=hg)
    W_, H_ = S.save_grid(t, 4, os.path.join(mdir, "kit_reward_sheet.png"))
    print(f"SHEET kit_reward_sheet.png {W_}x{H_} ({len(t)} objets)", flush=True)
    for o in ref:
        o.hide_render = True
    compose_chests(sc, built, os.path.join(mdir, "kit_reward_coffres.png"))
    print("SHEET kit_reward_coffres.png 1800x700", flush=True)
    compose_podium(sc, built, os.path.join(mdir, "kit_reward_podium.png"))
    print("SHEET kit_reward_podium.png 1800x1000", flush=True)
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/kit_reward_sheet.png", f"assets/models/{CAT}/kit_reward_coffres.png",
            f"assets/models/{CAT}/kit_reward_podium.png"]


INTRO = ["Commande : agent Art permanent (DEC-088), lot K de `docs/reports/art-inventaire-planches-2026-12-09.md` ; MàJ 1 "
         "(coffres, DEC-089 à DEC-091) et MàJ 2 (courses, podium).",
         "", "Planches suivies (`assets/references/objets/`) : **91** (petit coffre en bois simple, coffre moyen à renforts "
         "de fer, grand coffre à dorures et flocon doré, fermés et ouverts) et **42** (podium, chronomètre, trophées, "
         "barrières). Le jeu a **4 genres de coffres** (`Types/Chest.ChestKind`) : `Pine` = petit coffre, `Alpine` = coffre "
         "moyen, `Summit` = grand coffre, `Glow` = **coffre de l'aurore** (DEC-091 ; pas de planche : dérivé du grand "
         "coffre, voir Art Bible §46).",
         "", "Les pièces d'or des planches ne sont pas modélisées : un coffre donne un objet de collection ou des éclats "
         "(ECONOMIE_BOUTIQUE_V2), pas de l'argent. À la place : lit lumineux à la couleur de la rareté et éclats de cristal.",
         "", "Planches de contrôle : `assets/models/kit_reward/kit_reward_sheet.png` (objets étiquetés, avatar de 5 studs), "
         "`kit_reward_coffres.png` (chaque coffre fermé puis ouvert à 105°, lit lumineux aux couleurs Commun, "
         "Rare, Légendaire, Divin ; éclats montrés dans le coffre alpin) et `kit_reward_podium.png` (podium composé avec "
         "l'arche `MET_KitSlope_BannerArch_A`)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Ouverture du couvercle, chute du cadenas, couleurs de rareté, particules et lumière : **code** (Lead pour le "
          "service, ui-ux pour la mise en scène) à partir des groupes et repères ci-dessus ; rien n'est animé dans le FBX.",
          "Ressources gratuites (DEC-083) : aucun coffre ni podium dans les packs déjà téléchargés qui suive les planches ; "
          "tout est modélisé.",
          "Arche d'arrivée de la planche 42 : déjà dans le dépôt (`MET_KitSlope_BannerArch_A`, `MET_Sign_FinishArch_A`) ; "
          "fanions : `village_kit.garland` ou fanions du lot V1.",
          "Volutes et filigranes : tiges simples (pas de sculpture fine) ; chiffres du podium en traits (police simple)."]


def sections(models):
    rows = ["| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |", "|---|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        short = m["name"].replace(PFX, "")
        rows.append(f"| `{m['name']}` | {ROLE[short]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / {m['budget']} | "
                    f"{len(m['rr']['parts'])} | `{m['fbx']}` |")
    tp = [m["rr"]["triangles"] for m in models]
    rows += ["", f"**{len(models)} objets** : {sum(tp)} triangles en tout, de {min(tp)} à {max(tp)} par objet. La taille Studio "
             "inclut les 2 micro-tétraèdres `_Anchor` (boîte symétrique autour du pivot)."]
    anim = ["- **Pivot** au centre, au sol ; serrure, chiffres et écrans regardent −Z Roblox.",
            "- **Coffres** : groupes `Lid` (couvercle + moraillon + neige ou flocon), `Lock` (cadenas : coffres Alpine, Summit, "
            "Glow), `Inner` (lit `_Inner_Rarity`), `Shards` (éclats, cachés par la finition) ; le reste est fixe.",
            f"- Ouverture conseillée (ui-ux) : 0,15 s de tremblement, chute du cadenas (`Lock`, 0,3 s), couvercle de 0 à "
            f"{LID_OPEN_DEG}° en 0,45 s (ease-out, petit rebond à 98°), gerbe de lumière au repère `Burst`, PointLight au repère "
            "`Light` à la couleur de la rareté, objet gagné qui monte au repère `Reveal`. Traitement par rareté : Art Bible §46.",
            "- Attributs posés par la finition : `ChestKind` (= `Types/Chest.ChestKind`), `LidOpenDeg`.",
            "- **Coffre dans une ViewportFrame** (écran d'ouverture) : cloner le Model, caméra au repère `Cam`. Les MeshParts "
            "sont ancrées et sans collision ; les couleurs Neon restent visibles en ViewportFrame (sans lumière dynamique)."]
    combos = ["- **Écran d'ouverture des coffres** (MàJ 1) : un coffre seul, ViewportFrame ou scène dédiée, repère `Cam`.",
              "- **Coffre dans le monde** (récompense des courses, fin de chapitre) : coffre posé au pied du podium ou devant le "
              "guichet ; même animation.",
              "- **Remise des prix** (MàJ 2) : `Podium_A` + 3 avatars aux repères `Place_*`, `TrophyTable_A` au repère `Trophy` "
              "avec les 3 trophées, `Timer_A` près de l'arche `MET_KitSlope_BannerArch_A`, `Barrier_8` bout à bout autour "
              "(voir `kit_reward_podium.png`).",
              "- Réemplois : `Barrier_8` pour les files et les fêtes ; trophées comme objets de décor de la collection "
              "(catégorie Decor) ; `Timer_A` au départ des courses."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Animation, pose et repères", anim), ("Combinaisons proposées", combos)]


models = V.run_pipeline(root, "model_kit_reward.py", CAT, "Kit des récompenses (lot K)", SPECS, render_fn=render, do_render=DO_RENDER,
                        fiche=dict(intro=[], sections=[], limits=[]), finish_title="kit des récompenses (lot K)", category=CAT,
                        fiche_prefix="import", finish_prefix="finish")
json.dump({m["name"]: dict(tris=m["rr"]["triangles"], parts=len(m["rr"]["parts"]), size=m["rr"]["size_studio"],
                           kb=m["fbx_kb"], role=ROLE[m["name"].replace(PFX, "")]) for m in models},
          open(os.path.join(root, "assets", "models", CAT, "kit_summary.json"), "w", encoding="utf-8"), indent=1, ensure_ascii=False)
print(f"KIT_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
d = dict(title="Kit des récompenses (lot K)", script="model_kit_reward.py", blend=f"assets/blender/{CAT}/{CAT}.blend",
         models=models, renders=([f"assets/models/{CAT}/kit_reward_sheet.png", f"assets/models/{CAT}/kit_reward_coffres.png",
                                  f"assets/models/{CAT}/kit_reward_podium.png"] if DO_RENDER else []),
         finish=f"finish_{CAT}_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-kit-reward-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
