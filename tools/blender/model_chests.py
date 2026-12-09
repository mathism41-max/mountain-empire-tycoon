# model_chests.py : LES 4 COFFRES DE LA BOUTIQUE V2 (ouverture dans le monde, docs/ui/OUVERTURE_COFFRE.md §2 et §12).
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_chests.py -- <racine> [--no-render]
# Produit : assets/blender/chests/chests.blend, assets/models/chests/<coffre>.fbx (+ _parts.json, chests_summary.json),
#   planches assets/models/chests/chests_sheet.png (fermes et ouverts, avatar de 5 studs) et chests_lowq.png (couleurs
#   plates, petite image : lisibilite en qualite basse), tools/blender/finish_chests_studio.luau,
#   docs/reports/import-coffres-<date>.md
#
# Les 4 genres (Types/Chest.ChestKind, ECONOMIE_BOUTIQUE_V2 §2.2) : Pine (coffre en pin), Alpine (coffre alpin), Summit
# (coffre du sommet), Glow (coffre de l'aurore). Crescendo de rarete lisible a 3 indices : TAILLE (3,0 -> 4,0 studs de
# haut), SILHOUETTE (couvercle plat -> voute -> voute haute givree sur socle de pierre -> voute de glace a cimier de
# cristaux sur socle de glace) et MATIERE (pin clair et fer -> bois sombre, fer, edelweiss -> pierre, bois, argent,
# givre -> glace, bois nuit, argent, lueur aurorale).
#
# Contrat d'animation (ChestOpening, OUVERTURE_COFFRE §12) : PrimaryPart `Base`, Model `Lid` (pivot sur la charniere),
# Attachment `Hinge` (arete arriere, axe X, angle positif = ouverture), piece `Glow` (Neon, couleur posee par le code).
# Dans le FBX : une MeshPart par (groupe, cle de palette) : <Modele>_<Groupe>_<Cle>, groupes Base, Lid, Hinge, Glow.
# Le script de finition renomme les pieces pour le code et construit `Lid`, `Hinge`, `Markers`, `Colliders`.
# Aucun texte, logo ni marque (DEC-050). Aucune piece d'or dans les coffres (un coffre ne donne pas d'argent).
#
# GRILLE : construction en studs, export en metres (1 stud = 0,28 m), pivot au centre de l'emprise, au sol ;
# facade (serrure) cote +Y Blender = -Z Roblox. Pas de `_Anchor` (4 a 6 MeshParts) : la geometrie est recentree en X et
# Y apres construction, pour que le centre de la boite de FinishImport tombe sur l'origine du script.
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
CAT = "chests"
PFX = "MET_Chest_"
FOLDER = "Chests"
LID_OPEN_DEG = 105        # = LID_ANGLE de ChestOpening
GAP = 0.07                # fente lumineuse entre la caisse et le couvercle (studs)
RIM = 0.32                # profondeur du lit lumineux sous le rebord
WALL = 0.22               # epaisseur du rebord interieur
GLOW_REST = "16171D"      # couleur Neon au repos (eteinte) posee par la finition
BUDGET = 2000

# Cles hors met_kit.PALETTE : memes valeurs que le kit des recompenses (Art Bible §46), couleur et matiere posees par la
# finition (table EXTRA ; ApplyPalette ne les connait pas).
KEYS = {
    "Silver": ("D5DBE3", "Metal", 0.25, 1.0, False, "argent : ferrures des coffres du sommet et de l'aurore"),
    "NightWood": ("1E2A4A", "Wood", 0.45, 0.0, False, "bois laque bleu nuit du coffre de l'aurore"),
    "Crystal": ("BFE9FF", "Ice", 0.10, 0.0, False, "glace et cristal : socle, piliers, couvercle et cimier du coffre de l'aurore"),
    "Aurora": ("59E8B5", "Neon", 0.30, 0.0, False, "rubans de lueur aurorale (teinte animable par le code)"),
}
S.register_keys(KEYS)


# =========================================================================================================
# Outils de forme
def ell(Rr, k, zb, phi, off=0.0):
    """Point (y, z) de la demi-ellipse du couvercle (phi = 0 : bord avant +Y ; pi : charniere arriere), decale de `off`
    le long de la normale sortante. Base du couvercle a z = zb."""
    p = Vector((Rr * math.cos(phi), k * Rr * math.sin(phi)))
    n = Vector((k * Rr * math.cos(phi), Rr * math.sin(phi)))
    n.normalize()
    q = p + n * off
    return (q.x, zb + q.y)


def ell_n(Rr, k, phi):
    return Vector((0.0, k * Rr * math.cos(phi), Rr * math.sin(phi))).normalized()


def on_vault(Rr, k, zb, phi, x=0.0, lift=0.02):
    """Matrice qui pose un objet construit a plat (plan XY, normale +Z) sur la voute a l'angle phi."""
    y, z = ell(Rr, k, zb, phi, lift)
    n = ell_n(Rr, k, phi)
    alpha = -math.atan2(n.y, n.z)
    return Matrix.Translation(Vector((x, y, z))) @ Matrix.Rotation(alpha, 4, "X")


def arc_band(a, key, x0, x1, Rr, k, zb, off0, off1, phi0=0.0, phi1=math.pi, n=10, gap=0.0):
    """Bandes courbes (planches de la voute) entre les decalages off0 et off1."""
    for i in range(n):
        pa = phi0 + (phi1 - phi0) * i / n + gap
        pb = phi0 + (phi1 - phi0) * (i + 1) / n - gap
        prof = [ell(Rr, k, zb, pa, off1), ell(Rr, k, zb, pb, off1), ell(Rr, k, zb, pb, off0), ell(Rr, k, zb, pa, off0)]
        a.prism_x(key, prof, x0, x1)


def strap(a, key, x0, x1, Rr, k, zb, off0, off1, m=8):
    """Cerclage continu sur la voute (une seule bande, m segments)."""
    prof = [ell(Rr, k, zb, math.pi * i / m, off1) for i in range(m + 1)]
    prof += [ell(Rr, k, zb, math.pi * (m - i) / m, off0) for i in range(m + 1)]
    a.prism_x(key, prof, x0, x1)


def vault_cap(a, key, x0, x1, Rr, k, zb, off=0.0, m=10):
    """Demi-ellipse pleine (fond ou joue du couvercle)."""
    prof = [ell(Rr, k, zb, math.pi * i / m, off) for i in range(m + 1)]
    a.prism_x(key, prof, x0, x1)


def edelweiss(a, key, M, r=0.5, h=0.09):
    """Edelweiss sculpte en relief : 9 bractees pointues (longueurs alternees) et un coeur bombe, plan XY local
    (normale +Z), transforme par M."""
    vs = []
    n = 9
    for j in range(n):
        th = 2 * math.pi * j / n + 0.15
        L = r * (1.0 if j % 2 == 0 else 0.78)
        u = Vector((math.cos(th), math.sin(th), 0.0))
        v = Vector((-u.y, u.x, 0.0))
        pts = [u * (0.14 * r), u * L, u * (0.5 * L) + v * (0.16 * r), u * (0.5 * L) - v * (0.16 * r),
               u * (0.48 * L) + Vector((0, 0, h))]
        vs += a.hull(key, [tuple(p) for p in pts])
    vs += a.cone(key, 0.24 * r, 1.35 * h, (0, 0, 0), seg=7, smooth=False, rtop=0.13 * r)
    S.xform(vs, M)
    return vs


def snowflake(a, key, L, w=0.11, t=0.07, M=None):
    """Flocon a 6 branches (plan XY local, z = 0..t), transforme par M."""
    vs = list(a.cyl(key, 0.2 * L, t, (0, 0, 0), seg=6, smooth=False))
    for j in range(6):
        th = R(90 + 60 * j)
        u = Vector((math.cos(th), math.sin(th), 0))
        vs += a.beam(key, (0, 0, t / 2), tuple(u * L + Vector((0, 0, t / 2))), w, t)
        base = u * (0.58 * L) + Vector((0, 0, t / 2))
        for s in (-1, 1):
            d = Matrix.Rotation(R(s * 45), 3, "Z") @ u
            vs += a.beam(key, tuple(base), tuple(base + d * 0.3 * L), w * 0.8, t)
    if M is not None:
        S.xform(vs, M)
    return vs


def front(x, y, z):
    """Matrice : plan XY local pose sur la face avant (+Y), normale locale +Z -> +Y."""
    return Matrix.Translation(Vector((x, y, z))) @ Matrix.Rotation(R(-90), 4, "X")


# =========================================================================================================
# Caisse, lit lumineux, charnieres
class Chest:
    def __init__(self, W, D, z0, zt, ov=0.06):
        self.W, self.D, self.z0, self.zt, self.ov = W, D, z0, zt, ov
        self.zb = zt + GAP                 # dessous du couvercle
        self.yh = -(D / 2 + ov)            # axe de charniere (arriere du couvercle)
        self.markers = {}


def body(a, c, wood, rows=3, e=0.07):
    """Caisse : noyau cache, rebord interieur, planches exterieures a joints (lisibles en qualite basse)."""
    W, D, z0, zt = c.W, c.D, c.z0, c.zt
    g0 = a.group
    a.group = "Base"
    a.bx(wood, (-W / 2 + e, -D / 2 + e, z0), (W / 2 - e, D / 2 - e, zt - RIM))
    t = WALL
    a.bx(wood, (-W / 2 + e, D / 2 - e - t, zt - RIM), (W / 2 - e, D / 2 - e, zt), grain=(1, 0, 0))
    a.bx(wood, (-W / 2 + e, -D / 2 + e, zt - RIM), (W / 2 - e, -D / 2 + e + t, zt), grain=(1, 0, 0))
    a.bx(wood, (-W / 2 + e, -D / 2 + e + t, zt - RIM), (-W / 2 + e + t, D / 2 - e - t, zt), grain=(0, 1, 0))
    a.bx(wood, (W / 2 - e - t, -D / 2 + e + t, zt - RIM), (W / 2 - e, D / 2 - e - t, zt), grain=(0, 1, 0))
    h = (zt - z0) / rows
    jg = 0.05
    for i in range(rows):
        za = z0 + i * h + (jg / 2 if i else 0.0)
        zb = z0 + (i + 1) * h - (jg / 2 if i < rows - 1 else 0.0)
        a.bx(wood, (-W / 2, D / 2 - e, za), (W / 2, D / 2, zb), grain=(1, 0, 0))
        a.bx(wood, (-W / 2, -D / 2, za), (W / 2, -D / 2 + e, zb), grain=(1, 0, 0))
        a.bx(wood, (-W / 2, -D / 2 + e, za), (-W / 2 + e, D / 2 - e, zb), grain=(0, 1, 0))
        a.bx(wood, (W / 2 - e, -D / 2 + e, za), (W / 2, D / 2 - e, zb), grain=(0, 1, 0))
    # lit lumineux (Neon, couleur de la rarete posee par le code) + fente lumineuse sous le couvercle
    a.group = "Glow"
    i0 = e + t
    a.bx("Light", (-W / 2 + i0, -D / 2 + i0, zt - RIM), (W / 2 - i0, D / 2 - i0, zt - RIM + 0.1))
    s0, s1 = 0.05, 0.16   # retrait de la fente derriere la face des planches, epaisseur
    a.bx("Light", (-W / 2 + s0, D / 2 - s1, zt), (W / 2 - s0, D / 2 - s0, c.zb))
    a.bx("Light", (-W / 2 + s0, -D / 2 + s0, zt), (W / 2 - s0, -D / 2 + s1, c.zb))
    a.bx("Light", (-W / 2 + s0, -D / 2 + s1, zt), (-W / 2 + s1, D / 2 - s1, c.zb))
    a.bx("Light", (W / 2 - s1, -D / 2 + s1, zt), (W / 2 - s0, D / 2 - s1, c.zb))
    a.group = g0
    c.markers["GlowCenter"] = ((0.0, 0.0, zt - RIM + 0.1), None)
    c.markers["BeamOrigin"] = ((0.0, 0.0, zt + 0.35), (0.0, 0.0, 1.0))


def hinges(a, c, key, xs, r=0.09, L=0.5, leaf=0.55):
    """Charnieres fixes (groupe Hinge) : noeuds sur l'axe du couvercle + pattes vissees au dos de la caisse."""
    g0 = a.group
    a.group = "Hinge"
    for x in xs:
        a.cyl(key, r, L, (x - L / 2, c.yh, c.zb), rot=(0, R(90), 0), seg=8, smooth=True)
        a.bx(key, (x - L / 2 + 0.03, -c.D / 2 - 0.05, c.zt - leaf), (x + L / 2 - 0.03, -c.D / 2, c.zt + 0.02))
        a.bx(key, (x - L / 2 + 0.03, c.yh - 0.02, c.zt - 0.02), (x + L / 2 - 0.03, -c.D / 2, c.zb - 0.01))
    a.group = g0
    c.markers["LidHinge"] = ((0.0, c.yh, c.zb), None)


def corner_brackets(a, c, key, z0, z1, w=0.24, t=0.05):
    """Cornieres verticales (fer ou argent) sur les 4 aretes."""
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * c.W / 2, sy * c.D / 2
            a.bx(key, (min(x, x - sx * w), min(y, y + sy * t), z0), (max(x, x - sx * w), max(y, y + sy * t), z1))
            a.bx(key, (min(x, x + sx * t), min(y, y - sy * w), z0), (max(x, x + sx * t), max(y, y - sy * w), z1))


def band(a, c, key, z, h=0.16, t=0.05, x_lim=None):
    """Bande horizontale autour de la caisse."""
    W, D = c.W, c.D
    a.bx(key, (-W / 2 - t, D / 2, z), (W / 2 + t, D / 2 + t, z + h))
    a.bx(key, (-W / 2 - t, -D / 2 - t, z), (W / 2 + t, -D / 2, z + h))
    a.bx(key, (-W / 2 - t, -D / 2, z), (-W / 2, D / 2, z + h))
    a.bx(key, (W / 2, -D / 2, z), (W / 2 + t, D / 2, z + h))


def lock_plate(a, c, key, w=0.5, h=0.62, ornate=False):
    """Plaque de serrure (fixe, groupe courant) sur le haut de la face avant, trou de serrure en creux simule."""
    y = c.D / 2
    z1 = c.zt - 0.04
    a.bx(key, (-w / 2, y, z1 - h), (w / 2, y + 0.06, z1), bevel=0.02)
    a.bx(key, (-0.05, y + 0.06, z1 - h * 0.62), (0.05, y + 0.1, z1 - h * 0.36))
    a.cyl(key, 0.075, 0.04, (0, y + 0.06, z1 - h * 0.3), rot=(R(-90), 0, 0), seg=8, smooth=False)
    if ornate:
        a.cone(key, 0.14, 0.22, (0, y + 0.03, z1 - h - 0.02), rot=(R(180), 0, 0), seg=4, smooth=False)


def collider(c, top):
    cols = V.Cols()
    hw = max(c.W / 2 + 0.1, c.foot[0] / 2)
    hd = max(c.D / 2 + 0.1, c.foot[1] / 2)
    cols.add("Body", (-hw, -hd, 0.0), (hw, hd, top))
    return cols


def recenter(a, c, cols_top):
    """Recentre toute la geometrie en X et Y (boite de FinishImport centree sur l'origine) ; decale les reperes."""
    mn = Vector((1e9, 1e9, 1e9))
    mx = -mn
    for b in a.bms.values():
        for v in b.verts:
            for i in range(3):
                mn[i] = min(mn[i], v.co[i])
                mx[i] = max(mx[i], v.co[i])
    d = Vector((-(mn.x + mx.x) / 2, -(mn.y + mx.y) / 2, 0.0))
    for b in a.bms.values():
        for v in b.verts:
            v.co += d
    c.markers = {k: (tuple(Vector(p) + d), look) for k, (p, look) in c.markers.items()}
    c.shift = d
    cols = collider(c, cols_top)
    for b in cols:
        b["c"] = b["c"] + d
    return cols, (mn + d, mx + d)


# =========================================================================================================
# 1. COFFRE EN PIN : petit coffre bas, pin clair, couvercle PLAT, ferrures simples (4 MeshParts)
def b_pine(a):
    c = Chest(3.4, 2.3, 0.2, 2.42)
    c.foot = (3.4, 2.4)
    wood = "WoodLight"
    # patins
    a.group = "Base"
    for sx in (-1, 1):
        a.bx(wood, (sx * (c.W / 2 - 0.55) - 0.2, -c.D / 2 - 0.05, 0.0), (sx * (c.W / 2 - 0.55) + 0.2, c.D / 2 + 0.05, c.z0),
             grain=(0, 1, 0))
    body(a, c, wood, rows=3)
    # tasseaux d'angle (bois)
    a.group = "Base"
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * c.W / 2, sy * c.D / 2
            a.bx(wood, (min(x, x - sx * 0.26), min(y, y + sy * 0.06), c.z0), (max(x, x - sx * 0.26), max(y, y + sy * 0.06), c.zt),
                 grain=(0, 0, 1))
    # couvercle plat : fond + 4 planches + 2 traverses + levre avant
    a.group = "Lid"
    zb, ov = c.zb, c.ov
    L0, L1 = -c.W / 2 - ov, c.W / 2 + ov
    D0, D1 = -c.D / 2 - ov, c.D / 2 + ov
    a.bx(wood, (L0 + 0.04, D0 + 0.04, zb), (L1 - 0.04, D1 - 0.04, zb + 0.16), grain=(1, 0, 0))
    n = 4
    dw = (D1 - D0) / n
    for i in range(n):
        a.bx(wood, (L0, D0 + i * dw + 0.025, zb + 0.16), (L1, D0 + (i + 1) * dw - 0.025, zb + 0.42), grain=(1, 0, 0))
    for sx in (-1, 1):
        a.bx(wood, (sx * (c.W / 2 - 0.55) - 0.2, D0 - 0.02, zb + 0.42), (sx * (c.W / 2 - 0.55) + 0.2, D1 + 0.02, zb + 0.53),
             grain=(0, 1, 0))
    a.bx(wood, (-0.32, D1, zb + 0.05), (0.32, D1 + 0.14, zb + 0.3), bevel=0.03)
    top = zb + 0.53
    # ferrures simples (groupe Hinge, fixes) : equerres d'angle en haut et en bas, plaque de serrure, charnieres
    a.group = "Hinge"
    for zz in ((c.z0, c.z0 + 0.42), (c.zt - 0.42, c.zt)):
        corner_brackets(a, c, "Iron", zz[0], zz[1], w=0.36, t=0.04)
    lock_plate(a, c, "Iron", w=0.42, h=0.5)
    a.group = None
    hinges(a, c, "Iron", (-c.W / 2 + 0.75, c.W / 2 - 0.75), L=0.44)
    cols, bb = recenter(a, c, top)
    return dict(c=c, cols=cols, top=top, base_key=wood, lid_key=wood, lid_main=wood,
                doc=["Petit coffre bas en **pin clair** (`WoodLight`, texture bois brut déjà envoyée), sur deux patins, "
                     "couvercle **plat** à 4 planches et 2 traverses, lèvre avant ; **ferrures simples** en fer : équerres "
                     "d'angle, plaque de serrure, 2 charnières. 4 MeshParts : le plus simple des quatre."])


# =========================================================================================================
# 2. COFFRE ALPIN : bois sombre, couvercle en VOUTE, cerclages de fer, edelweiss sculptes (6 MeshParts)
def b_alpine(a):
    c = Chest(3.9, 2.5, 0.2, 2.3)
    c.foot = (4.3, 2.6)
    wood = "WoodDark"
    k = 0.66
    Rr = c.D / 2 + c.ov
    body(a, c, wood, rows=3)
    # edelweiss sculptes sur la face avant (bois de la caisse)
    a.group = "Base"
    zc = c.z0 + (c.zt - c.z0) * 0.47
    for sx in (-1, 1):
        edelweiss(a, wood, front(sx * 0.92, c.D / 2, zc), r=0.42)
    # couvercle en voute : fond plein, 6 planches courbes, joues
    a.group = "Lid"
    zb = c.zb
    cap = 0.14
    X0, X1 = -c.W / 2 - c.ov, c.W / 2 + c.ov
    vault_cap(a, wood, X0 + cap, X1 - cap, Rr, k, zb, off=-0.06, m=10)
    arc_band(a, wood, X0 + cap, X1 - cap, Rr, k, zb, -0.08, 0.0, n=6, gap=0.012)
    for sx in (-1, 1):
        x0, x1 = (X0, X0 + cap) if sx < 0 else (X1 - cap, X1)
        vault_cap(a, wood, x0, x1, Rr, k, zb, off=0.0, m=10)
    # grand edelweiss sculpte et incruste de bois clair au sommet du couvercle (vu par la camera d'ouverture) : le
    # contraste clair sur sombre reste lisible en qualite basse, ou le relief seul disparait
    edelweiss(a, "WoodLight", on_vault(Rr, k, zb, R(70), 0.0, 0.0), r=0.58, h=0.12)
    # fer du couvercle (groupe Lid) : 2 cerclages, moraillon
    xs = (-c.W / 2 + 0.55, c.W / 2 - 0.55)
    for x in xs:
        strap(a, "Iron", x - 0.17, x + 0.17, Rr, k, zb, -0.01, 0.06, m=8)
    a.bx("Iron", (-0.16, Rr, zb - 0.38), (0.16, Rr + 0.07, zb + 0.12))
    a.cyl("Iron", 0.08, 0.34, (-0.17, Rr + 0.07, zb + 0.08), rot=(0, R(90), 0), seg=6)
    top = zb + k * Rr + 0.06
    # fer fixe (groupe Hinge) : bandes haute et basse, cornieres, montants dans le prolongement des cerclages,
    # poignees laterales, pieds, plaque de serrure
    a.group = "Hinge"
    band(a, c, "Iron", c.z0, h=0.18)
    band(a, c, "Iron", c.zt - 0.2, h=0.18)
    corner_brackets(a, c, "Iron", c.z0, c.zt, w=0.26, t=0.05)
    for x in xs:
        for sy in (-1, 1):
            y = sy * c.D / 2
            a.bx("Iron", (x - 0.17, min(y, y + sy * 0.05), c.z0), (x + 0.17, max(y, y + sy * 0.05), c.zt))
    for sx in (-1, 1):
        x = sx * c.W / 2
        zh = c.z0 + (c.zt - c.z0) * 0.62
        a.bx("Iron", (min(x, x + sx * 0.06), -0.34, zh - 0.18), (max(x, x + sx * 0.06), 0.34, zh + 0.18))
        a.beam("Iron", (x + sx * 0.05, -0.4, zh), (x + sx * 0.28, -0.4, zh - 0.28), 0.09, 0.09)
        a.beam("Iron", (x + sx * 0.05, 0.4, zh), (x + sx * 0.28, 0.4, zh - 0.28), 0.09, 0.09)
        a.beam("Iron", (x + sx * 0.28, -0.45, zh - 0.28), (x + sx * 0.28, 0.45, zh - 0.28), 0.1, 0.1)
        for sy in (-1, 1):
            a.bx("Iron", (sx * c.W / 2 - (0.3 if sx > 0 else -0.0) - (0 if sx > 0 else 0.0), sy * c.D / 2 - 0.15, 0.0),
                 (sx * c.W / 2 + (0.0 if sx > 0 else 0.3), sy * c.D / 2 + 0.15, c.z0))
    lock_plate(a, c, "Iron", w=0.5, h=0.66)
    a.group = None
    hinges(a, c, "Iron", xs, L=0.5)
    cols, bb = recenter(a, c, top)
    return dict(c=c, cols=cols, top=top, base_key=wood, lid_key=wood, lid_main=wood,
                doc=["Coffre moyen en **bois sombre** (`WoodDark`, planches texturées déjà envoyées), couvercle en "
                     "**voûte**, **ferrures de fer** (bandes, cornières, montants, 2 cerclages sur le couvercle, poignées, "
                     "pieds, moraillon), **3 edelweiss sculptés** en relief dans le bois (2 sur la face avant, 1 grand sur "
                     "le couvercle, **incrusté de bois clair** `WoodLight` pour rester lisible en qualité basse). 6 MeshParts."])


# =========================================================================================================
# 3. COFFRE DU SOMMET : socle et piliers de PIERRE, bois sombre, ferrures d'ARGENT, couvercle haut GIVRE (6 MeshParts)
def b_summit(a):
    c = Chest(4.0, 2.7, 0.5, 2.45)
    c.foot = (4.9, 3.5)
    wood = "WoodDark"
    k = 0.72
    Rr = c.D / 2 + c.ov
    # socle de pierre a gradin + 4 piliers d'angle
    a.group = "Base"
    a.bx("Stone", (-2.45, -1.75, 0.0), (2.45, 1.75, 0.3), bevel=0.06)
    a.bx("Stone", (-2.25, -1.55, 0.3), (2.25, 1.55, c.z0), bevel=0.04)
    pil = 0.46
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (c.W / 2 + 0.02), sy * (c.D / 2 + 0.02)
            a.bx("Stone", (x - pil / 2, y - pil / 2, c.z0), (x + pil / 2, y + pil / 2, c.zt - 0.08), bevel=0.04)
    body(a, c, wood, rows=3)
    # couvercle haut en voute (bois) + croute de givre (Snow) et glacons au bord avant
    a.group = "Lid"
    zb = c.zb
    cap = 0.16
    X0, X1 = -c.W / 2 - c.ov, c.W / 2 + c.ov
    vault_cap(a, wood, X0 + cap, X1 - cap, Rr, k, zb, off=-0.06, m=10)
    arc_band(a, wood, X0 + cap, X1 - cap, Rr, k, zb, -0.08, 0.0, n=7, gap=0.012)
    for sx in (-1, 1):
        x0, x1 = (X0, X0 + cap) if sx < 0 else (X1 - cap, X1)
        vault_cap(a, wood, x0, x1, Rr, k, zb, off=0.0, m=10)
    # givre : croute irreguliere sur le haut de la voute, debordant un peu sur les joues
    m = 9
    phi0, phi1 = R(28), R(158)
    prof = []
    for i in range(m + 1):
        ph = phi0 + (phi1 - phi0) * i / m
        prof.append(ell(Rr, k, zb, ph, 0.1 + 0.04 * math.sin(i * 2.1)))
    for i in range(m + 1):
        ph = phi1 - (phi1 - phi0) * i / m
        prof.append(ell(Rr, k, zb, ph, -0.01))
    a.prism_x("Snow", prof, X0 - 0.04, X1 + 0.04)
    for j, (x, ph, s) in enumerate(((-1.1, R(80), 0.34), (0.5, R(96), 0.42), (1.45, R(70), 0.28), (-0.2, R(120), 0.3))):
        y, z = ell(Rr, k, zb, ph, 0.08)
        a.ico("Snow", 1.0, (x, y, z), scale=(s * 1.6, s, s * 0.45), sub=1)
    # glacons de givre sous le bord avant du couvercle
    for i, x in enumerate((-1.6, -1.15, -0.62, 0.55, 1.05, 1.62)):
        hh = 0.22 + 0.12 * ((i * 7) % 3) / 2
        a.cone("Snow", 0.07, hh, (x, Rr + 0.02, zb + 0.02), rot=(R(180), 0, 0), seg=5, smooth=False)
    top = zb + k * Rr + 0.14
    # argent (groupe Hinge, fixe) : chapeaux des piliers, bande haute, plaque de serrure ouvragee, flocon en applique
    a.group = "Hinge"
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (c.W / 2 + 0.02), sy * (c.D / 2 + 0.02)
            a.bx("Silver", (x - pil / 2 - 0.03, y - pil / 2 - 0.03, c.zt - 0.08), (x + pil / 2 + 0.03, y + pil / 2 + 0.03, c.zt))
            a.cone("Silver", 0.2, 0.28, (x, y, c.zt), seg=4, smooth=False, twist=R(45))
    band(a, c, "Silver", c.zt - 0.22, h=0.14, t=0.045)
    band(a, c, "Silver", c.z0, h=0.12, t=0.045)
    lock_plate(a, c, "Silver", w=0.56, h=0.7, ornate=True)
    snowflake(a, "Silver", 0.42, M=front(0.0, c.D / 2 + 0.02, c.z0 + 0.72))
    a.group = None
    hinges(a, c, "Silver", (-c.W / 2 + 0.7, c.W / 2 - 0.7), L=0.5, r=0.1)
    cols, bb = recenter(a, c, top)
    return dict(c=c, cols=cols, top=top, base_key=wood, lid_key=wood, lid_main=wood,
                doc=["Grand coffre **bois et pierre** : socle à gradin et 4 piliers d'angle en **pierre** (`Stone`, "
                     "texture déjà envoyée), caisse en bois sombre, **ferrures d'argent** (`Silver` : chapeaux pointus des "
                     "piliers, 2 bandes, serrure ouvragée, flocon en applique sur la face avant, charnières), couvercle "
                     "en voûte haute couvert de **givre** (`Snow` : croûte irrégulière, congères, 6 glaçons au bord "
                     "avant). 6 MeshParts."])


# =========================================================================================================
# 4. COFFRE DE L'AURORE : socle et piliers de GLACE, bois nuit, argent, couvercle de GLACE a cimier de cristaux,
#    rubans de LUEUR AURORALE (6 MeshParts)
def b_glow(a):
    c = Chest(4.3, 2.85, 0.5, 2.45)
    c.foot = (5.3, 3.8)
    wood = "NightWood"
    k = 0.66
    Rr = c.D / 2 + c.ov
    # socle de glace a facettes + 4 piliers de cristal hexagonaux a pointe
    a.group = "Base"
    a.cone("Crystal", 2.0, 0.55, (0, 0, 0), seg=8, smooth=False, rtop=1.82, twist=R(22.5), scale=(1.32, 0.94, 1.0))
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (c.W / 2 + 0.12), sy * (c.D / 2 + 0.05)
            a.cyl("Crystal", 0.26, c.zt - c.z0 + 0.05, (x, y, c.z0), seg=6, smooth=False)
            a.cone("Crystal", 0.26, 0.42, (x, y, c.zt + 0.05), seg=6, smooth=False)
    body(a, c, wood, rows=3)
    # couvercle de glace en voute a facettes (peu de segments) + cimier de 3 cristaux
    a.group = "Lid"
    zb = c.zb
    X0, X1 = -c.W / 2 - c.ov + 0.05, c.W / 2 + c.ov - 0.05
    vault_cap(a, "Crystal", X0, X1, Rr, k, zb, off=0.0, m=7)
    yy, zz = ell(Rr, k, zb, math.pi / 2, -0.05)
    for (dx, dy, r, h, tilt) in ((0.0, 0.0, 0.3, 0.56, 0), (-0.42, -0.1, 0.2, 0.36, -18), (0.42, 0.08, 0.2, 0.39, 16)):
        a.cone("Crystal", r, h, (dx, yy + dy, zz), rot=(0, R(tilt), 0), seg=5, smooth=False)
    # rubans de lueur aurorale ondulant sur la voute (Neon, visibles au repos) + liseres des joues
    for x0 in (-c.W / 4 - 0.15, c.W / 4 + 0.15):
        pts = []
        m = 10
        for i in range(m + 1):
            ph = R(14) + (R(166) - R(14)) * i / m
            y, z = ell(Rr, k, zb, ph, 0.025)
            pts.append(Vector((x0 + 0.22 * math.sin(i * 1.25), y, z)))
        for p0, p1 in zip(pts, pts[1:]):
            a.beam("Aurora", tuple(p0), tuple(p1), 0.16, 0.05)
    for sx in (-1, 1):
        x = sx * (X1 + 0.005) if sx > 0 else X0 - 0.005
        prof = [ell(Rr, k, zb, math.pi * i / 7, 0.0) for i in range(8)] + \
               [ell(Rr, k, zb, math.pi * (7 - i) / 7, -0.09) for i in range(8)]
        a.prism_x("Aurora", prof, min(x, x + sx * 0.03), max(x, x + sx * 0.03))
    top = zz + 0.56
    # argent (groupe Hinge, fixe) : bandes, plaque de serrure ouvragee, flocon, charnieres
    a.group = "Hinge"
    band(a, c, "Silver", c.zt - 0.22, h=0.14, t=0.045)
    band(a, c, "Silver", c.z0, h=0.12, t=0.045)
    lock_plate(a, c, "Silver", w=0.56, h=0.7, ornate=True)
    snowflake(a, "Silver", 0.46, M=front(0.0, c.D / 2 + 0.02, c.z0 + 0.75))
    for sx in (-1, 1):
        snowflake(a, "Silver", 0.26, M=front(sx * 1.35, c.D / 2 + 0.02, c.z0 + 1.0))
    a.group = None
    hinges(a, c, "Silver", (-c.W / 2 + 0.75, c.W / 2 - 0.75), L=0.5, r=0.1)
    cols, bb = recenter(a, c, top)
    return dict(c=c, cols=cols, top=top, base_key=wood, lid_key="Crystal", lid_main="Crystal",
                doc=["Le plus grand et le plus haut : **glace et bois**. Socle de glace à facettes et 4 piliers de "
                     "**cristal** hexagonaux à pointe (`Crystal`, matière Ice), caisse en **bois nuit** (`NightWood`), "
                     "ferrures d'**argent** (bandes, serrure ouvragée, 3 flocons, charnières), couvercle de **glace** à "
                     "facettes et **cimier de 3 cristaux**, **lueur aurorale** au repos : 2 rubans ondulants et 2 liserés "
                     "Neon `Aurora` sur le couvercle. 6 MeshParts."])


# =========================================================================================================
SPECS = []


def add(kind, fn, title, rarity_demo):
    name = f"{PFX}{kind}_A"
    store = {}

    def builder(a, fn=fn, store=store):
        info = fn(a)
        store.update(info)
        return info
    SPECS.append(dict(name=name, kind=kind, builder=builder, store=store, title=title, file=f"chest_{kind.lower()}_a",
                      demo=rarity_demo))


add("Pine", b_pine, "coffre en pin", ("Rare", "4682DC"))
add("Alpine", b_alpine, "coffre alpin", ("Épique", "9650C8"))
add("Summit", b_summit, "coffre du sommet", ("Légendaire", "E2B03C"))
add("Glow", b_glow, "coffre de l'aurore", ("Divine", "F0C85A"))


# =========================================================================================================
# Rendus
def glow_mats(objs, rarity_hex=None, lit=True):
    for o in objs:
        k = o.name.split(".")[0].rsplit("_", 1)[-1]
        if k == "Light":
            if lit and rarity_hex:
                o.data.materials[0] = V.simple_mat(f"M_Glow_{rarity_hex}", rarity_hex, 0.3, emit=3.0)
            else:
                o.data.materials[0] = V.simple_mat("M_Glow_rest", GLOW_REST, 0.6)
        elif k == "Aurora":
            o.data.materials[0] = V.simple_mat("M_Aurora_glow", "59E8B5", 0.3, emit=2.2)
        elif k == "Crystal":
            o.data.materials[0] = V.simple_mat("M_Crystal_prev", "BFE9FF", 0.08, emit=0.25)
        elif k == "Silver":
            m = V.simple_mat("M_Silver_prev", "D5DBE3", 0.25)
            b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            b.inputs["Metallic"].default_value = 1.0
            o.data.materials[0] = m


def flat_mats(objs):
    """Couleurs plates de la palette (aucune texture, aucun reflet) : approximation de la qualite basse."""
    for o in objs:
        k = o.name.split(".")[0].rsplit("_", 1)[-1]
        hx = K.PALETTE[k][0] if k in K.PALETTE else "FF00FF"
        if k == "Light":
            hx = GLOW_REST
        emit = 1.5 if k == "Aurora" else 0.0
        o.data.materials[0] = V.simple_mat(f"M_flat_{k}", hx, 1.0, emit=emit)


def copies(b, coll, loc, angle=0.0, rarity_hex=None):
    out = []
    c = b["spec"]["store"]["c"]
    h = Vector(c.markers["LidHinge"][0]) * U
    Mopen = Matrix.Translation(h) @ Matrix.Rotation(R(angle), 4, "X") @ Matrix.Translation(-h)
    M = Matrix.Translation(Vector(loc) * U)
    for o in b["objs"]:
        cp = o.copy()
        cp.data = o.data
        coll.objects.link(cp)
        cp.matrix_world = (M @ Mopen @ o.matrix_world) if "_Lid_" in o.name else (M @ o.matrix_world)
        cp.hide_render = False
        out.append(cp)
    if rarity_hex:
        for cp in out:
            if cp.name.split(".")[0].endswith("_Light"):
                cp.data = cp.data.copy()
                cp.data.materials[0] = V.simple_mat(f"M_Glow_{rarity_hex}", rarity_hex, 0.3, emit=3.0)
    return out


def compose(sc, built, out, res=(2000, 820), flat=False, samples=48):
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    coll = bpy.data.collections.new("ComposeChests")
    sc.collection.children.link(coll)
    made = []
    x = 0.0
    made += V.person(coll, x + 1.2, 0.0)
    x -= 2.2
    for b in built:
        W = b["bbox"][1].x - b["bbox"][0].x
        made += copies(b, coll, (x - W / 2, 0.0, 0.0))
        made += copies(b, coll, (x - 1.5 * W - 0.9, 0.0, 0.0), LID_OPEN_DEG, rarity_hex=b["spec"]["demo"][1])
        x -= 2 * W + 3.2
    if flat:
        flat_mats(made)
    S.render_view(sc, (x + 0.6, -3.0, 0.0), (2.6, 3.0, 5.2), out, res=res, samples=samples, direction=(0.0, 1.0, 0.62),
                  lens=45, zoom=2.25)
    for o in made:
        bpy.data.objects.remove(o)
    return out


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
        glow_mats(b["objs"], lit=False)
    sheet = os.path.join(mdir, "chests_sheet.png")
    compose(sc, built, sheet)
    print("SHEET chests_sheet.png 2000x820", flush=True)
    lowq = os.path.join(mdir, "chests_lowq.png")
    compose(sc, built, lowq, res=(800, 330), flat=True, samples=4)
    print("SHEET chests_lowq.png 800x330", flush=True)
    return [f"assets/models/{CAT}/chests_sheet.png", f"assets/models/{CAT}/chests_lowq.png"]


# =========================================================================================================
# Script de finition Studio (genere)
def cf_marker(p, look):
    q = V.rb(p)
    if look is None:
        return f"CFrame.new({V.num(q[0])}, {V.num(q[1])}, {V.num(q[2])})"
    d = V.rb(look)
    return (f"CFrame.lookAt(Vector3.new({V.num(q[0])}, {V.num(q[1])}, {V.num(q[2])}), "
            f"Vector3.new({V.num(q[0] + d[0])}, {V.num(q[1] + d[1])}, {V.num(q[2] + d[2])}))")


def write_finish(path, models):
    L = ["--!strict",
         f"-- {os.path.basename(path)} : GÉNÉRÉ par tools/blender/model_chests.py (ne pas éditer à la main).",
         "-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.",
         "-- Les 4 coffres de la boutique v2 (ouverture dans le monde, docs/ui/OUVERTURE_COFFRE.md §2 et §12).",
         "-- Usage (Studio Director, MET_Sandbox, mode Édition, APRÈS le « oui » du créateur pour ce lot) :",
         "--   0. créer le dossier ReplicatedStorage.MET_Assets.Chests s'il n'existe pas ;",
         "--   1. envoi Open Cloud (un envoi par FBX), insert_asset dans Workspace.MET_ImportStaging, puis FinishImport :"]
    for m in models:
        x, y, z = m["size"]
        L.append(f"--      FinishImport {{ name = \"{m['name']}\", folder = \"{FOLDER}\", x = {V.num(x, 2)}, y = {V.num(y, 2)}, "
                 f"z = {V.num(z, 2)}, parts = {m['parts']} }}")
    L += ["--   2. sélectionner le ou les Models rangés dans ReplicatedStorage.MET_Assets.Chests et coller ce fichier dans la",
          "--      barre de commande.",
          "-- Pour chaque coffre : MeshParts ancrées, sans collision ; couleurs hors palette (EXTRA) ; SurfaceAppearance (images",
          "-- DÉJÀ envoyées) sur le bois et la pierre ; pièces renommées pour le code ; PrimaryPart `Base` (pivot du modèle",
          "-- inchangé : au sol, au centre, face avant vers -Z) ; Attachment `Hinge` sous `Base` (charnière, axe X, angle",
          "-- positif = ouverture) ; Model `Lid` dont le pivot est sur la charnière ; `Glow` en Neon éteint (couleur posée",
          "-- par ChestOpening) avec une PointLight `LidLight` à 0 ; Part invisible `Markers` (LidHinge, GlowCenter,",
          "-- BeamOrigin) ; dossier `Colliders` ; attributs. Enfin le Model prend le nom de son genre (Pine, Alpine, Summit,",
          "-- Glow), comme l'attend ChestOpening (MET_Assets.Chests.<genre>) ; son nom d'origine reste dans `MET_AssetName`.",
          "-- Ne refait rien sur un coffre déjà fini (Markers présent). Annulable (Ctrl+Z). Statut : généré, NON exécuté.",
          "local Selection = game:GetService(\"Selection\")",
          "local ChangeHistoryService = game:GetService(\"ChangeHistoryService\")",
          "",
          "local RENAME_TO_KIND = true -- false : garder MET_Chest_<Genre>_A (ChestOpening ne le trouverait pas)",
          f"local GLOW_REST = Color3.fromHex(\"{GLOW_REST}\") -- Neon éteint : lit et fente sombres au repos",
          f"local LID_OPEN_DEG = {LID_OPEN_DEG}",
          "",
          "-- Couleur, normale (OpenGL), rugosité : copies _met Poly Haven CC0 (IDs de rental_l1_v2_FICHE.md)",
          "local MAPS: { [string]: { string } } = {"]
    for k, (tex, tile, ids) in V.TEX.items():
        L.append(f"\t{k} = {{ \"rbxassetid://{ids[0]}\", \"rbxassetid://{ids[1]}\", \"rbxassetid://{ids[2]}\" }}, -- {tex}, 1 image = {tile} m")
    L += ["}",
          "-- Clés absentes de la copie Studio d'ApplyPalette (mêmes valeurs que le kit des récompenses, Art Bible §46)",
          "local EXTRA: { [string]: { color: string, material: Enum.Material } } = {"]
    L += [f"\t{k} = {{ color = \"{v[0]}\", material = Enum.Material.{v[1]} }}," for k, v in KEYS.items()]
    L += ["}",
          "",
          "type Box = { name: string, cf: CFrame, size: Vector3 }",
          "type Spec = { kind: string, baseKey: string, lidKey: string, hinge: CFrame, markers: { [string]: CFrame }, colliders: { Box } }",
          "local SPECS: { [string]: Spec } = {"]
    for m in models:
        L.append(f"\t{m['name']} = {{")
        L.append(f"\t\tkind = \"{m['kind']}\",")
        L.append(f"\t\tbaseKey = \"{m['base_key']}\",")
        L.append(f"\t\tlidKey = \"{m['lid_main']}\",")
        hp, _ = m["markers"]["LidHinge"]
        L.append(f"\t\thinge = {cf_marker(hp, None)},")
        L.append("\t\tmarkers = {")
        for nm in ("LidHinge", "GlowCenter", "BeamOrigin"):
            p, look = m["markers"][nm]
            L.append(f"\t\t\t{nm} = {cf_marker(p, look)},")
        L.append("\t\t},")
        L.append("\t\tcolliders = {")
        for name, cfv, s, truss in m["cols"].luau():
            L.append(f"\t\t\t{{ name = \"{name}\", cf = CFrame.new({cfv}), size = Vector3.new({s[0]:.3f}, {s[1]:.3f}, {s[2]:.3f}) }},")
        L.append("\t\t},")
        L.append("\t},")
    L += ["}",
          "",
          "local function invisiblePart(name: string, cf: CFrame, size: Vector3, collide: boolean): Part",
          "\tlocal p = Instance.new(\"Part\")",
          "\tp.Name = name",
          "\tp.Anchored = true",
          "\tp.CanCollide = collide",
          "\tp.CanQuery = collide",
          "\tp.CanTouch = false",
          "\tp.CastShadow = false",
          "\tp.Transparency = 1",
          "\tp.Size = size",
          "\tp.CFrame = cf",
          "\treturn p",
          "end",
          "",
          "local recording = ChangeHistoryService:TryBeginRecording(\"MET : finition des coffres\")",
          "local done = 0",
          "for _, root in Selection:Get() do",
          "\tif not root:IsA(\"Model\") then",
          "\t\twarn(`[MET] Ignoré (pas un Model) : {root:GetFullName()}`)",
          "\t\tcontinue",
          "\tend",
          "\tlocal model = root :: Model",
          "\tlocal stored = model:GetAttribute(\"MET_AssetName\")",
          "\tlocal assetName = if typeof(stored) == \"string\" then stored else model.Name",
          "\tlocal spec = SPECS[assetName]",
          "\tif spec == nil then",
          "\t\twarn(`[MET] Ignoré (coffre inconnu) : {model:GetFullName()}`)",
          "\t\tcontinue",
          "\tend",
          "\tif model:FindFirstChild(\"Markers\") then",
          "\t\twarn(`[MET] Déjà fini, rien refait : {model:GetFullName()}`)",
          "\t\tcontinue",
          "\tend",
          "\tlocal pivot = model:GetPivot()",
          "\tlocal meshes: { MeshPart } = {}",
          "\tfor _, d in model:GetDescendants() do",
          "\t\tif d:IsA(\"MeshPart\") then",
          "\t\t\ttable.insert(meshes, d)",
          "\t\tend",
          "\tend",
          "\tlocal base: MeshPart? = nil",
          "\tlocal lidMain: MeshPart? = nil",
          "\tlocal glow: MeshPart? = nil",
          "\tlocal lidParts: { MeshPart } = {}",
          "\tlocal maps = 0",
          "\tfor _, part in meshes do",
          "\t\tlocal group, key = string.match(part.Name, \"_(%a+)_(%a+)$\")",
          "\t\tpart.Anchored = true",
          "\t\tpart.CanCollide = false",
          "\t\tpart.CanTouch = false",
          "\t\tpart.CanQuery = false",
          "\t\tif group == nil or key == nil then",
          "\t\t\twarn(`[MET] Pièce sans groupe ni clé : {part:GetFullName()}`)",
          "\t\t\tcontinue",
          "\t\tend",
          "\t\tpart:SetAttribute(\"MET_Group\", group)",
          "\t\tpart:SetAttribute(\"MET_Key\", key)",
          "\t\tlocal extra = EXTRA[key]",
          "\t\tif extra then",
          "\t\t\tpart.Color = Color3.fromHex(extra.color)",
          "\t\t\tpart.Material = extra.material",
          "\t\tend",
          "\t\tif key == \"Light\" or key == \"Aurora\" then",
          "\t\t\tpart.CastShadow = false",
          "\t\tend",
          "\t\tlocal ids = MAPS[key]",
          "\t\tif ids and not part:FindFirstChildOfClass(\"SurfaceAppearance\") then",
          "\t\t\tlocal ok, err = pcall(function()",
          "\t\t\t\tlocal sa = Instance.new(\"SurfaceAppearance\")",
          "\t\t\t\tsa.ColorMap = ids[1]",
          "\t\t\t\tsa.NormalMap = ids[2]",
          "\t\t\t\tsa.RoughnessMap = ids[3]",
          "\t\t\t\tsa.Parent = part",
          "\t\t\tend)",
          "\t\t\tif ok then",
          "\t\t\t\tmaps += 1",
          "\t\t\telse",
          "\t\t\t\twarn(`[MET] SurfaceAppearance refusée sur {part:GetFullName()} : {err}`)",
          "\t\t\tend",
          "\t\tend",
          "\t\t-- noms pour le code : Base, Glow, Lid<Clé>, <Groupe><Clé> (aucune autre pièce ne s'appelle Lid ou Hinge)",
          "\t\tif group == \"Glow\" then",
          "\t\t\tpart.Name = \"Glow\"",
          "\t\t\tpart.Material = Enum.Material.Neon",
          "\t\t\tpart.Color = GLOW_REST",
          "\t\t\tpart.CastShadow = false",
          "\t\t\tglow = part",
          "\t\telseif group == \"Base\" and key == spec.baseKey then",
          "\t\t\tpart.Name = \"Base\"",
          "\t\t\tbase = part",
          "\t\telseif group == \"Lid\" then",
          "\t\t\tpart.Name = \"Lid\" .. key",
          "\t\t\ttable.insert(lidParts, part)",
          "\t\t\tif key == spec.lidKey then",
          "\t\t\t\tlidMain = part",
          "\t\t\tend",
          "\t\telse",
          "\t\t\tpart.Name = group .. key",
          "\t\tend",
          "\tend",
          "\tif base == nil or lidMain == nil or glow == nil then",
          "\t\twarn(`[MET] {assetName} : Base, couvercle ou Glow introuvable, coffre non fini`)",
          "\t\tcontinue",
          "\tend",
          "\tlocal basePart = base :: MeshPart",
          "\tlocal lidPart = lidMain :: MeshPart",
          "\tlocal glowPart = glow :: MeshPart",
          "\t-- PrimaryPart Base, sans déplacer le pivot du modèle (au sol, au centre, LookVector = face avant)",
          "\tmodel.PrimaryPart = basePart",
          "\tbasePart.PivotOffset = basePart.CFrame:ToObjectSpace(pivot)",
          "\tlocal hingeWorld = pivot * spec.hinge",
          "\tlocal hinge = Instance.new(\"Attachment\")",
          "\thinge.Name = \"Hinge\"",
          "\thinge.Parent = basePart",
          "\thinge.WorldCFrame = hingeWorld",
          "\t-- Couvercle : Model `Lid`, pivot sur la charnière (PrimaryPart = pièce principale du couvercle)",
          "\tlocal lid = Instance.new(\"Model\")",
          "\tlid.Name = \"Lid\"",
          "\tfor _, p in lidParts do",
          "\t\tp.Parent = lid",
          "\tend",
          "\tlid.PrimaryPart = lidPart",
          "\tlidPart.PivotOffset = lidPart.CFrame:ToObjectSpace(hingeWorld)",
          "\tlid.Parent = model",
          "\tlocal light = Instance.new(\"PointLight\")",
          "\tlight.Name = \"LidLight\"",
          "\tlight.Brightness = 0",
          "\tlight.Range = 12",
          "\tlight.Shadows = false",
          "\tlight.Parent = glowPart",
          "\tlocal folder = Instance.new(\"Folder\")",
          "\tfolder.Name = \"Colliders\"",
          "\tfor _, b in spec.colliders do",
          "\t\tinvisiblePart(b.name, pivot * b.cf, b.size, true).Parent = folder",
          "\tend",
          "\tfolder.Parent = model",
          "\tlocal host = invisiblePart(\"Markers\", pivot, Vector3.new(0.2, 0.2, 0.2), false)",
          "\tlocal nMarkers = 0",
          "\tfor nm, cf in spec.markers do",
          "\t\tlocal att = Instance.new(\"Attachment\")",
          "\t\tatt.Name = nm",
          "\t\tatt.CFrame = cf",
          "\t\tatt.Parent = host",
          "\t\tnMarkers += 1",
          "\tend",
          "\thost.Parent = model",
          "\tmodel:SetAttribute(\"ChestKind\", spec.kind)",
          "\tmodel:SetAttribute(\"MET_AssetName\", assetName)",
          "\tmodel:SetAttribute(\"LidOpenDeg\", LID_OPEN_DEG)",
          "\tif RENAME_TO_KIND then",
          "\t\tlocal parent = model.Parent",
          "\t\tif parent and parent:FindFirstChild(spec.kind) == nil then",
          "\t\t\tmodel.Name = spec.kind",
          "\t\telse",
          "\t\t\twarn(`[MET] {assetName} : un « {spec.kind} » existe déjà dans {if parent then parent:GetFullName() else \"?\"}, nom gardé`)",
          "\t\tend",
          "\tend",
          "\tdone += 1",
          "\tprint(`[MET] {assetName} -> {model.Name} : {#meshes} MeshParts, {maps} SurfaceAppearance, couvercle {#lidParts} pièce(s), "
          "{#spec.colliders} Part(s) de collision, {nMarkers} repères`)",
          "end",
          "if recording then",
          "\tChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)",
          "end",
          "print(`[MET] Coffres de la boutique v2 : {done} modèle(s) finis`)"]
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")


# =========================================================================================================
# Fiche d'import
def write_fiche(path, models, renders, blend_rel):
    fr = V.fr
    L = [f"# Import — Coffres de la boutique v2 (ouverture dans le monde) — {V.TODAY}", "",
         "Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, "
         "pas vérifié en jeu. Import seulement après le « oui » du créateur pour ce lot (DEC-025).", "",
         "Commande : Studio Director, agent Art permanent (DEC-088). Sources : `docs/ui/OUVERTURE_COFFRE.md` §2 et §12 "
         "(contrat de `ChestOpening`), `docs/design/ECONOMIE_BOUTIQUE_V2.md` §2.2 (4 coffres : `Pine`, `Alpine`, `Summit`, "
         "`Glow` = coffre de l'aurore), Art Bible §46 (clés `Silver`, `NightWood`, `Crystal`, `Aurora`) et §47 (raretés).",
         "", "**Crescendo de rareté** lisible à trois indices : **taille** (hauteur 3,0 → 4,0 studs, largeur 3,5 → 5,1), "
         "**silhouette** (couvercle plat → voûte → voûte haute givrée sur socle de pierre → voûte de glace à cimier de "
         "cristaux sur socle de glace) et **matière** (pin clair et fer → bois sombre, fer et edelweiss → pierre, bois, "
         "argent et givre → glace, bois nuit, argent et lueur aurorale).",
         "", "Ces 4 modèles sont **dédiés à la scène d'ouverture** (4 à 6 MeshParts, contrat `Base` / `Lid` / `Hinge` / `Glow`). "
         "Les coffres du kit des récompenses (`MET_KitReward_Chest_*`, Art Bible §46, 11 à 16 MeshParts) restent "
         "des objets de décor (podium, fin de chapitre) ; ils ne sont pas remplacés.",
         "", "## Fichiers", "",
         "- Script : `tools/blender/model_chests.py` (régénérable, rien à la main) : "
         "`blender --background --factory-startup --python tools/blender/model_chests.py -- . [--no-render]`",
         f"- Source : `{blend_rel}`"]
    for m in models:
        L.append(f"- Export : `{m['fbx']}` ({m['fbx_kb']} Ko) → `{m['name']}`")
    for r in renders:
        L.append(f"- Image de contrôle : `{r}`")
    L.append("- Finition Studio : `tools/blender/finish_chests_studio.luau` (généré, non exécuté)")
    L += ["", "## Synthèse (mesurée sur les FBX relus)", "",
          "| Modèle | Coffre | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Planche (rareté du lit) |",
          "|---|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        L.append(f"| `{m['name']}` | {m['title']} (`{m['kind']}`) | {fr(x)} × {fr(y)} × {fr(z)} | {m['rr']['triangles']} / "
                 f"{BUDGET} | {len(m['rr']['parts'])} | {m['demo'][0]} |")
    tp = [m["rr"]["triangles"] for m in models]
    L += ["", f"**4 coffres** : {sum(tp)} triangles en tout ; hauteur mesurée de {fr(min(m['rr']['size_studio'][1] for m in models))} "
          f"à {fr(max(m['rr']['size_studio'][1] for m in models))} studs (avatar : 5 studs). Aucune boîte `_Anchor` : le "
          "centre de la boîte englobante est à l'origine (vérifié à la relecture : colonne « centre » ci-dessous)."]
    for m in models:
        rr = m["rr"]
        cx = (rr["min_studs"][0] + rr["max_studs"][0]) / 2
        cy = (rr["min_studs"][1] + rr["max_studs"][1]) / 2
        L += ["", f"## `{m['name']}` — {m['title']}", "",
              "| Mesure (FBX relu) | Valeur |", "|---|---|",
              f"| Triangles | **{rr['triangles']}** (budget {BUDGET}) |",
              f"| MeshParts | {len(rr['parts'])} |",
              f"| Size dans Studio (X × Y × Z) | **{fr(rr['size_studio'][0])} × {fr(rr['size_studio'][1])} × {fr(rr['size_studio'][2])} "
              f"studs** ({fr(rr['size_studio'][0] * U)} × {fr(rr['size_studio'][1] * U)} × {fr(rr['size_studio'][2] * U)} m) |",
              f"| Centre de la boîte (X ; Y Blender, studs) | {fr(cx, 3)} ; {fr(cy, 3)} |",
              f"| Sous le sol | {'OUI (à corriger)' if rr['below_ground'] else 'non'} |",
              "", "| MeshPart (FBX) | Triangles | Matière Roblox | Couleur | Nom après finition |", "|---|---|---|---|---|"]
        for pn in sorted(rr["parts"]):
            grp, key = pn.rsplit("_", 2)[-2:]
            hx, mat, *_ = K.PALETTE.get(key, ("?", "?"))
            if grp == "Glow":
                after, mat, hx = "`Glow` (+ PointLight `LidLight`)", "Neon", GLOW_REST + " au repos"
            elif grp == "Base" and key == m["base_key"]:
                after = "`Base` (PrimaryPart, Attachment `Hinge`)"
            elif grp == "Lid":
                after = f"`Lid.Lid{key}`" + (" (PrimaryPart du couvercle)" if key == m["lid_main"] else "")
            else:
                after = f"`{grp}{key}`"
            tex = f" + SurfaceAppearance `{V.TEX[key][0]}`" if key in V.TEX else ""
            L.append(f"| `{pn}` | {rr['parts'][pn]} | {mat}{tex} | #{hx} | {after} |")
        L += ["", m["doc"][0], "",
              "Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :", "",
              "| Repère | Position (x ; y ; z) | Orientation |", "|---|---|---|"]
        for nm in ("LidHinge", "GlowCenter", "BeamOrigin"):
            p, look = m["markers"][nm]
            o = "axes du modèle (rotation autour de X)" if nm == "LidHinge" else ("—" if look is None else
                                                                                 "LookVector " + V.frv(V.rb(look), 0))
            L.append(f"| `{nm}` | {V.frv(V.rb(p))} | {o} |")
        L += ["", "Collisions : dossier `Colliders`, 1 Part invisible `Body` (caisse, socle et couvercle fermé) ; aucune "
              "MeshPart ne collisionne (ChestOpening coupe aussi les collisions du clone)."]
    L += ["", "## Contrat pour le code (ChestOpening, OUVERTURE_COFFRE §12)", "",
          "- Rangement : `ReplicatedStorage.MET_Assets.Chests.<Pine|Alpine|Summit|Glow>` : `FinishImport` range "
          "`MET_Chest_<Genre>_A`, puis la finition **renomme le Model en son genre** (`RENAME_TO_KIND = true`) ; nom "
          "d'origine dans l'attribut `MET_AssetName`, genre dans `ChestKind`, angle conseillé dans `LidOpenDeg` (105).",
          "- `PrimaryPart` = `Base` (bois de la caisse), `PivotOffset` réglé pour que le pivot reste au sol, au centre, "
          "face avant (serrure) vers −Z.",
          "- `Hinge` : **Attachment** sous `Base`, sur l'axe des charnières (arrière du couvercle, en bas), axes du modèle : "
          "`CFrame.Angles(angle, 0, 0)` avec un angle **positif** lève le bord avant (vérifié dans Blender : couvercle "
          "ouvert à 105° sur la planche). Aucune autre pièce ne s'appelle `Hinge` ni `Lid` (les ferrures s'appellent "
          "`HingeIron` / `HingeSilver`).",
          "- `Lid` : **Model** (pièces `Lid<Clé>`), `PrimaryPart` = pièce principale, pivot **sur la charnière**.",
          "- `Glow` : une MeshPart Neon : le **lit lumineux** dans la caisse (visible couvercle ouvert) et la **fente** de "
          "0,07 stud entre la caisse et le couvercle (« fente lumineuse » de §2, en retrait de 0,05 stud). Au repos : "
          f"Neon éteint #{GLOW_REST} (invisible couvercle fermé, simple joint sombre) ; `ChestOpening` pose la couleur de "
          "la rareté (`setLight`). PointLight `LidLight` (Brightness 0, Range 12, sans ombre) déjà posée.",
          "- `Markers` : `LidHinge` (= charnière), `GlowCenter` (dessus du lit lumineux), `BeamOrigin` (au-dessus du lit, "
          "LookVector vers le haut) pour `RarityBeam`.",
          "- Coffre de l'aurore : rubans `LidAurora` (Neon `Aurora` #59E8B5) **allumés au repos** ; teinte animable par le "
          "code si voulu (même script que les objets Divins, Art Bible §47.3)."]
    L += ["", "## Checklist d'import (Studio Director, DEC-025, après le « oui » du créateur)", "",
          "1. Créer `ReplicatedStorage.MET_Assets.Chests` s'il n'existe pas (FinishImport ne crée pas le dossier).",
          "2. Open Cloud `POST /assets/v1/assets` : **un seul envoi par FBX** (type Model, 4 envois), puis `insert_asset` "
          "dans `Workspace.MET_ImportStaging`. Aucune image nouvelle (SurfaceAppearance = IDs déjà envoyés).",
          "3. `FinishImport` (contrôle ± 2 %) :"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        L.append(f"   - `FinishImport {{ name = \"{m['name']}\", folder = \"{FOLDER}\", x = {V.num(x, 2)}, y = {V.num(y, 2)}, "
                 f"z = {V.num(z, 2)}, parts = {len(m['rr']['parts'])} }}`")
    L += ["4. Sélectionner les 4 Models, coller `tools/blender/finish_chests_studio.luau` ; sortie attendue : une ligne "
          "`[MET] MET_Chest_<Genre>_A -> <Genre> : n MeshParts, n SurfaceAppearance, couvercle n pièce(s), 1 Part(s) de "
          "collision, 3 repères` par coffre, puis `4 modèle(s) finis`.",
          "5. Palette : `Silver`, `NightWood`, `Crystal`, `Aurora` ne sont pas dans la copie Studio d'ApplyPalette : la "
          "finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut signaler « clé inconnue », sans "
          "conséquence.",
          "6. Contrôle : barre de commande client de OUVERTURE_COFFRE §13 (`O.Play({ kind = \"Summit\", … })`) pour chaque "
          "genre : le coffre sort de la neige face au joueur, la fente prend la couleur, le couvercle bascule vers "
          "l'arrière sur sa charnière (pas vers l'avant, pas autour du centre).",
          "7. Captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5), coffre à côté "
          "d'un avatar ; image `docs/reports/import-coffres-studio-<date>.jpg`.", ""]
    L += ["## Limites", "",
          "- Rien n'est importé ni vu dans Studio : orientation de la charnière, sens d'ouverture et rendu Neon / Ice à "
          "confirmer au premier essai (point 6 de la checklist).",
          "- `chests_lowq.png` est une **approximation** de la qualité basse (couleurs plates, petite image) faite dans "
          "Blender, pas une capture Roblox.",
          "- Le givre du coffre du sommet est en matière `Snow` (opaque) ; la glace du coffre de l'aurore en `Ice` sans "
          "transparence (choix sûr en qualité basse).",
          "- Edelweiss et flocons : relief simple (bractées en pyramides), pas de sculpture fine ; la lisibilité de "
          "l'edelweiss sombre sur bois sombre dépend de la lumière (vérifier en Studio).",
          "- Aucun son, aucune animation dans le FBX : l'ouverture est jouée par `ChestOpening`."]
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")


# =========================================================================================================
def main():
    sc = K.reset_scene()
    top = bpy.data.collections.new("MET_chests")
    sc.collection.children.link(top)
    built = []
    for s in SPECS:
        b = V.make(s["name"], s["builder"], top)
        b.update(spec=s)
        mn, mx = V.bbox_studs(b["objs"])
        b["bbox"] = (mn, mx)
        print(f"BUILT {s['name']} tris={b['tris']} parts={len(b['objs'])} size_studio=({mx.x - mn.x:.2f}, {mx.z - mn.z:.2f}, "
              f"{mx.y - mn.y:.2f}) min=({mn.x:.2f}, {mn.y:.2f}, {mn.z:.2f}) max=({mx.x:.2f}, {mx.y:.2f}, {mx.z:.2f})", flush=True)
        built.append(b)
    mdir = os.path.join(root, "assets", "models", CAT)
    for b in built:
        b["fbx_rel"] = f"assets/models/{CAT}/{b['spec']['file']}.fbx"
        V.export_fbx(b["objs"], os.path.join(root, b["fbx_rel"]))
    renders = render(sc, built, mdir) if DO_RENDER else []
    blend_rel = f"assets/blender/{CAT}/{CAT}.blend"
    V.save_blend(os.path.join(root, blend_rel))
    models, oks = [], []
    for b in built:
        s, st = b["spec"], b["spec"]["store"]
        rr = V.reread(os.path.join(root, b["fbx_rel"]))
        cx = (rr["min_studs"][0] + rr["max_studs"][0]) / 2
        cy = (rr["min_studs"][1] + rr["max_studs"][1]) / 2
        n = len(rr["parts"])
        h = rr["size_studio"][1]
        ok = (rr["triangles"] == b["tris"] and rr["triangles"] < BUDGET and not rr["below_ground"] and 4 <= n <= 6
              and 2.9 <= h <= 4.1 and abs(cx) < 0.01 and abs(cy) < 0.01)
        print(f"FBX_REREAD {s['name']} tris={rr['triangles']} parts={n} size_studio={rr['size_studio']} centre=({cx:.3f}, {cy:.3f}) "
              f"below={rr['below_ground']} ok={ok}", flush=True)
        oks.append(ok)
        c = st["c"]
        models.append(dict(name=s["name"], kind=s["kind"], title=s["title"], demo=s["demo"], fbx=b["fbx_rel"],
                           fbx_kb=os.path.getsize(os.path.join(root, b["fbx_rel"])) // 1024, rr=rr, size=rr["size_studio"],
                           parts=n, cols=st["cols"], markers=c.markers, base_key=st["base_key"], lid_main=st["lid_main"],
                           doc=st["doc"]))
        with open(os.path.join(mdir, f"{s['file']}_parts.json"), "w", encoding="utf-8") as f:
            json.dump(dict(name=s["name"], kind=s["kind"], triangles=rr["triangles"], parts=rr["parts"],
                           size_studio=rr["size_studio"],
                           markers={k: [round(v, 3) for v in V.rb(p)] for k, (p, _) in c.markers.items()},
                           colliders=[x["name"] for x in st["cols"]], date=V.TODAY), f, indent=1, ensure_ascii=False)
    json.dump({m["name"]: dict(kind=m["kind"], tris=m["rr"]["triangles"], parts=m["parts"], size=m["size"], kb=m["fbx_kb"])
               for m in models}, open(os.path.join(mdir, "chests_summary.json"), "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    write_finish(os.path.join(root, "tools", "blender", "finish_chests_studio.luau"), models)
    write_fiche(os.path.join(root, "docs", "reports", f"import-coffres-{V.TODAY}.md"), models, renders, blend_rel)
    print(f"CHESTS_DONE ok={all(oks)} tris={sum(m['rr']['triangles'] for m in models)} renders={len(renders)}", flush=True)


main()
