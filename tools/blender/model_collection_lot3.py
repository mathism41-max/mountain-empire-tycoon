# model_collection_lot3.py : COLLECTION V6, LOT 3 : objets portes et tenus, priorite Noel
# (ECONOMIE_BOUTIQUE_V2 §16.5.6 et §17.4 ; ids de src/shared/Config/Catalog.luau ; planche 182g pour les lance-boules ;
# ordre de docs/reports/art-collection-v6-audit-2026-12-09.md : LauncherPine puis LtdNoelLauncher, maillages de base
# partages (sac commun, MittensKnit), pin's, puis les variantes simples LauncherGold et MittensLeather).
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main, rien telecharge,
# aucune IA generative, aucune ressource exterieure, rien copie d'un autre jeu, aucune marque ni texte (DEC-050).
# Usage : blender --background --factory-startup --python tools/blender/model_collection_lot3.py -- <racine> [--no-render]
# Produit : assets/blender/collection/collection_lot3.blend, assets/models/collection/<kit>.fbx (+ _parts.json),
#   planches assets/models/collection/collection_lot3_sheet.png et collection_lot3_porte.png,
#   tools/blender/finish_collection_lot3_studio.luau, docs/reports/import-collection-lot3-<date>.md
#
# METHODE DES KITS (DEC-084) : 4 FBX seulement pour 12 objets. Chaque FBX est un KIT = maillage de base partage + groupes
# propres a chaque variante. Le script de finition clone le kit en objets de la collection (`MET_Collection_<Id>`), retire
# les groupes des autres variantes et le repere `_Anchor`, recolore par cle : les variantes partagent les MEMES MeshId
# (un seul envoi Open Cloud par kit, memoire partagee sur PS5).
#  - MET_Collection_LauncherKit -> LauncherPine (Epique), LauncherGold (Legendaire, recoloration), LtdNoelLauncher (Limited,
#    groupe `Noel` : houx, ruban, etoile de cristal) ; les futurs LauncherEmber / LauncherAurora seront des variantes du kit.
#  - MET_Collection_PackKit     -> PackGuide (groupe `Rope`), PackSnowshoe (groupe `Snowshoes`), PackIceAxe (groupe `IceAxe`)
#  - MET_Collection_MittensKit  -> MittensKnit (groupes `LeftKnit`, `RightKnit`), MittensLeather (`LeftFur`, `RightFur`)
#  - MET_Collection_PinKit      -> PinFlake, PinChamois, PinChairlift, PinEdelweiss (motifs en relief, AUCUNE image)
# Reperes de port (Attachments) : `Grip` (lance-boules, main droite), `BodyBackAttachment` (sacs), `LeftGripAttachment` /
# `RightGripAttachment` (moufles, orientation des mains R15), `BodyFrontAttachment` (pin's, sur le cote gauche du torse).
import bpy, bmesh, sys, os, math, json, re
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
CAT = "collection"

KEYS = {
    # lance-boules
    "Pine": ("C99A5B", "Wood", 0.60, 0.0, False, "pin clair verni : corps du lance-boules en pin (Epique)"),
    "Forged": ("2A2D33", "Metal", 0.45, 1.0, False, "fer forge des volutes, bagues et levre (meme couleur que Iron, piece a part pour les variantes)"),
    "GemViolet": ("9650C8", "Neon", 0.30, 0.0, False, "pierre violette du lance-boules en pin (lueur Epique)"),
    "Gold": ("E2B03C", "Metal", 0.30, 1.0, False, "or (reprise du lot K) : corps du lance-boules dore"),
    "GoldDark": ("B8862B", "Metal", 0.35, 1.0, False, "or sombre : mecanique du lance-boules dore (ressort, pontet)"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton (reprise) : volutes du lance-boules dore, boucles et lanterne des sacs"),
    "GoldLight": ("FFD27A", "Neon", 0.30, 0.0, False, "coeur dore (reprise) : pierre du lance-boules dore"),
    "NightIron": ("16161C", "Foil", 0.25, 1.0, False, "fer noirci irise (reprise du lot 2, Limited) : Reflectance 0,25"),
    "Iris": ("4B2A7A", "Neon", 0.30, 0.0, False, "lisere irise (reprise, Limited) : teinte qui glisse violet, sarcelle, vert, cuivre (code)"),
    "Crystal": ("BFE9FF", "Ice", 0.10, 0.0, False, "cristal de glace (reprise) : etoile et pierre du lance-boules de Noel"),
    "Holly": ("1F5A32", "SmoothPlastic", 0.35, 0.0, False, "feuilles de houx (Noel)"),
    # sacs
    "Canvas": ("8C7B57", "Fabric", 0.95, 0.0, False, "toile de sac kaki chaud"),
    "LeatherDark": ("3E2C22", "Leather", 0.60, 0.0, False, "cuir sombre (reprise de la glisse) : fond, rabat et bretelles des sacs"),
    # moufles
    "WoolRed": ("B3262E", "Fabric", 0.95, 0.0, False, "laine rouge tricotee des moufles"),
    "LeatherTan": ("8A5A36", "Leather", 0.60, 0.0, False, "cuir fauve des moufles fourrees"),
    "Fur": ("D8CBB0", "Fabric", 0.95, 0.0, False, "fourrure creme (reprise du lot 2) : revers des moufles de cuir"),
    # pin's
    "Pewter": ("8F8B82", "Metal", 0.55, 1.0, False, "etain mat des pin's (Commun : rien qui brille)"),
    "EnamelNight": ("1B2A4E", "SmoothPlastic", 0.30, 0.0, False, "email bleu nuit (pin's flocon)"),
    "EnamelSky": ("7FB2DA", "SmoothPlastic", 0.30, 0.0, False, "email bleu ciel (pin's du telesiege)"),
    "EnamelFir": ("2F5A3E", "SmoothPlastic", 0.30, 0.0, False, "email vert sapin (pin's edelweiss)"),
    "Hide": ("7A5232", "SmoothPlastic", 0.40, 0.0, False, "robe brune du chamois (pin's)"),
    "InkDark": ("2A2420", "SmoothPlastic", 0.40, 0.0, False, "cornes noires du chamois (pin's)"),
}
S.register_keys(KEYS)
EMIT = {"Light": ("FFB65C", 2.0), "GoldLight": ("FFD27A", 2.2), "Iris": ("7A4FC0", 2.4), "GemViolet": ("9650C8", 2.2)}
REFLECT = {"NightIron": 0.25}
TRANSP = {"Crystal": 0.25}
KIT_INFO = {}


# =========================================================================================================
# Outils de geometrie (studs, Blender : +Y = avant = -Z Roblox, +Z = haut)
def sweep(a, key, pts, r, sides=5, closed=False, caps=True, smooth=True, rs=None):
    """Tube de section ronde (sides cotes) le long d'une polyligne, reperes transportes (pas de vrille)."""
    b = a.bm(key)
    pts = [Vector(p) for p in pts]
    n = len(pts)
    T = []
    for i in range(n):
        if closed:
            d = pts[(i + 1) % n] - pts[(i - 1) % n]
        else:
            d = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
        T.append(d.normalized())
    ref = Vector((0, 0, 1)) if abs(T[0].z) < 0.9 else Vector((1, 0, 0))
    N = (ref - T[0] * ref.dot(T[0])).normalized()
    rings = []
    for i in range(n):
        N = (N - T[i] * N.dot(T[i])).normalized()
        Bv = T[i].cross(N)
        rr = r * (rs[i] if rs else 1.0)
        rings.append([b.verts.new(pts[i] + (N * math.cos(2 * math.pi * k / sides) + Bv * math.sin(2 * math.pi * k / sides)) * rr)
                      for k in range(sides)])
    for i in range(n if closed else n - 1):
        r0, r1 = rings[i], rings[(i + 1) % n]
        for k in range(sides):
            j = (k + 1) % sides
            f = b.faces.new((r0[k], r0[j], r1[j], r1[k]))
            f.smooth = smooth
    if caps and not closed:
        b.faces.new(list(reversed(rings[0])))
        b.faces.new(rings[-1])
    return rings


def ribbon(a, key, pts, w, t, side=(1, 0, 0)):
    """Sangle plate (largeur w le long de `side`, epaisseur t) le long d'une polyligne, d'un seul tenant."""
    b = a.bm(key)
    pts = [Vector(p) for p in pts]
    n = len(pts)
    side = Vector(side)
    rings = []
    for i in range(n):
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        s = (side - d * side.dot(d)).normalized()
        nn = d.cross(s).normalized()
        rings.append([b.verts.new(pts[i] + s * sx * w / 2 + nn * ny * t / 2) for sx, ny in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    for i in range(n - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(4):
            j = (k + 1) % 4
            b.faces.new((r0[k], r0[j], r1[j], r1[k]))
    b.faces.new(rings[0])
    b.faces.new(list(reversed(rings[-1])))


AX = {"X": (Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))),
      "Y": (Vector((0, 1, 0)), Vector((1, 0, 0)), Vector((0, 0, 1))),
      "Z": (Vector((0, 0, 1)), Vector((1, 0, 0)), Vector((0, 1, 0)))}


def ring_tube(a, key, c, axis, ro, ri, L, seg=12):
    """Bague (anneau epais) d'axe X, Y ou Z centree en c : faces exterieure, interieure et deux couronnes."""
    b = a.bm(key)
    ax, u, w = AX[axis]
    c = Vector(c)
    rings = []
    for r, off in ((ro, -L / 2), (ro, L / 2), (ri, L / 2), (ri, -L / 2)):
        rings.append([b.verts.new(c + ax * off + (u * math.cos(2 * math.pi * k / seg) + w * math.sin(2 * math.pi * k / seg)) * r)
                      for k in range(seg)])
    for i in range(4):
        r0, r1 = rings[i], rings[(i + 1) % 4]
        for k in range(seg):
            j = (k + 1) % seg
            f = b.faces.new((r0[k], r0[j], r1[j], r1[k]))
            f.smooth = i in (0, 2)


def sup_ring(c, hx, hy, z, n=12, e=4.0):
    """Anneau superellipse (coins arrondis) dans le plan XY a la hauteur z."""
    out = []
    for k in range(n):
        t = 2 * math.pi * (k + 0.5) / n
        cx, sy = math.cos(t), math.sin(t)
        out.append((c[0] + hx * math.copysign(abs(cx) ** (2 / e), cx), c[1] + hy * math.copysign(abs(sy) ** (2 / e), sy), z))
    return out


def octo(c, sx, sy, z):
    """Rectangle aux coins casses (8 points) dans le plan XY, centre c, cotes sx x sy."""
    x, y = c[0], c[1]
    hx, hy = sx / 2, sy / 2
    k = 0.3
    return [(x - hx, y - hy * (1 - k), z), (x - hx * (1 - k), y - hy, z), (x + hx * (1 - k), y - hy, z), (x + hx, y - hy * (1 - k), z),
            (x + hx, y + hy * (1 - k), z), (x + hx * (1 - k), y + hy, z), (x - hx * (1 - k), y + hy, z), (x - hx, y + hy * (1 - k), z)]


def spiral_yz(c, x, r0, r1, a0, turns, n=10):
    pts = []
    for i in range(n + 1):
        t = i / n
        ang = a0 + t * turns * 2 * math.pi
        r = r0 + (r1 - r0) * t
        pts.append((x, c[0] + r * math.cos(ang), c[1] + r * math.sin(ang)))
    return pts


def star_profile(r, inner=0.45, n=5, rot=0.0):
    return [((r if i % 2 == 0 else r * inner) * math.cos(math.pi / 2 + rot + i * math.pi / n),
             (r if i % 2 == 0 else r * inner) * math.sin(math.pi / 2 + rot + i * math.pi / n)) for i in range(2 * n)]


def finalize(a, markers, extra=None):
    """Recentre la boite en X et Y sur l'origine (pivot de FinishImport), pose `_Anchor` aux coins de la boite ;
    applique le meme decalage aux reperes (studs Blender)."""
    a.group = None
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for b in a.bms.values():
        for v in b.verts:
            lo = Vector(map(min, lo, v.co))
            hi = Vector(map(max, hi, v.co))
    c = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, 0.0))
    for b in a.bms.values():
        for v in b.verts:
            v.co -= c
    V.anchor(a, (lo.x - c.x, lo.y - c.y, 0.0), (hi.x - c.x, hi.y - c.y, hi.z))

    def sh(d):
        return {k: (tuple(Vector(p) - c), look) for k, (p, look) in d.items()}
    out = sh(markers)
    ex = {k: sh(v) for k, v in (extra or {}).items()}
    return out, ex, c


ROT_Y = (R(-90), 0, 0)   # axe Z local -> +Y (avant)
ROT_X = (0, R(90), 0)    # axe Z local -> +X


# =========================================================================================================
# 1. KIT DU LANCE-BOULES (planche 182g ; §16.5.6) : corps en pin (canon, boitier, crosse, poignee, poignee avant), ressort
#    et mecanique de fer, volutes forgees, medaillon a pierre violette ; groupe `Noel` (houx, noeud, etoile de cristal).
ZB = 1.05   # hauteur de l'axe du canon (studs) ; le bas de la poignee est au sol


def b_launcher_kit(a):
    P, I, F, G = "Pine", "Iron", "Forged", "GemViolet"
    # canon et tromblon
    a.cyl(P, 0.27, 1.30, (0, 0.25, ZB), rot=ROT_Y, seg=14)
    a.cyl(P, 0.27, 0.15, (0, 1.55, ZB), rot=ROT_Y, seg=14, r2=0.37)
    ring_tube(a, F, (0, 1.74, ZB), "Y", 0.405, 0.305, 0.12, seg=12)              # levre forgee
    a.cyl(I, 0.31, 0.02, (0, 1.70, ZB), rot=ROT_Y, seg=14)                       # ame sombre (fond du tromblon)
    for y in (0.42, 0.95, 1.46):                                                 # bagues
        a.cyl(F, 0.295, 0.07, (0, y - 0.035, ZB), rot=ROT_Y, seg=12, caps=False)
    a.box(I, (0.05, 0.12, 0.10), (0, 1.36, ZB + 0.31))                          # guidon
    # boitier
    a.box(P, (0.66, 0.95, 0.72), (0, -0.10, ZB - 0.04), bevel=0.06)
    for s in (-1, 1):
        ring_tube(a, F, (s * 0.335, -0.10, ZB), "X", 0.21, 0.14, 0.05, seg=10)  # medaillon
        a.uvsphere(G, 1.0, (s * 0.345, -0.10, ZB), scale=(0.07, 0.14, 0.14), seg=8, rings=5)
        for (c, r0, r1, a0, tu) in (((0.20, ZB - 0.22), 0.025, 0.13, 0.0, 1.15), ((-0.40, ZB + 0.15), 0.025, 0.12, math.pi, 1.15)):
            sweep(a, F, spiral_yz(c, s * 0.348, r0, r1, a0, s * tu, n=9), 0.024, sides=3)
    # ressort, tige, longeron, crosse
    hel = [(0.17 * math.cos(t * 2 * math.pi), -0.95 + 0.375 * t / 3.5, ZB + 0.03 + 0.17 * math.sin(t * 2 * math.pi))
           for t in [i / 6 for i in range(22)]]
    sweep(a, I, hel, 0.032, sides=3)
    a.cyl(I, 0.05, 0.45, (0, -1.0, ZB + 0.03), rot=ROT_Y, seg=6, caps=False)
    a.box(P, (0.18, 0.52, 0.12), (0, -0.77, ZB - 0.27))
    pts = []
    for (y, hw, z0, z1) in ((-0.95, 0.21, ZB - 0.30, ZB + 0.20), (-1.20, 0.205, ZB - 0.45, ZB + 0.19), (-1.42, 0.19, ZB - 0.55, ZB + 0.16)):
        for x in (-hw, hw):
            for z in (z0, z1):
                pts.append((x, y, z))
        for x in (-hw * 0.8, hw * 0.8):
            for z in (z0 - 0.03, z1 + 0.02):
                pts.append((x, y, z))
    a.hull(P, pts)
    a.hull(I, [(x, y, z) for x in (-0.2, 0.2) for y in (-1.42, -1.47) for z in (ZB - 0.57, ZB + 0.17)])  # plaque de couche
    # poignee pistolet, chape, pontet, detente
    a.hull(P, octo((0, -0.12), 0.24, 0.32, ZB - 0.36) + octo((0, -0.30), 0.22, 0.28, 0.06))
    a.hull(I, octo((0, -0.30), 0.24, 0.30, 0.0) + octo((0, -0.30), 0.24, 0.30, 0.06))
    sweep(a, I, [(0, 0.22, ZB - 0.38), (0, 0.22, ZB - 0.55), (0, 0.15, ZB - 0.66), (0, 0.0, ZB - 0.68), (0, -0.08, ZB - 0.62)],
          0.028, sides=4)
    a.box(I, (0.05, 0.05, 0.17), (0, 0.08, ZB - 0.48), rot=(R(15), 0, 0))
    # garde avant et poignee avant (main gauche)
    a.box(P, (0.34, 0.66, 0.16), (0, 0.92, ZB - 0.29), bevel=0.04)
    a.hull(P, octo((0, 1.0), 0.20, 0.22, ZB - 0.36) + octo((0, 0.95), 0.18, 0.20, ZB - 0.80))
    # ---- groupe Noel (variante Limited) : houx, baies, noeud de ruban, etoile de cristal sur le canon
    a.group = "Noel"
    H = Vector((-0.13, -0.02, ZB + 0.335))
    leaf = [(0, 0), (0.06, 0.05), (0.09, 0.08), (0.12, 0.05), (0.17, 0.08), (0.21, 0.05), (0.26, 0.07), (0.29, 0.03), (0.34, 0.0),
            (0.29, -0.03), (0.26, -0.07), (0.21, -0.05), (0.17, -0.08), (0.12, -0.05), (0.09, -0.08), (0.06, -0.05)]
    for rz, tilt in ((R(150), R(18)), (R(205), R(10)), (R(95), R(22))):
        Mx = Matrix.Translation(H) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(-tilt, 4, "Y") @ Matrix.Rotation(R(90), 4, "X")
        vs = a.prism("Holly", leaf, 0.025, (0, 0, 0))
        S.xform(vs, Mx)
    for d in ((0.05, 0.03, 0.04), (-0.02, 0.06, 0.05), (0.01, -0.04, 0.05)):
        a.uvsphere("Fabric", 0.05, tuple(H + Vector(d)), seg=6, rings=4)
    # noeud : deux boucles et deux pans qui tombent sur le flanc gauche du boitier
    for s in (-1, 1):
        loop = [H + Vector((0.0, s * (0.03 + 0.08 * (1 - math.cos(t))), 0.07 * math.sin(t))) for t in
                [2 * math.pi * i / 8 for i in range(8)]]
        sweep(a, "Fabric", [tuple(p) for p in loop], 0.024, sides=3, closed=True)
    for dy in (-0.06, 0.05):
        ribbon(a, "Fabric", [tuple(H + Vector((0, dy, 0))), (-0.30, -0.02 + dy * 1.6, ZB + 0.31), (-0.35, -0.02 + dy * 2.2, ZB + 0.23)],
               0.05, 0.012, side=(0, 1, 0))
    sc = Vector((0, 1.12, ZB + 0.27 + 0.20))
    a.cyl("Crystal", 0.035, 0.10, (0, 1.12, ZB + 0.24), seg=6, caps=False)
    a.prism("Crystal", star_profile(0.17, 0.45, 5), 0.05, tuple(sc), rot=(0, 0, R(90)))
    a.group = None
    markers = {"Grip": ((0, -0.205, 0.40), (0, 1, 0)), "SupportGrip": ((0, 0.975, ZB - 0.57), (0, 1, 0)),
               "Muzzle": ((0, 1.84, ZB), (0, 1, 0))}
    extra = {"gold": {"Glint": ((0, -0.10, ZB + 0.45), None)}, "noel": {"Glint": (tuple(sc), None)}}
    mk, ex, c = finalize(a, markers, extra)
    KIT_INFO["MET_Collection_LauncherKit"] = dict(markers=mk, extra=ex)
    return dict(cols=V.Cols(), markers=mk, transp=dict(TRANSP), attrs={"CollectionKit": "true"}, groups_doc=[
        "**Kit, pas un objet de la collection** : le script de finition en tire `LauncherPine`, `LauncherGold` et "
        "`LtdNoelLauncher` (clones : mêmes MeshId). Base commune (sans groupe) : corps en pin `Pine` (canon, tromblon, "
        "boîtier, crosse, poignée pistolet, garde et poignée avant), mécanique `Iron` (ressort, tige, âme du tromblon, guidon, "
        "pontet, détente, plaque de couche, chape), fer forgé `Forged` (lèvre, 3 bagues, 2 médaillons, 6 volutes), pierre "
        "`GemViolet` (Neon, une de chaque côté).",
        "Groupe `Noel` (gardé seulement par `LtdNoelLauncher`) : 3 feuilles de houx `Holly`, 3 baies et un nœud à 2 pans de "
        "ruban rouge `Fabric`, **étoile de cristal** `Crystal` dressée sur le canon (transparence 0,25).",
        "Repères : `Grip` (milieu de la poignée pistolet, regard vers la bouche) = point de la main droite "
        "(`RightGripAttachment`) ; `SupportGrip` (poignée avant, main gauche) ; `Muzzle` (sortie des boules, regard vers "
        "l'avant)."])


# =========================================================================================================
# 2. KIT DU SAC (sac commun aux 3 sacs Epiques) : toile, fond et rabat de cuir, poche, sangles et boucles de laiton,
#    bretelles, petite lanterne de laiton a lueur ambre (signature Epique : fer et lueur chaude), passant de piolet.
#    Groupes : `Rope` (corde lovee, PackGuide), `Snowshoes` (raquettes, PackSnowshoe), `IceAxe` (piolet, PackIceAxe).
#    Repere `BodyBackAttachment` : milieu du dos du torse R15 (le sac est derriere, regard de l'avatar vers -Z Roblox).
BACK_Z = 1.10


def b_pack_kit(a):
    C_, L_, B_ = "Canvas", "LeatherDark", "Brass"
    a.hull(C_, sup_ring((0, -0.44), 0.78, 0.40, 0.18) + sup_ring((0, -0.46), 0.84, 0.46, 1.0) + sup_ring((0, -0.42), 0.76, 0.40, 1.85)
           + sup_ring((0, -0.42), 0.6, 0.3, 2.0), smooth=True)
    a.hull(L_, sup_ring((0, -0.45), 0.80, 0.42, 0.0) + sup_ring((0, -0.46), 0.86, 0.48, 0.27))
    a.hull(L_, sup_ring((0, -0.43), 0.72, 0.38, 2.06) + sup_ring((0, -0.43), 0.70, 0.36, 2.10)
           + [(x, y, 1.35) for x in (-0.64, 0.64) for y in (-0.88, -0.96)], smooth=False)
    a.box(C_, (1.0, 0.24, 0.62), (0, -1.0, 0.72), bevel=0.06)                    # poche
    a.box(L_, (1.05, 0.27, 0.10), (0, -1.0, 1.05), bevel=0.02)                   # rabat de poche
    a.box(B_, (0.12, 0.04, 0.10), (0, -1.15, 0.96))
    for x in (-0.36, 0.36):                                                       # sangles du rabat et boucles
        ribbon(a, L_, [(x, -0.25, 2.115), (x, -0.80, 2.09), (x, -0.975, 1.70), (x, -0.995, 1.05)], 0.13, 0.03, side=(1, 0, 0))
        a.box(B_, (0.18, 0.04, 0.14), (x, -1.02, 1.36))
        a.box(L_, (0.14, 0.03, 0.10), (x, -1.03, 1.50))
    for s in (-1, 1):                                                             # bretelles
        x = s * 0.68
        ribbon(a, L_, [(x * 0.8, 0.03, 0.30), (x * 0.9, 0.04, 1.30), (x, 0.06, 1.85), (x, 0.30, 2.02), (x, 0.75, 2.0),
                       (x, 1.03, 1.82), (x, 1.06, 1.40)], 0.16, 0.04, side=(1, 0, 0))
        a.box(B_, (0.18, 0.04, 0.10), (x, 1.08, 1.50))
    # lanterne de laiton (lueur ambre, aucune PointLight) accrochee au flanc gauche
    lx, ly = -1.02, -0.46
    sweep(a, B_, [(-0.84, ly, 1.47), (-0.95, ly, 1.53), (-1.02, ly, 1.45), (lx, ly, 1.33)], 0.02, sides=4)
    a.cone(B_, 0.14, 0.12, (lx, ly, 1.20), seg=6, rtop=0.04)
    for dx in (-0.08, 0.08):
        for dy in (-0.08, 0.08):
            a.box(B_, (0.03, 0.03, 0.30), (lx + dx, ly + dy, 1.05))
    a.box("Light", (0.15, 0.15, 0.27), (lx, ly, 1.05))
    a.box(B_, (0.22, 0.22, 0.05), (lx, ly, 0.885))
    # passant de piolet (cuir), en bas a l'arriere
    shaft0, shaft1 = Vector((-0.40, -1.22, 0.10)), Vector((0.42, -1.22, 2.08))
    t_ = (0.40 - shaft0.z) / (shaft1.z - shaft0.z)
    px = shaft0.x + (shaft1.x - shaft0.x) * t_
    ribbon(a, L_, [(px - 0.13, -0.90, 0.40), (px - 0.13, -1.24, 0.40), (px - 0.07, -1.31, 0.40), (px + 0.07, -1.31, 0.40),
                   (px + 0.13, -1.24, 0.40), (px + 0.13, -0.90, 0.40)], 0.08, 0.03, side=(0, 0, 1))
    # ---- groupe Rope : corde de chanvre lovee sur le rabat, un brin qui pend
    a.group = "Rope"
    for k, (dz, dx) in enumerate(((0.0, 0.0), (0.105, 0.04))):
        loop = [(dx + 0.56 * math.cos(2 * math.pi * i / 16), -0.44 + 0.36 * math.sin(2 * math.pi * i / 16), 2.18 + dz)
                for i in range(16)]
        sweep(a, "Rope", loop, 0.065, sides=4, closed=True)
    sweep(a, "Rope", [(0.55, -0.62, 2.20), (0.74, -0.70, 2.0), (0.82, -0.74, 1.6), (0.80, -0.76, 1.25)], 0.05, sides=5)
    for x in (-0.36, 0.36):                                                       # liens sur la corde
        sweep(a, "Rope", [(x, -0.10, 2.13), (x, -0.08, 2.32), (x, -0.44, 2.40), (x, -0.80, 2.32), (x, -0.80, 2.13)], 0.03, sides=4)
    # ---- groupe Snowshoes : deux raquettes cintrees (frene) a lacage de cuir cru, sanglees sur l'arriere
    a.group = "Snowshoes"
    half = [(0.0, 0.0), (0.08, 0.25), (0.18, 0.55), (0.30, 0.90), (0.37, 1.20), (0.37, 1.45), (0.32, 1.68), (0.22, 1.85),
            (0.10, 1.93)]
    outline = half + [(0.0, 1.95)] + [(-u, v) for (u, v) in reversed(half[1:])]
    for s in (-1, 1):
        cx, ang, y = s * 0.40, s * R(-9), -1.20 - (0.03 if s > 0 else 0.0)

        def P2(u, v, dy=0.0):
            uu, vv = u * math.cos(ang) - v * math.sin(ang), u * math.sin(ang) + v * math.cos(ang)
            return (cx + uu, y + dy, 0.22 + vv)
        sweep(a, "WoodLight", [P2(u, v) for (u, v) in outline], 0.045, sides=4, closed=True)
        for v, hw in ((0.62, 0.21), (1.52, 0.33)):
            a.beam("WoodLight", P2(-hw, v), P2(hw, v), 0.06, 0.06)
        lace = [P2(u * 0.9, 0.06 + v * 0.94) for (u, v) in outline]
        a.hull("Rope", [p for q in lace for p in ((q[0], q[1] - 0.012, q[2]), (q[0], q[1] + 0.012, q[2]))])
        a.box("Rope", (0.30, 0.05, 0.12), P2(0, 1.15, -0.03), rot=(0, -ang, 0))
        for v in (0.75, 1.70):
            a.box("Rope", (0.06, 0.12, 0.06), P2(0, v, 0.05), rot=(0, -ang, 0))
    # ---- groupe IceAxe : piolet de bois (manche de frene, tete d'acier) en travers de l'arriere, tete en haut a droite
    a.group = "IceAxe"
    d = (shaft1 - shaft0).normalized()
    pdir = Vector((d.z, 0, -d.x))                                                 # perpendiculaire dans le plan XZ
    sp = shaft0 + d * 0.16
    S.rod(a, "WoodLight", tuple(sp), tuple(shaft1), 0.055, seg=6)
    a.cone("Steel", 0.055, 0.16, tuple(sp), rot=tuple((-d).to_track_quat("Z", "Y").to_euler()), seg=6)
    S.rod(a, "Steel", tuple(sp + d * 0.02), tuple(sp + d * 0.10), 0.065, seg=6)
    hc = shaft1 + d * 0.02
    a.box("Steel", (0.30, 0.10, 0.15), tuple(hc), rot=(0, math.atan2(-pdir.z, pdir.x), 0))
    pick = [hc + pdir * 0.12 + Vector((0, dy, dz)) for dy in (-0.045, 0.045) for dz in (-0.06, 0.06)]
    tip = hc + pdir * 0.62 - d * 0.20
    a.hull("Steel", [tuple(p) for p in pick] + [tuple(tip), tuple(tip + Vector((0, 0, 0.03)))])
    adz = [hc - pdir * 0.12 + Vector((0, dy, dz)) for dy in (-0.05, 0.05) for dz in (-0.06, 0.06)]
    blade = [hc - pdir * 0.44 - d * 0.05 + Vector((0, dy, dz)) for dy in (-0.11, 0.11) for dz in (-0.012, 0.012)]
    a.hull("Steel", [tuple(p) for p in adz + blade])
    a.group = None
    markers = {"BodyBackAttachment": ((0, 0, BACK_Z), (0, 1, 0))}
    mk, ex, c = finalize(a, markers)
    KIT_INFO["MET_Collection_PackKit"] = dict(markers=mk, extra=ex)
    return dict(cols=V.Cols(), markers=mk, attrs={"CollectionKit": "true"}, groups_doc=[
        "**Kit, pas un objet de la collection** : la finition en tire `PackGuide`, `PackSnowshoe` et `PackIceAxe` (clones : "
        "le sac commun garde les mêmes MeshId). Sac commun (sans groupe) : corps de toile `Canvas`, fond, rabat, sangles, "
        "bretelles et passant de piolet en cuir `LeatherDark`, boucles et **lanterne de laiton** `Brass` à verre ambre "
        "`Light` (Neon, aucune PointLight : signature Épique « fer et lueur chaude »).",
        "Groupes : `Rope` (corde de chanvre lovée sur le rabat, 2 liens, un brin qui pend ; `PackGuide`), `Snowshoes` (2 "
        "raquettes cintrées en frêne `WoodLight`, laçage de cuir cru et sangles `Rope` ; `PackSnowshoe`), `IceAxe` (manche "
        "de frêne `WoodLight`, tête, pique et virole d'acier `Steel` ; `PackIceAxe`).",
        "Repère `BodyBackAttachment` : milieu du dos du torse R15 (bretelles à 1,0 stud devant, par-dessus les épaules). "
        "Orientation neutre (regard −Z Roblox), comme le bâton de guide."])


# =========================================================================================================
# 3. KIT DES MOUFLES : 2 coques (gauche, droite) communes ; groupes `LeftKnit` / `RightKnit` (poignet cote et flocon en
#    relief, creme) et `LeftFur` / `RightFur` (revers de fourrure). Taillees pour une main R15 (1 x 0,3 x 1 stud) au bout
#    d'un bras de 1 x 1 : section interieure >= 1 x 1 (les coins du bras ne percent pas).
HAND_X = 1.5
GRIP_Z = 0.45   # bas de la main R15 : la moufle depasse de 0,45 stud sous la main (doigts)


def b_mittens_kit(a):
    for s, side in ((1, "Right"), (-1, "Left")):
        cx = s * HAND_X
        a.group = side
        a.hull("WoolRed", sup_ring((cx, 0), 0.30, 0.36, 0.0, n=14) + sup_ring((cx, 0), 0.46, 0.54, 0.10, n=14)
               + sup_ring((cx, 0), 0.56, 0.62, 0.28, n=14) + sup_ring((cx, 0), 0.60, 0.64, 0.45, n=14)
               + sup_ring((cx, 0), 0.60, 0.64, 1.15, n=14), smooth=True)
        a.uvsphere("WoolRed", 1.0, (cx - s * 0.26, 0.60, 0.64), scale=(0.21, 0.21, 0.36), rot=(R(28), 0, 0), seg=10, rings=6)
        # poignet cote, creme, et flocon en relief sur le dos de la main (cote exterieur)
        a.group = side + "Knit"
        # poignet cote ouvert (le bras y entre) : paroi exterieure a cotes, couronne, paroi interieure >= bras de 1 x 1
        ring = sup_ring((cx, 0), 0.70, 0.74, 0.0, n=24)
        rib = [(cx + (p[0] - cx) * (1.0 if k % 2 == 0 else 0.94), p[1] * (1.0 if k % 2 == 0 else 0.94)) for k, p in enumerate(ring)]
        inner = [(p[0], p[1]) for p in sup_ring((cx, 0), 0.605, 0.645, 0.0, n=24)]
        b = a.bm("FabricCream")
        loops = [[b.verts.new((x, y, z)) for x, y in pts_] for pts_, z in ((rib, 1.10), (rib, 1.44), (inner, 1.44), (inner, 1.10))]
        for i in range(4):
            r0, r1 = loops[i], loops[(i + 1) % 4]
            for k in range(24):
                j = (k + 1) % 24
                f = b.faces.new((r0[k], r0[j], r1[j], r1[k]))
                f.smooth = False
        fx, fz = cx + s * 0.615, 0.74
        for ang in (0, 60, 120):
            a.box("FabricCream", (0.045, 0.40, 0.05), (fx, 0, fz), rot=(R(ang), 0, 0))
        for ang in range(0, 360, 60):
            d = Vector((0, math.cos(R(ang)), math.sin(R(ang))))
            a.box("FabricCream", (0.04, 0.10, 0.035), tuple(Vector((fx, 0, fz)) + d * 0.125), rot=(R(ang + 90), 0, 0))
        # revers de fourrure (moufles de cuir)
        a.group = side + "Fur"
        sweep(a, "Fur", sup_ring((cx, 0), 0.72, 0.76, 1.22, n=16), 0.15, sides=6, closed=True)
    a.group = None
    markers = {"RightGripAttachment": ((HAND_X, 0, GRIP_Z), None), "LeftGripAttachment": ((-HAND_X, 0, GRIP_Z), None)}
    mk, ex, c = finalize(a, markers)
    KIT_INFO["MET_Collection_MittensKit"] = dict(markers=mk, extra=ex)
    return dict(cols=V.Cols(), markers=mk, attrs={"CollectionKit": "true"}, groups_doc=[
        "**Kit, pas un objet de la collection** : la finition en tire `MittensKnit` et `MittensLeather`. Coques communes : "
        "groupes `Left` et `Right` (moufle et pouce, clé `WoolRed`, recolorée en cuir fauve `LeatherTan` pour MittensLeather).",
        "Groupes `LeftKnit` / `RightKnit` : poignet côtelé et **flocon en relief** crème `FabricCream` sur le dos de la main "
        "(aucune image) ; `LeftFur` / `RightFur` : revers de fourrure `Fur`.",
        "Paire posée comme sur un avatar R15 debout (mains à ±1,5 stud). Repères `RightGripAttachment` et "
        "`LeftGripAttachment` : **même position et même orientation que les Attachments des mains R15** (0,15 stud sous le "
        "centre de la main, rotation −90° autour de X) : un `Accessory` par main (`Handle` = la coque) se pose seul."])


# =========================================================================================================
# 4. KIT DES PIN'S : un seul pin's (plaque et sertissure d'etain, email) + 4 motifs en relief (groupes `Flake`, `Chamois`,
#    `Chairlift`, `Edelweiss`) ; l'email est recolore par la finition. Diametre 0,5 stud (lisible sur un torse de 2 studs).
PZ, PR, PE = 0.26, 0.25, 0.215


def b_pin_kit(a):
    # etain : plaque, sertissure et creux de l'email en un seul tour (profil revolu, 16 pans), email plat vers l'avant
    b = a.bm("Pewter")
    prof = [(PR, 0.0), (PR, 0.075), (PE, 0.075), (PE, 0.045)]
    rings = [[b.verts.new((r * math.cos(2 * math.pi * k / 16), y, PZ + r * math.sin(2 * math.pi * k / 16))) for k in range(16)]
             for r, y in prof]
    for i in range(3):
        for k in range(16):
            j = (k + 1) % 16
            f = b.faces.new((rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]))
            f.smooth = False
    b.faces.new(rings[0])
    b.faces.new(list(reversed(rings[3])))
    S.quad(a, "EnamelNight", [(PE * math.cos(2 * math.pi * k / 16), 0.06, PZ + PE * math.sin(2 * math.pi * k / 16)) for k in range(16)],
           (0, 1, 0))
    Y0, DEP = 0.072, 0.024                                                             # relief : de 0,06 a 0,084

    def plate(key, poly, dep=DEP, dy=0.0, rot=0.0, sc=1.0, off=(0.0, 0.0)):
        prof = [(off[0] + sc * (x * math.cos(rot) - z * math.sin(rot)), off[1] + sc * (x * math.sin(rot) + z * math.cos(rot)))
                for x, z in poly]
        return a.prism(key, prof, dep, (0, Y0 + dy, PZ))

    def bar(key, p0, p1, w, dep=DEP, dy=0.0):
        p0, p1 = Vector(p0), Vector(p1)
        dd = p1 - p0
        ang = math.atan2(dd.y, dd.x)
        a.box(key, (dd.length, dep, w), ((p0.x + p1.x) / 2, Y0 + dy, PZ + (p0.y + p1.y) / 2), rot=(0, -ang, 0))
    # flocon (6 branches, 2 rameaux chacune)
    a.group = "Flake"
    for ang in (0, 60, 120):
        bar("White", (-0.17 * math.cos(R(ang)), -0.17 * math.sin(R(ang))), (0.17 * math.cos(R(ang)), 0.17 * math.sin(R(ang))), 0.03)
    for ang in range(0, 360, 60):
        p = Vector((math.cos(R(ang)), math.sin(R(ang)))) * 0.10
        for br in (-60, 60):
            q = p + Vector((math.cos(R(ang + br)), math.sin(R(ang + br)))) * 0.06
            bar("White", tuple(p), tuple(q), 0.022)
    # chamois de profil, cornes en crochet
    a.group = "Chamois"
    body = [(-0.42, -0.30), (-0.36, -0.30), (-0.33, -0.08), (-0.20, -0.05), (0.12, -0.05), (0.17, -0.30), (0.23, -0.30),
            (0.24, -0.02), (0.30, 0.10), (0.36, 0.26), (0.46, 0.30), (0.50, 0.36), (0.44, 0.44), (0.40, 0.47), (0.33, 0.46),
            (0.28, 0.40), (0.18, 0.18), (-0.30, 0.15), (-0.42, 0.10), (-0.45, 0.02), (-0.43, -0.08)]
    horn = [(0.395, 0.45), (0.425, 0.62), (0.385, 0.695), (0.330, 0.655), (0.350, 0.625), (0.370, 0.640), (0.385, 0.600),
            (0.355, 0.47)]
    plate("Hide", body, sc=0.37, off=(-0.01, -0.07))
    plate("InkDark", horn, dep=DEP + 0.008, dy=0.002, sc=0.37, off=(-0.01, -0.07))
    plate("InkDark", [(0.45, 0.30), (0.50, 0.36), (0.47, 0.40), (0.43, 0.33)], dep=DEP + 0.008, dy=0.002, sc=0.37, off=(-0.01, -0.07))
    # telesiege d'Emile (1962) : sommet enneige, cable, suspente et siege vert sapin
    a.group = "Chairlift"
    plate("White", [(-0.12, -0.165), (-0.185, -0.07), (-0.07, 0.05), (0.0, -0.02), (0.08, 0.03), (0.19, -0.07), (0.12, -0.165)])
    bar("Pewter", (-0.19, 0.06), (0.16, 0.12), 0.018, dep=DEP + 0.006, dy=0.003)
    yc = 0.06 + (0.03 + 0.19) / 0.35 * 0.06
    bar("Pewter", (0.03, yc + 0.01), (0.03, -0.03), 0.02, dep=DEP + 0.006, dy=0.003)
    a.box("Pewter", (0.05, DEP + 0.01, 0.035), (0.03, Y0 + 0.004, PZ + yc + 0.01))
    bar("PaintFir", (-0.03, -0.03), (0.10, -0.03), 0.03, dep=DEP + 0.01, dy=0.005)
    bar("PaintFir", (-0.03, -0.045), (-0.03, 0.07), 0.026, dep=DEP + 0.01, dy=0.005)
    bar("PaintFir", (0.10, -0.03), (0.10, -0.10), 0.02, dep=DEP + 0.01, dy=0.005)
    bar("PaintFir", (0.04, -0.10), (0.11, -0.10), 0.02, dep=DEP + 0.01, dy=0.005)
    # edelweiss : 9 petales laineux, coeur jaune
    a.group = "Edelweiss"
    plate("White", star_profile(0.17, 0.40, 9))
    plate("White", star_profile(0.11, 0.45, 9, rot=math.pi / 9), dep=DEP + 0.006, dy=0.003)
    a.cyl("Yellow", 0.045, DEP + 0.012, (0, Y0 - DEP / 2, PZ), rot=ROT_Y, seg=8)
    a.cyl("Yellow", 0.025, 0.012, (0, Y0 + DEP / 2 + 0.012, PZ), rot=ROT_Y, seg=6)
    a.group = None
    # porte a gauche du torse (avatar vu de face : -X Roblox), 0,35 stud au-dessus du centre du torse
    markers = {"BodyFrontAttachment": ((0.50, 0.0, PZ - 0.35), (0, 1, 0)), "PinBack": ((0, 0, PZ), (0, 1, 0))}
    mk, ex, c = finalize(a, markers)
    KIT_INFO["MET_Collection_PinKit"] = dict(markers=mk, extra=ex)
    return dict(cols=V.Cols(), markers=mk, attrs={"CollectionKit": "true"}, groups_doc=[
        "**Kit, pas un objet de la collection** : un seul pin's (plaque et sertissure en étain `Pewter`, d'un seul tour, "
        "émail `EnamelNight`) ; la finition en tire les 4 pin's et recolore l'émail. **Aucune image** : motifs en relief "
        "(0,024 à 0,034 stud) aux couleurs de la palette.",
        "Groupes : `Flake` (flocon `White`) ; `Chamois` (chamois de profil `Hide`, cornes en crochet et museau `InkDark`) ; "
        "`Chairlift` (sommet enneigé `White`, câble et suspente `Pewter`, siège du télésiège d'Émile vert sapin `PaintFir`, "
        "sans marque) ; `Edelweiss` (9 pétales sur 2 rangs `White`, cœur `Yellow`).",
        "Repères : `BodyFrontAttachment` (à 0,5 stud vers +X et 0,35 sous le pin's : posé sur l'Attachment du torse R15, le "
        "pin's tombe **à gauche de la poitrine**, 0,35 stud au-dessus du centre) ; `PinBack` (centre du dos, pour un sac ou "
        "un autre support)."])


# =========================================================================================================
SPECS = [
    dict(name="MET_Collection_LauncherKit", builder=b_launcher_kit, folder="Collection", budget=2400, file="launcherkit",
         short="MET_Collection_LauncherKit"),
    dict(name="MET_Collection_PackKit", builder=b_pack_kit, folder="Collection", budget=3200, file="packkit",
         short="MET_Collection_PackKit"),
    dict(name="MET_Collection_MittensKit", builder=b_mittens_kit, folder="Collection", budget=2000, file="mittenskit",
         short="MET_Collection_MittensKit"),
    dict(name="MET_Collection_PinKit", builder=b_pin_kit, folder="Collection", budget=1600, file="pinkit",
         short="MET_Collection_PinKit"),
]

# Variantes (objets de la collection) tirees des kits. keys : cle du kit -> cle de la variante (couleur et matiere de KEYS
# ou de la palette). drop : groupes retires. hosts : reperes poses sur une Part separee (Glint, coupee en qualite basse).
LAUNCHER_ATTRS = {"HoldAttach": '"RightGripAttachment"', "HoldPose": '"TwoHands"'}
VARIANTS = {
    "MET_Collection_LauncherKit": [
        dict(cid="LauncherPine", rarity="Epic", slot="Hold", drop=["Noel"], keys={}, attrs=dict(LAUNCHER_ATTRS), hosts={},
             budget=2000, prestige="3/3/2/0/0/1 = 9",
             role="lance-boules en pin (Épique) : pin verni, ressort et volutes de fer forgé, **pierre violette** (Neon)"),
        dict(cid="LauncherGold", rarity="Legendary", slot="Hold", drop=["Noel"],
             keys={"Pine": "Gold", "Forged": "Brass", "Iron": "GoldDark", "GemViolet": "GoldLight"}, attrs=dict(LAUNCHER_ATTRS),
             hosts={"Glint": "gold"}, budget=2000, prestige="3/4/2/2/1/0 = 12",
             role="lance-boules doré (Légendaire) : corps d'or, volutes de laiton, mécanique d'or sombre, **cœur `GoldLight`** "
                  "(il respire : M 1), scintillement `Glint`"),
        dict(cid="LtdNoelLauncher", rarity="Limited", slot="Hold", drop=[],
             keys={"Pine": "NightIron", "Forged": "Iris", "GemViolet": "Crystal"}, attrs=dict(LAUNCHER_ATTRS),
             hosts={"Glint": "noel"}, budget=2000, prestige="3/4/3/2/3/1 = 16",
             role="lance-boules de la nuit de Noël (Limited) : **fer noirci irisé** (`NightIron`, Reflectance 0,25), lisérés "
                  "`Iris` (teinte qui glisse, code), pierres et **étoile de cristal**, houx, baies et nœud rouges"),
    ],
    "MET_Collection_PackKit": [
        dict(cid="PackGuide", rarity="Epic", slot="Back", drop=["Snowshoes", "IceAxe"], keys={},
             attrs={"BodyAttach": '"BodyBackAttachment"'}, hosts={}, budget=2000, prestige="3/3/2/0/0/0 = 8",
             role="sac de guide : toile et cuir, boucles de laiton, lanterne ambre, **corde lovée** sur le rabat"),
        dict(cid="PackSnowshoe", rarity="Epic", slot="Back", drop=["Rope", "IceAxe"], keys={},
             attrs={"BodyAttach": '"BodyBackAttachment"'}, hosts={}, budget=2000, prestige="3/3/2/0/0/0 = 8",
             role="sac aux raquettes : sac commun + **2 raquettes cintrées** à laçage de cuir cru sanglées à l'arrière"),
        dict(cid="PackIceAxe", rarity="Epic", slot="Back", drop=["Rope", "Snowshoes"], keys={},
             attrs={"BodyAttach": '"BodyBackAttachment"'}, hosts={}, budget=2000, prestige="3/3/2/0/0/0 = 8",
             role="sac au piolet : sac commun + **piolet de bois** (manche de frêne, tête d'acier) en travers, dans son passant"),
    ],
    "MET_Collection_MittensKit": [
        dict(cid="MittensKnit", rarity="Rare", slot="Hands", drop=["LeftFur", "RightFur"], keys={},
             attrs={"BodyAttach": '"LeftGripAttachment,RightGripAttachment"'}, hosts={}, budget=1200, prestige="2/2/0/0/0/0 = 4",
             role="moufles à flocon : laine rouge, poignet côtelé crème, **flocon en relief** sur le dos de chaque main"),
        dict(cid="MittensLeather", rarity="Rare", slot="Hands", drop=["LeftKnit", "RightKnit"], keys={"WoolRed": "LeatherTan"},
             attrs={"BodyAttach": '"LeftGripAttachment,RightGripAttachment"'}, hosts={}, budget=1200, prestige="2/3/0/0/0/0 = 5",
             role="moufles de cuir fourrées : coques de cuir fauve, **revers de fourrure** crème"),
    ],
    "MET_Collection_PinKit": [
        dict(cid="PinFlake", rarity="Common", slot="Badge", drop=["Chamois", "Chairlift", "Edelweiss"], keys={},
             attrs={"BodyAttach": '"BodyFrontAttachment"'}, hosts={}, budget=600, prestige="1/1/0/0/0/0 = 2",
             role="pin's flocon : émail bleu nuit, flocon blanc"),
        dict(cid="PinChamois", rarity="Common", slot="Badge", drop=["Flake", "Chairlift", "Edelweiss"], keys={"EnamelNight": "Cream"},
             attrs={"BodyAttach": '"BodyFrontAttachment"'}, hosts={}, budget=600, prestige="1/1/0/0/0/0 = 2",
             role="pin's chamois : émail crème, chamois brun aux cornes noires"),
        dict(cid="PinChairlift", rarity="Common", slot="Badge", drop=["Flake", "Chamois", "Edelweiss"],
             keys={"EnamelNight": "EnamelSky"}, attrs={"BodyAttach": '"BodyFrontAttachment"'}, hosts={}, budget=600,
             prestige="1/1/0/0/0/0 = 2", role="pin's du télésiège d'Émile : émail bleu ciel, sommet, câble, siège vert sapin"),
        dict(cid="PinEdelweiss", rarity="Common", slot="Badge", drop=["Flake", "Chamois", "Chairlift"],
             keys={"EnamelNight": "EnamelFir"}, attrs={"BodyAttach": '"BodyFrontAttachment"'}, hosts={}, budget=600,
             prestige="1/1/0/0/0/0 = 2", role="pin's edelweiss : émail vert sapin, fleur blanche à cœur jaune"),
    ],
}


def vname(v):
    return f"MET_Collection_{v['cid']}"


def keep_obj(nm, kit, v):
    rest = nm[len(kit) + 1:]
    key = rest.rsplit("_", 1)[-1]
    return not (key == "Anchor" or any(rest.startswith(g + "_") for g in v["drop"])), rest, key


# =========================================================================================================
# Rendus de controle
_PM = {}


def prev_mat(key):
    if key in _PM and _PM[key].name in bpy.data.materials:
        return _PM[key]
    if key in V.TEX:
        m = V.make_pbr(root, key)
    elif key in EMIT:
        m = V.simple_mat(f"M_{key}_emit", EMIT[key][0], 0.3, emit=EMIT[key][1])
    elif key == "Crystal":
        m = V.simple_mat("M_Crystal_prev", "BFE9FF", 0.05, alpha=0.75)
    elif key == "NightIron":
        m = V.simple_mat("M_NightIron_prev", "23232D", 0.2)
    else:
        m = K.material(key)
    _PM[key] = m
    return m


def variant_objs(objs, kit, v, coll, Mx=None):
    """Copies (rendu seulement) des pieces gardees par la variante, materiaux recolores ; Mx : matrice monde (metres)."""
    Mx = Mx or Matrix.Identity(4)
    out = []
    for o in objs:
        ok, rest, key = keep_obj(o.name, kit, v)
        if not ok:
            continue
        c = o.copy()
        c.data = o.data.copy()
        coll.objects.link(c)
        c.data.materials.clear()
        c.data.materials.append(prev_mat(v["keys"].get(key, key)))
        c.matrix_world = Mx @ o.matrix_world
        c.hide_render = False
        out.append(c)
    return out


def T(p):
    return Matrix.Translation(Vector(p) * U)


def about_x(c, ang):
    c = Vector(c) * U
    return Matrix.Translation(c) @ Matrix.Rotation(ang, 4, "X") @ Matrix.Translation(-c)


def r15(coll, x0, mat, raised=True):
    """Avatar R15 « bloc » de controle (5,2 studs) : jambes 2, torse 2 (dos a y = -0,5), tete 1,2 ; bras leves en avant."""
    out = [V.ghost_box(coll, "R15_legL", (x0 - 1.0, -0.5, 0), (x0 - 0.02, 0.5, 2.0), mat),
           V.ghost_box(coll, "R15_legR", (x0 + 0.02, -0.5, 0), (x0 + 1.0, 0.5, 2.0), mat),
           V.ghost_box(coll, "R15_torso", (x0 - 1.0, -0.5, 2.0), (x0 + 1.0, 0.5, 4.0), mat),
           V.ghost_box(coll, "R15_head", (x0 - 0.6, -0.6, 4.0), (x0 + 0.6, 0.6, 5.2), mat)]
    for s in (-1, 1):
        arm = V.ghost_box(coll, "R15_arm", (x0 + s * 1.5 - 0.5, -0.5, 2.0), (x0 + s * 1.5 + 0.5, 0.5, 4.0), mat)
        if raised:
            arm.matrix_world = about_x((x0 + s * 1.5, 0, 3.5), R(90)) @ arm.matrix_world
        out.append(arm)
    return out


def shot(sc, mn, mx, out, text, res=(800, 600), samples=32, direction=(0.5, 1.3, 0.45), lens=40, zoom=1.0):
    for ob in [o for o in sc.objects if o.type == "CAMERA" or o.name.startswith("Label")]:
        bpy.data.objects.remove(ob)
    S._scene_ready(sc, res, samples)
    cam = K.frame_camera(sc, Vector(mn) * U, Vector(mx) * U, direction=direction, lens=lens, margin=0.95, aspect=res[0] / res[1])
    c = (Vector(mn) + Vector(mx)) * U / 2
    cam.location = c + (cam.location - c) / zoom
    S.label(sc, text, res[0] / res[1])
    K.render_to(sc, out)
    return out


def render(sc, built, mdir):
    by = {b["spec"]["name"]: b for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    # 1. planche : une vignette par objet de la collection, silhouette de 5 studs a cote
    pseudo = []
    for kit, vs in VARIANTS.items():
        for v in vs:
            Mx = Matrix.Rotation(math.pi, 4, "Z") if kit == "MET_Collection_PackKit" else None
            objs = variant_objs(by[kit]["objs"], kit, v, prev, Mx)
            for o in objs:
                o.hide_render = True
            pseudo.append(dict(spec=dict(name=vname(v), short=f"{v['cid']} ({v['rarity']})", file=v["cid"].lower()), objs=objs))
    tiles = S.render_tiles(sc, pseudo, mdir, "col3_tmp", ref, res=(560, 430), samples=24)
    W_, H_ = S.save_grid(tiles, 4, os.path.join(mdir, "collection_lot3_sheet.png"))
    print(f"SHEET collection_lot3_sheet.png {W_}x{H_}", flush=True)
    for p in pseudo:
        for o in p["objs"]:
            o.hide_render = True
    for o in ref:
        o.hide_render = True
    # 2. portes par 3 avatars R15 de controle (bras leves : prise du lance-boules), aux reperes de la fiche
    V_ = {v["cid"]: (kit, v) for kit, vs in VARIANTS.items() for v in vs}
    grey = V.simple_mat("M_R15", "B8BCC4", 0.8)
    junk = []
    looks = (("LauncherPine", "MittensKnit", "PinFlake", "PackGuide"), ("LauncherGold", "MittensLeather", "PinChamois", "PackSnowshoe"),
             ("LtdNoelLauncher", "MittensKnit", "PinEdelweiss", "PackIceAxe"))
    for i, (lau, mit, pin, pack) in enumerate(looks):
        x0 = (i - 1) * 5.5
        junk += r15(prev, x0, grey, raised=True)
        kit, v = V_[lau]
        g = KIT_INFO[kit]["markers"]["Grip"][0]
        junk += variant_objs(by[kit]["objs"], kit, v, prev, T((x0 + 1.5 - g[0], 1.5 - g[1], 3.5 - g[2])))
        kit, v = V_[mit]
        mk = KIT_INFO[kit]["markers"]
        for side, s in (("RightGripAttachment", 1), ("LeftGripAttachment", -1)):
            p = mk[side][0]
            # coque posee sur la main pendante (attache de la main a 0,15 sous son centre), puis le bras se leve
            Mx = about_x((x0 + s * 1.5, 0, 3.5), R(90)) @ T((x0 + s * 1.5 - p[0], 0 - p[1], 2.0 - p[2]))
            vv = dict(v, drop=v["drop"] + (["Left", "LeftKnit", "LeftFur"] if s > 0 else ["Right", "RightKnit", "RightFur"]))
            junk += variant_objs(by[kit]["objs"], kit, vv, prev, Mx)
        kit, v = V_[pin]
        p = KIT_INFO[kit]["markers"]["BodyFrontAttachment"][0]
        junk += variant_objs(by[kit]["objs"], kit, v, prev, T((x0 - p[0], 0.5 - p[1], 3.2 - p[2])))
        kit, v = V_[pack]
        p = KIT_INFO[kit]["markers"]["BodyBackAttachment"][0]
        junk += variant_objs(by[kit]["objs"], kit, v, prev, T((x0 - p[0], -0.5 - p[1], 3.2 - p[2])))
    out = []
    out.append(shot(sc, (-8.3, -1.0, 0), (8.3, 3.6, 5.4), os.path.join(mdir, "col3_ctx_front.png"),
                    "Portés, avatar R15 de 5,2 studs (Pine, Gold, Noël ; moufles, pin's)",
                    direction=(0.32, 1.3, 0.30), zoom=1.12))
    out.append(shot(sc, (-8.3, -2.0, 0), (8.3, 1.5, 5.4), os.path.join(mdir, "col3_ctx_back.png"),
                    "De dos : sac de guide, sac aux raquettes, sac au piolet (repère BodyBackAttachment)",
                    direction=(-0.32, -1.3, 0.30), zoom=1.12))
    for o in junk:
        o.hide_render = True
    # 3. les 3 lance-boules de profil, avatar de 5 studs ; 4. les 4 pin's de face, tres rapproches
    junk = []
    for i, cid in enumerate(("LauncherPine", "LauncherGold", "LtdNoelLauncher")):
        kit, v = V_[cid]
        junk += variant_objs(by[kit]["objs"], kit, v, prev, T((0, (i - 1) * 4.2, 0)))
    junk += V.person(prev, 0.0, 6.6)
    out.append(shot(sc, (-1.0, -6.4, 0), (1.0, 7.4, 5.2), os.path.join(mdir, "col3_ctx_launchers.png"),
                    "LauncherPine · LauncherGold · LtdNoelLauncher (3,3 studs de long), avatar de 5 studs", direction=(1.0, 0.18, 0.3)))
    for o in junk:
        o.hide_render = True
    junk = []
    for i, cid in enumerate(("PinFlake", "PinChamois", "PinChairlift", "PinEdelweiss")):
        kit, v = V_[cid]
        junk += variant_objs(by[kit]["objs"], kit, v, prev, T(((i - 1.5) * 0.62, 0, 0)))
    out.append(shot(sc, (-1.0, -0.1, 0), (1.0, 0.1, 0.55), os.path.join(mdir, "col3_ctx_pins.png"),
                    "Pin's (Ø 0,5 stud) : flocon · chamois · télésiège d'Émile · edelweiss (vue très rapprochée)",
                    direction=(0.12, 1.0, 0.18), lens=60))
    for o in junk:
        o.hide_render = True
    S.save_grid(out, 2, os.path.join(mdir, "collection_lot3_porte.png"))
    print("SHEET collection_lot3_porte.png", flush=True)
    return [f"assets/models/{CAT}/collection_lot3_sheet.png", f"assets/models/{CAT}/collection_lot3_porte.png"]


# =========================================================================================================
def variant_stats(fbx_rel, kit, v):
    """Mesure sur le FBX relu : pieces gardees par la variante, triangles, boite des MeshParts (studs, axes Roblox)."""
    K.reset_scene()
    bpy.ops.import_scene.fbx(filepath=os.path.join(root, fbx_rel), axis_forward="-Z", axis_up="Y")
    keep, parts = [], {}
    for o in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
        nm = o.name.split(".")[0]
        ok, rest, key = keep_obj(nm, kit, v)
        if ok:
            keep.append(o)
            nk = v["keys"].get(key, key)
            parts[f"{vname(v)}_{rest[:len(rest) - len(key)]}{nk}"] = K.tri_count(o)
    mn, mx = K.world_bbox(keep)
    mn, mx = mn / U, mx / U
    size = [round(mx.x - mn.x, 2), round(mx.z - mn.z, 2), round(mx.y - mn.y, 2)]
    centre = [round((mx.x + mn.x) / 2, 2), round(mn.z, 2), round(-(mx.y + mn.y) / 2, 2)]
    return dict(parts=parts, triangles=sum(parts.values()), size=size, low=centre)


def luau_variants(models):
    """Bloc Luau insere dans la finition generee : table VARIANTS et fonction makeVariants (appelee pour chaque kit)."""
    L = ["", "-- Objets de la collection tirés des kits (lot 3) : clone du kit fini, groupes des autres variantes et `_Anchor`",
         "-- retirés, clés recolorées (pièces renommées), repères en plus (`Glint` sur une Part séparée), attributs.",
         "-- Les clones gardent les MeshId du kit (un seul envoi Open Cloud par kit). Ne remplace jamais un modèle existant.",
         "type KeyMap = { key: string, color: string, material: Enum.Material, transp: number?, refl: number? }",
         "type Variant = { name: string, drop: { string }, keys: { [string]: KeyMap }, attrs: { [string]: any },",
         "\thosts: { [string]: { [string]: CFrame } } }",
         "local VARIANTS: { [string]: { Variant } } = {"]
    for kit, vs in VARIANTS.items():
        info = KIT_INFO[kit]
        L.append(f"\t{kit} = {{")
        for v in vs:
            L.append("\t\t{")
            L.append(f"\t\t\tname = \"{vname(v)}\",")
            L.append("\t\t\tdrop = { " + ", ".join(f"\"{g}\"" for g in v["drop"]) + " },")
            L.append("\t\t\tkeys = {")
            for k0, k1 in v["keys"].items():
                hx, mat, *_ = K.PALETTE[k1]
                extra = ""
                if k1 in TRANSP:
                    extra += f", transp = {TRANSP[k1]}"
                if k1 in REFLECT:
                    extra += f", refl = {REFLECT[k1]}"
                L.append(f"\t\t\t\t{k0} = {{ key = \"{k1}\", color = \"{hx}\", material = Enum.Material.{mat}{extra} }},")
            L.append("\t\t\t},")
            attrs = dict(v["attrs"])
            attrs.update({"CollectionId": f"\"{v['cid']}\"", "Rarity": f"\"{v['rarity']}\"", "SlotType": f"\"{v['slot']}\""})
            L.append("\t\t\tattrs = { " + ", ".join(f"{k} = {val}" for k, val in attrs.items()) + " },")
            L.append("\t\t\thosts = {")
            for hname, tag in v["hosts"].items():
                L.append(f"\t\t\t\t{hname} = {{")
                for nm, (p, look) in info["extra"][tag].items():
                    q = V.rb(p)
                    L.append(f"\t\t\t\t\t{nm} = CFrame.new({V.num(q[0])}, {V.num(q[1])}, {V.num(q[2])}),")
                L.append("\t\t\t\t},")
            L.append("\t\t\t},")
            L.append("\t\t},")
        L.append("\t},")
    L += ["}",
          "",
          "local function makeVariants(kit: Model): number",
          "\tlocal list = VARIANTS[kit.Name]",
          "\tif not list then",
          "\t\treturn 0",
          "\tend",
          "\tlocal dest = kit.Parent",
          "\tlocal pivot = kit:GetPivot()",
          "\tlocal made = 0",
          "\tfor _, v in list do",
          "\t\tif dest and dest:FindFirstChild(v.name) then",
          "\t\t\twarn(`[MET] {v.name} existe déjà : non remplacé`)",
          "\t\t\tcontinue",
          "\t\tend",
          "\t\tlocal m = kit:Clone()",
          "\t\tm.Name = v.name",
          "\t\tfor k in m:GetAttributes() do",
          "\t\t\tm:SetAttribute(k, nil)",
          "\t\tend",
          "\t\tlocal kept, dropped = 0, 0",
          "\t\tfor _, d in m:GetDescendants() do",
          "\t\t\tif not d:IsA(\"MeshPart\") then",
          "\t\t\t\tcontinue",
          "\t\t\tend",
          "\t\t\tlocal part = d :: MeshPart",
          "\t\t\tlocal rest = string.sub(part.Name, #kit.Name + 2)",
          "\t\t\tlocal key = string.match(rest, \"(%a+)$\") or \"\"",
          "\t\t\tlocal drop = key == \"Anchor\"",
          "\t\t\tfor _, g in v.drop do",
          "\t\t\t\tif string.sub(rest, 1, #g + 1) == g .. \"_\" then",
          "\t\t\t\t\tdrop = true",
          "\t\t\t\tend",
          "\t\t\tend",
          "\t\t\tif drop then",
          "\t\t\t\tpart:Destroy()",
          "\t\t\t\tdropped += 1",
          "\t\t\t\tcontinue",
          "\t\t\tend",
          "\t\t\tlocal km = v.keys[key]",
          "\t\t\tif km then",
          "\t\t\t\trest = string.sub(rest, 1, #rest - #key) .. km.key",
          "\t\t\t\tpart.Color = Color3.fromHex(km.color)",
          "\t\t\t\tpart.Material = km.material",
          "\t\t\t\tpart.Transparency = km.transp or 0",
          "\t\t\t\tpart.Reflectance = km.refl or 0",
          "\t\t\t\tpart.CastShadow = not (km.transp ~= nil or km.material == Enum.Material.Neon)",
          "\t\t\t\tlocal sa = part:FindFirstChildOfClass(\"SurfaceAppearance\")",
          "\t\t\t\tif sa then",
          "\t\t\t\t\tsa:Destroy()",
          "\t\t\t\tend",
          "\t\t\tend",
          "\t\t\tpart.Name = v.name .. \"_\" .. rest",
          "\t\t\tkept += 1",
          "\t\tend",
          "\t\tm.WorldPivot = pivot",
          "\t\tfor hostName, marks in v.hosts do",
          "\t\t\tlocal host = Instance.new(\"Part\")",
          "\t\t\thost.Name = hostName",
          "\t\t\thost.Anchored = true",
          "\t\t\thost.CanCollide = false",
          "\t\t\thost.CanQuery = false",
          "\t\t\thost.CanTouch = false",
          "\t\t\thost.CastShadow = false",
          "\t\t\thost.Transparency = 1",
          "\t\t\thost.Size = Vector3.new(0.2, 0.2, 0.2)",
          "\t\t\thost.CFrame = pivot",
          "\t\t\tfor nm, cf in marks do",
          "\t\t\t\tlocal att = Instance.new(\"Attachment\")",
          "\t\t\t\tatt.Name = nm",
          "\t\t\t\tatt.CFrame = cf",
          "\t\t\t\tatt.Parent = host",
          "\t\t\tend",
          "\t\t\thost.Parent = m",
          "\t\tend",
          "\t\tfor k, val in v.attrs do",
          "\t\t\tm:SetAttribute(k, val)",
          "\t\tend",
          "\t\tm.Parent = dest",
          "\t\tmade += 1",
          "\t\tprint(`[MET] {v.name} : {kept} MeshParts gardées, {dropped} retirées (kit {kit.Name})`)",
          "\tend",
          "\treturn made",
          "end",
          ""]
    return "\n".join(L)


def patch_finish(path):
    with open(path, encoding="utf-8") as f:
        src = f.read()
    a1 = "\nlocal recording = ChangeHistoryService"
    a2 = "\tdone += 1\n\tlocal nMarkers = 0"
    a3 = "\ntype Box = {"
    a4 = "\t\t\tlocal tr = spec.transp[key]"
    for a_ in (a1, a2, a3, a4):
        assert a_ in src, "point d'insertion introuvable : " + a_
    src = src.replace(a1, luau_variants(None) + a1, 1)
    src = src.replace(a2, "\tlocal nVariants = makeVariants(model)\n\tprint(`[MET] {model.Name} : {nVariants} objet(s) de la "
                          "collection créé(s)`)\n" + a2, 1)
    refl = ("-- Reflectance (Limited, Art Bible §47.3 : fer noirci irisé ; à vérifier en qualité basse)\n"
            "local REFLECT: { [string]: number } = {\n" + "".join(f"\t{k} = {v},\n" for k, v in REFLECT.items()) + "}\n")
    src = src.replace(a3, "\n" + refl + a3, 1)
    src = src.replace(a4, "\t\t\tlocal refl = REFLECT[key]\n\t\t\tif refl then\n\t\t\t\tpart.Reflectance = refl\n\t\t\tend\n" + a4, 1)
    # Attachments des mains : orientation des Attachments R15 (rotation -90 degres autour de X)
    n = 0
    for nm in ("RightGripAttachment", "LeftGripAttachment"):
        src, k = re.subn(rf"(\t\t\t{nm} = CFrame\.new\([^)]*\)),", rf"\1 * CFrame.Angles(math.rad(-90), 0, 0),", src)
        n += k
    assert n == 2, f"reperes des mains : {n} remplacement(s)"
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(src)
    print("FINISH_PATCHED variants reflectance hands", flush=True)


# =========================================================================================================
INTRO = ["Commande : Studio Director, 2026-12-09 (agent Art permanent, DEC-088) : lot 3 de la collection v6, **priorité "
         "Noël**, dans l'ordre de l'audit `docs/reports/art-collection-v6-audit-2026-12-09.md` : le maillage de base du "
         "lance-boules (**LauncherPine**) et **LtdNoelLauncher** (à livrer avant le 25 décembre), les maillages de base "
         "partagés (sac commun des 3 sacs, MittensKnit), les **4 pin's sur un seul maillage**, puis les variantes simples de "
         "l'ordre de l'audit : **LauncherGold** et **MittensLeather**. **12 objets, 4 FBX.** LauncherEmber (Mythique) et "
         "LauncherAurora (Divin, ailes et pièce `_Aurora`) sont gardés pour le lot 4.",
         "",
         "**Méthode des kits (DEC-084)** : chaque FBX est un **kit** (`MET_Collection_<Famille>Kit`) = maillage de base partagé "
         "+ groupes propres à chaque variante. Le kit est importé une fois ; le script de finition le **clone** en objets de "
         "la collection `MET_Collection_<Id>` (rangés à côté de lui dans `ReplicatedStorage.MET_Assets.Collection`), retire "
         "les groupes des autres variantes et le repère `_Anchor`, recolore par clé et renomme les pièces. Les objets d'une "
         "même famille partagent donc **les mêmes MeshId** : 4 envois Open Cloud pour 12 objets, mémoire partagée sur PS5. "
         "Le kit lui-même (attribut `CollectionKit` = true, sans `CollectionId`) n'est pas un objet de la collection : il "
         "reste comme source.",
         "",
         "**Prêts à attacher à l'avatar** (repères, Attachments sous `Markers`, gardés par les clones) : `Grip` pour le "
         "lance-boules (main droite ; attribut `HoldAttach` = \"RightGripAttachment\"), `BodyBackAttachment` pour les sacs, "
         "`LeftGripAttachment` / `RightGripAttachment` pour les moufles (orientation des mains R15), `BodyFrontAttachment` "
         "pour les pin's (attribut `BodyAttach` = nom de l'Attachment de l'avatar). Rien n'est soudé : le montage en "
         "`Accessory` ou en `Tool` est fait par le code (Lead), comme les couvre-chefs (`StaffOutfits`).",
         "",
         "Aucune marque, aucun logo, aucun texte (DEC-050). **Aucune image nouvelle** : motifs des pin's et flocon des "
         "moufles en relief, couleurs de la palette ; le bois `WoodLight` (raquettes, piolet) reprend la texture déjà envoyée."]


def sections(models, vstats):
    rows = ["| Objet (Model) | Id | Rareté | Emplacement | Kit | Triangles / budget | MeshParts | Size des MeshParts X × Y × Z (studs) | "
            "Prestige proposé (S/D/L/P/M/Son) |", "|---|---|---|---|---|---|---|---|---|"]
    tot = 0
    for kit, vs in VARIANTS.items():
        for v in vs:
            st = vstats[v["cid"]]
            tot += st["triangles"]
            x, y, z = st["size"]
            ok = st["triangles"] <= v["budget"]
            rows.append(f"| `{vname(v)}` | `{v['cid']}` | {v['rarity']} | `{v['slot']}` | `{kit}` | {st['triangles']} / {v['budget']}"
                        f"{'' if ok else ' **DÉPASSE**'} | {len(st['parts'])} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {v['prestige']} |")
    rows += ["", f"Total des 12 objets : **{tot} triangles** (les clones partagent les maillages : la mémoire réelle est celle "
             f"des 4 kits, **{sum(m['rr']['triangles'] for m in models)} triangles**). Budgets : accessoire ≤ 2 000 (§23), "
             "visé < 600 pour les petits objets ; pin's ≤ 600, moufles ≤ 1 200 la paire.",
             "", "Size des MeshParts = boîte des pièces visibles gardées (FBX relu), **sans** la Part `Markers` (0,2 stud au "
             "pivot) ni `_Anchor` (retiré des clones). Le pivot des clones est celui du kit (au sol, au centre de la boîte du kit).",
             "", "Pièces de chaque objet (nom après la finition, triangles) :", ""]
    for kit, vs in VARIANTS.items():
        for v in vs:
            st = vstats[v["cid"]]
            rows.append(f"- `{vname(v)}` : " + ", ".join(f"`{k[len(vname(v)) + 1:]}` {n}" for k, n in sorted(st["parts"].items()))
                        + f". Rôle : {v['role']}.")
    keys = ["Clés du lot (couleur et matière posées par la finition : table `EXTRA` pour les kits, table `VARIANTS` pour "
            "les recolorations) :", "", "| Clé | Couleur | Matière | Usage |", "|---|---|---|---|"]
    for k in ("Pine", "Forged", "GemViolet", "GoldDark", "Holly", "Canvas", "WoolRed", "LeatherTan", "Pewter", "EnamelNight",
              "EnamelSky", "EnamelFir", "Hide", "InkDark"):
        hx, mat, *_r, use = KEYS[k]
        keys.append(f"| `{k}` | #{hx} | {mat} | {use} |")
    keys += ["", "Reprises : `Gold`, `Brass`, `GoldLight`, `NightIron` (Reflectance 0,25), `Iris`, `Crystal` (transparence "
             "0,25), `LeatherDark`, `Fur`, `Rope`, `Cream`, `Iron`, `Steel`, `Fabric`, `FabricCream`, `White`, `Yellow`, "
             "`PaintFir`, `Light`, `WoodLight` (SurfaceAppearance déjà envoyée)."]
    att = ["Repères de port (Attachments ; position dans le repère du pivot, axes Roblox, studs) :", "",
           "| Kit | Repère | Rôle | Montage proposé (Lead) |", "|---|---|---|---|"]
    for kit, nm, role, how in (
            ("LauncherKit", "Grip", "milieu de la poignée pistolet ; LookVector = vers la bouche, UpVector = haut",
             "`Tool` : `Handle` = pièce `_Pine` (ou `_Gold`, `_NightIron`), `Tool.Grip` = CFrame du repère dans le repère du "
             "Handle (la main droite R15 tient la poignée, le canon part dans l'axe de l'avant-bras) ; ou soudure à "
             "`RightGripAttachment` (même règle)"),
            ("LauncherKit", "SupportGrip", "poignée avant", "main gauche (animation ou IK), facultatif"),
            ("LauncherKit", "Muzzle", "sortie des boules, regard vers l'avant", "départ des boules et des effets (code)"),
            ("PackKit", "BodyBackAttachment", "milieu du dos du torse R15, orientation neutre",
             "`Accessory` : `Handle` = `_Canvas`, autres pièces soudées, Attachment du même nom recopié sur le Handle"),
            ("MittensKit", "RightGripAttachment / LeftGripAttachment",
             "0,15 stud sous le centre de la main R15, rotation −90° autour de X (comme les mains R15)",
             "2 `Accessory` (un par main) : `Handle` = coque `_Right_WoolRed` / `_Left_WoolRed` (ou `_LeatherTan`), "
             "poignet ou revers soudé"),
            ("PinKit", "BodyFrontAttachment", "décalé : le pin's tombe à gauche de la poitrine (−X Roblox), 0,35 au-dessus du centre",
             "`Accessory` : `Handle` = `_Pewter`, émail et motif soudés"),
            ("PinKit", "PinBack", "centre du dos du pin's", "pose sur un sac ou un autre support")):
        info = KIT_INFO[f"MET_Collection_{kit}"]
        for n_ in nm.split(" / "):
            p = info["markers"][n_][0]
            att.append(f"| `{kit}` | `{n_}` {V.frv(V.rb(p))} | {role} | {how} |")
    att += ["", "Contrôle dans Blender : planche `collection_lot3_porte.png` = 3 avatars R15 « bloc » (5,2 studs, bras levés "
            "en avant comme l'animation de l'outil) équipés **aux repères** de cette fiche : poignée dans la main droite, "
            "moufles sur les mains, pin's à gauche de la poitrine, sacs au dos. Avatars Rthro ou à proportions différentes : "
            "les accessoires rigides ne se redimensionnent pas seuls (limite connue, comme les couvre-chefs)."]
    nofx = ["Signatures (Art Bible §55) : `LauncherGold` a un repère `Glint` (Part séparée `Glint`, scintillement validé "
            "DEC-097 point 8) et un cœur `GoldLight` qui peut respirer (Transparency, script commun) ; `LtdNoelLauncher` a un "
            "repère `Glint` sur l'étoile de cristal et des lisérés `Iris` dont la teinte glisse (même script que le traîneau "
            "de Noël, lot 2) ; grelots et « poc » de bois : sons proposés à ui-ux et au son. Épique et en dessous : aucune "
            "particule, aucun mouvement. Aucune PointLight (DEC-082) : la lanterne des sacs et la pierre violette sont en Neon.",
            "", "Pour le lot 4 : `LauncherEmber` = variante du même kit (recoloration laque rouge + lisérés `Ember`, aucun "
            "nouvel envoi) ; `LauncherAurora` demande des pièces en plus (ailes, auréole, pièce `_Aurora`) : nouveau groupe "
            "dans le kit, donc un nouvel envoi du kit ou un petit FBX d'ornements."]
    return [("Objets de la collection tirés des kits (mesurés sur les FBX relus)", rows), ("Clés et matières", keys),
            ("Repères de port et montage", att), ("Signatures et suite", nofx)]


LIMITS = ["Rien n'est importé ; aucune capture Studio (qualité haute et basse, éclairage Realistic, à faire à l'import, "
          "DEC-025). Statut : **exécuté localement** (généré, exporté, FBX relus, planches rendues dans Blender).",
          "**Bloc de variantes de la finition non exécuté dans Studio** : il clone les kits finis et renomme les pièces ; à "
          "contrôler à l'import sur un kit (sortie `[MET] <objet> : n MeshParts gardées, n retirées`, nombre de MeshParts "
          "par objet égal à la fiche). `FinishImport` mesure le **kit** (toutes les pièces) ; les tailles des objets sont "
          "données à titre de contrôle.",
          "**Orientation des Attachments des mains** (moufles) : reprise des Attachments `RightGripAttachment` / "
          "`LeftGripAttachment` des mains R15 (0,15 stud sous le centre, −90° autour de X), de mémoire de l'API Roblox, "
          "**non vérifiée** dans Studio : à comparer avec l'avatar de test avant le montage en Accessory.",
          "Les moufles sont taillées pour les mains « bloc » R15 (1 × 0,3 × 1) : section intérieure ≥ 1 × 1, donc grosses "
          "moufles de dessin animé, qui dépassent de 0,45 stud sous la main (les doigts) ; poignet ouvert (le bras y entre). "
          "Sur un avatar Rthro aux mains fines, elles flottent autour de la main. Pas de déformation (accessoires rigides).",
          "Les sacs sont taillés pour le torse R15 (2 × 1,6 × 1) : bretelles à 1,0 stud devant le dos ; sur un torse plus "
          "épais, elles entrent dans le torse.",
          "Lance-boules : la planche 182g montre un Épique **violet** ; la spécification (§16.5.6) et le nom (« en pin ») "
          "demandent **bois de pin, fer forgé, pierre violette** : l'Art a suivi la spécification. À trancher par le créateur "
          "si la planche doit primer (recoloration seule, sans nouvel envoi).",
          "Pin's de 0,5 stud : lisible de près (vue très rapprochée de la planche), simple tache de couleur à 20 studs. Le "
          "chamois et le télésiège sont des silhouettes simplifiées (relief plat), pas des gravures fines.",
          "Kit des sacs : la boîte d'import (`FinishImport`) contient les raquettes et le piolet ; le pivot des 3 sacs est donc "
          "le même (centre du kit), pas le centre de chaque sac : le repère `BodyBackAttachment` est juste pour les trois."]


models = V.run_pipeline(root, "model_collection_lot3.py", "collection_lot3", "Collection v6, lot 3 (kits : lance-boules, sacs, moufles, pin's)",
                        SPECS, render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                        finish_title="collection v6, lot 3", category=CAT, fiche_prefix="import", finish_prefix="finish")
print(f"COL3_KITS models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)

vstats = {}
fbx_of = {m["name"]: m["fbx"] for m in models}
for kit, vs in VARIANTS.items():
    for v in vs:
        st = variant_stats(fbx_of[kit], kit, v)
        vstats[v["cid"]] = st
        print(f"VARIANT {vname(v)} tris={st['triangles']} parts={len(st['parts'])} size_studio={st['size']} "
              f"budget={v['budget']} ok={st['triangles'] <= v['budget']}", flush=True)
with open(os.path.join(root, "assets", "models", CAT, "collection_lot3_variants.json"), "w", encoding="utf-8") as f:
    json.dump({vname(v): dict(kit=kit, cid=v["cid"], rarity=v["rarity"], slot=v["slot"], drop=v["drop"], keys=v["keys"],
                              **vstats[v["cid"]]) for kit, vs in VARIANTS.items() for v in vs}, f, indent=1, ensure_ascii=False)

patch_finish(os.path.join(root, "tools", "blender", "finish_collection_lot3_studio.luau"))

d = dict(title="Collection v6, lot 3 : 12 objets portés et tenus (priorité Noël), 4 kits",
         script="model_collection_lot3.py", blend=f"assets/blender/{CAT}/collection_lot3.blend", models=models,
         renders=[f"assets/models/{CAT}/collection_lot3_sheet.png", f"assets/models/{CAT}/collection_lot3_porte.png"]
         if DO_RENDER else [], finish="finish_collection_lot3_studio.luau", intro=INTRO, sections=sections(models, vstats),
         limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-collection-lot3-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
