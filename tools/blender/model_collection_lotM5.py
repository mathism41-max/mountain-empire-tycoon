# model_collection_lotM5.py : COLLECTION V7, LOT M5 : les Rares puis les Communs qui sont des objets 3D sans modele, par
# ordre de visibilite en jeu (commande du Studio Director du 2026-12-10).
# Rares : SignCarvedWood (habillage des 4 panneaux de piste, vus sur chaque piste), RideSledRed (habillage de la luge),
# GadgetShovel et GadgetThermos (tenus), PalMarmotBeanie (accessoire de la marmotte), PotionSpeed (consommable).
# Commun : PotionLuckCocoa (consommable). Les autocollants (StickerPeak, StickerGroomer, StickerCocoa, StickerHeart) sont
# des images, pas des maillages ; ImpactPof est un effet : hors de ce lot.
# (ids de src/shared/Config/Catalog.luau ; descriptions : docs/design/COFFRES_V7.md §1.3 et §5 ; statut de depart :
# docs/reports/art-collection-v6-audit-2026-12-09.md.)
# Signatures (Art Bible §55.2) : Rare = un accessoire textile ou vegetal (ruban rouge, coussin, plaid, guirlande de
# sapin), aucun mouvement ; Commun = autre bois, autre couleur de la palette, rien qui brille. Aucune PointLight, aucun
# Neon, aucun texte ni logo (DEC-050), aucune image nouvelle.
# Fichiers evites (DEC-133 en parallele, autre agent Art) : coffres de rarete et arene ; rien n'est touche hors des
# fichiers de ce lot.
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main, rien telecharge,
# aucune IA generative, aucune ressource exterieure, rien copie d'un autre jeu, aucune marque.
# Usage : blender --background --factory-startup --python tools/blender/model_collection_lotM5.py -- <racine> [--no-render]
# Produit : assets/blender/collection/collection_lotM5.blend, assets/models/collection/<id>.fbx (+ _parts.json),
#   planches assets/models/collection/collection_lotM5_sheet.png et collection_lotM5_porte.png,
#   cartes 512 x 512 a fond transparent assets/icons/collection/<Id>.png,
#   tools/blender/finish_collection_lotM5_studio.luau, docs/reports/import-collection-lotM5-<date>.md
import bpy, sys, os, math
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import collection_geo as G
import tex_tools as T
from collection_geo import tube, strut, ring, lathe

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "collection"
SLUG = "collection_lotM5"
G.set_root(root)

KEYS = {
    "WoolRed": ("B3262E", "Fabric", 0.90, 0.0, False, "laine rouge tricotee (reprise) : manchon de la pelle"),
    "PlaidRed": ("9E2B2B", "Fabric", 0.90, 0.0, False, "plaid ecossais rouge (reprise du lot Epique) : couverture de la "
                                                         "luge"),
    "Cocoa": ("5C3A24", "SmoothPlastic", 0.40, 0.0, False, "chocolat chaud (reprise du thermos de l'arbre)"),
    "EnamelBlue": ("2F5D8C", "SmoothPlastic", 0.35, 0.0, False, "email bleu du thermos de vitesse"),
    "PaintRed": ("A8262C", "Wood", 0.60, 0.0, False, "rouge peint (reprise du lot M4) : patins de la luge (proposition)"),
}
S.register_keys(KEYS)
COLORS = {k: (v[0], v[1]) for k, v in K.PALETTE.items()}
COLORS.update({k: (v[0], v[1]) for k, v in KEYS.items()})
COLORS.update({"PisteGreen": ("2FA84F", "SmoothPlastic"), "Primary": ("8A5A34", "Wood"), "Secondary": ("6B4528", "Wood"),
               "Rope": ("9C8560", "Fabric"), "Skin": ("EEEAE2", "SmoothPlastic")})
EMIT = {}

SIGN_FBX = "assets/models/signage/sign_piste_green.fbx"   # MET_Sign_Piste_Green (les 4 panneaux ont le meme gabarit)
LUGE_FBX = "assets/models/glisse/luge_a.fbx"              # MET_Glisse_Luge_A (RideSledWood, importe v378)
MARMOT_FBX = "assets/models/companions/marmot.fbx"        # MET_Companion_Marmot (PalMarmot, importe v378)
MARMOT_SKIN = "assets/textures/companions/MET_Companion_Marmot_Color.png"   # peau peinte (rendu seulement)
K.reset_scene()
SG_BOX, SG_BVH, SG_KEYS = G.fbx_probe(root, SIGN_FBX)
LG_BOX, LG_BVH, LG_KEYS = G.fbx_probe(root, LUGE_FBX)
MM_BOX, MM_BVH, MM_KEYS = G.fbx_probe(root, MARMOT_FBX)
for tag, bx in (("sign", SG_BOX), ("luge", LG_BOX), ("marmot", MM_BOX)):
    print(f"REF {tag} box={tuple(round(c, 3) for c in bx['_all'][0])}..{tuple(round(c, 3) for c in bx['_all'][1])}",
          flush=True)
INFO = {}
MXZ = Matrix.Rotation(R(90), 3, "X")


def cols_of(spec, sh):
    c = V.Cols()
    for nm, mn, mx in spec:
        c.add(nm, tuple(Vector(mn) - sh), tuple(Vector(mx) - sh))
    return c


def bow(a, key, c, Mx, s=1.0):
    """Noeud de ruban : 2 boucles, noeud central, 2 pans ; dans le plan XY local de Mx (3x3), c = centre."""
    c = Vector(c)
    for sx in (-1, 1):
        loop = []
        for i in range(9):
            t = 2 * math.pi * i / 8
            lx = sx * (0.13 + 0.12 * math.cos(t)) * s
            ly = (0.07 * math.sin(t) + 0.02) * s
            loop.append(c + Mx @ Vector((lx, ly, 0)))
        tube(a, key, loop, 0.025 * s, seg=3, closed=True)
        tube(a, key, [c, c + Mx @ Vector((sx * 0.06 * s, -0.16 * s, 0)), c + Mx @ Vector((sx * 0.1 * s, -0.3 * s, 0))],
             lambda t: (0.03 - 0.01 * t) * s, seg=3)
    a.uvsphere(key, 0.045 * s, tuple(c), seg=6, rings=4)


# =========================================================================================================
# 1. PANNEAUX DE PISTE EN BOIS GRAVE (SignCarvedWood, Rare, SkinSigns) : HABILLAGE commun aux 4 panneaux
#    MET_Sign_Piste_{Green,Blue,Red,Black} (meme gabarit, comme le cadre de fer forge de PisteSignIron) : cadre de bois
#    sombre, lambrequin a dents sous le panneau, petit toit a 2 pans de bois clair enneige, fronton ; guirlande de sapin et
#    2 noeuds de ruban rouge (accessoire vegetal et textile, signature Rare). Le panneau garde sa couleur et son symbole.
def b_sign_carved(a):
    yc, yd = 0.14, 0.36                                    # milieu et epaisseur du cadre (le panneau va de y 0,07 a 0,21)
    for sx in (-1, 1):
        a.box("WoodDark", (0.16, yd, 2.5), (sx * 1.1, yc, 5.72))
        a.cone("WoodDark", 0.1, 0.16, (sx * 1.1, yc, 6.97), seg=4, twist=R(45), smooth=False)          # epi
    a.box("WoodDark", (2.36, yd, 0.14), (0, yc, 4.64))
    a.box("WoodDark", (2.36, yd, 0.12), (0, yc, 6.94))
    for i in range(7):                                                                    # lambrequin a dents
        x = -1.02 + i * 0.34
        a.hull("WoodDark", [(x + dx, y, z) for y in (yc - 0.1, yc + 0.1) for dx, z in ((-0.16, 4.57), (0.16, 4.57),
                                                                                        (0.0, 4.36))])
    ang = math.atan2(0.62, 1.42)
    L = math.hypot(1.42, 0.62) + 0.08
    for sx in (-1, 1):                                                                    # toit a 2 pans enneige
        a.box("WoodLight", (L, 0.66, 0.08), (sx * 0.71, yc, 7.31), rot=(0, R(sx * math.degrees(ang)), 0))
        nz = Vector((-sx * math.sin(ang), 0, math.cos(ang)))
        a.box("Snow", (L - 0.1, 0.6, 0.08), tuple(Vector((sx * 0.71, yc, 7.31)) + nz * 0.08),
              rot=(0, R(sx * math.degrees(ang)), 0))
    a.hull("WoodDark", [(x, y, z) for y in (yc + 0.2, yc + 0.26) for x, z in ((-1.25, 7.0), (1.25, 7.0), (0, 7.55))])
    # guirlande de sapin en feston sous le panneau et sous le fronton, 2 noeuds de ruban rouge
    fir = lambda t: 0.1 + 0.03 * math.sin(t * 2 * math.pi * 9)
    sw = [(x, yc + 0.23 + 0.03 * (1 - (x / 1.15) ** 2), 4.62 - 0.2 * (1 - (x / 1.15) ** 2)) for x in
          [-1.15 + 2.3 * i / 12 for i in range(13)]]
    tube(a, "Fir", sw, fir, seg=5, caps=True)
    sw2 = [(x, yc + 0.32, 6.98 - 0.12 * (1 - (x / 1.2) ** 2)) for x in [-1.2 + 2.4 * i / 12 for i in range(13)]]
    tube(a, "Fir", sw2, fir, seg=5, caps=True)
    bow(a, "Fabric", (0, yc + 0.4, 4.42), MXZ, s=1.5)
    for sx in (-1, 1):
        bow(a, "Fabric", (sx * 1.15, yc + 0.46, 6.92), MXZ, s=1.1)
    cy = (SG_BOX["_all"][0].y + SG_BOX["_all"][1].y) / 2
    hx, hy, hz = G.sym_anchor(a, SG_BOX["_all"], shift=Vector((0, cy, 0)))
    INFO["sign"] = dict(anchor=(hx, hy, hz), shift=round(cy, 3))
    return dict(cols=V.Cols(), markers={}, attrs={"OverlayOf": '"MET_Sign_Piste_*"'}, groups_doc=[
        "**Habillage** commun aux 4 panneaux `MET_Sign_Piste_{Green,Blue,Red,Black}` (même gabarit ; attribut "
        "`OverlayOf`, comme le cadre de fer forgé `PisteSignIron`) : boîte `_Anchor` symétrique autour du centre de la "
        f"boîte du panneau (décalage Y de {V.fr(round(cy, 3))} stud Blender ; X ± {V.fr(round(hx, 2))}, Y ± "
        f"{V.fr(round(hy, 2))}, Z 0 à {V.fr(round(hz, 2))}), donc `PivotTo(panneau:GetPivot())` tombe juste.",
        "**Cadre de bois sombre** (`WoodDark`, texture déjà envoyée) autour du panneau, **lambrequin à 7 dents** "
        "dessous, 2 épis, **petit toit à 2 pans** de bois clair (`WoodLight`) **enneigé** (`Snow`) et fronton.",
        "Signature Rare : **guirlandes de sapin** (`Fir`) en feston sous le panneau et sous le toit, **3 nœuds de "
        "ruban rouge** (`Fabric`). Le panneau garde sa couleur et son symbole (lisibilité, daltonisme) : rien ne le "
        "couvre. Aucun texte."])


# =========================================================================================================
# 2. LUGE A PATINS ROUGES (RideSledRed, Rare, Ride) : HABILLAGE de MET_Glisse_Luge_A : plaid ecossais rouge pose sur
#    l'assise (lance de rayons sur la luge, bords qui tombent), rayures creme, noeud de ruban rouge sur le dossier. Les
#    patins sont recolores en rouge par la finition ou le code (proposition plus bas).
def luge_top(x, y):
    loc, nrm, idx = G.hit(LG_BVH, (x, y, 6.0), (0, 0, -1))
    if loc is None or LG_KEYS[idx] not in ("Primary", "Secondary"):
        return None
    return loc.z


def b_sled_red(a):
    xs = [-0.5 + i * 0.125 for i in range(9)]
    ys = [-1.25 + i * 0.25 for i in range(8)]
    grid = []
    for y in ys:
        row = []
        for x in xs:
            z = luge_top(x, y)
            row.append(z)
        grid.append(row)
    zmax = max(z for row in grid for z in row if z is not None)
    th = 0.05
    verts, faces = [], []
    nx, ny = len(xs), len(ys)
    for j, y in enumerate(ys):
        for i, x in enumerate(xs):
            z = grid[j][i] if grid[j][i] is not None else zmax
            verts.append((x, y, z + 0.035))
    for j, y in enumerate(ys):
        for i, x in enumerate(xs):
            z = grid[j][i] if grid[j][i] is not None else zmax
            verts.append((x, y, z + 0.035 + th))
    off = nx * ny
    for j in range(ny - 1):
        for i in range(nx - 1):
            a0, a1, a2, a3 = j * nx + i, j * nx + i + 1, (j + 1) * nx + i + 1, (j + 1) * nx + i
            faces.append((a0, a3, a2, a1))
            faces.append((off + a0, off + a1, off + a2, off + a3))
    for i in range(nx - 1):                                                              # bords avant et arriere
        for j, sgn in ((0, 1), (ny - 1, -1)):
            p, q = j * nx + i, j * nx + i + 1
            f = (p, q, off + q, off + p)
            faces.append(f if sgn > 0 else tuple(reversed(f)))
    for j in range(ny - 1):                                                              # bords lateraux
        for i, sgn in ((0, -1), (nx - 1, 1)):
            p, q = j * nx + i, (j + 1) * nx + i
            f = (p, q, off + q, off + p)
            faces.append(f if sgn > 0 else tuple(reversed(f)))
    a.faces("PlaidRed", verts, faces, smooth=True)
    # pans qui tombent sur les flancs (rabats plats, legerement evases)
    for sx in (-1, 1):
        x0 = sx * 0.5
        top = [(x0, y, (grid[j][0 if sx < 0 else -1] or zmax) + 0.035) for j, y in enumerate(ys)]
        verts = [(x0 + sx * 0.0, y, z) for x, y, z in top] + [(x0 + sx * 0.12, y, z - 0.3) for x, y, z in top]
        verts += [(x + sx * th, y, z) for x, y, z in verts]
        n = len(top)
        fs = []
        for j in range(n - 1):
            q = (j, j + 1, n + j + 1, n + j)
            fs.append(q if sx > 0 else tuple(reversed(q)))
            q2 = tuple(2 * n + k for k in q)
            fs.append(tuple(reversed(q2)) if sx > 0 else q2)
        a.faces("PlaidRed", verts, fs, smooth=True)
    # rayures creme du plaid (3 en long, 3 en travers), posees sur le dessus
    for x in (-0.3, 0.0, 0.3):
        pts = [(x, y, (luge_top(x, y) or zmax) + 0.035 + th + 0.012) for y in ys]
        tube(a, "FabricCream", pts, 0.022, seg=3, caps=True)
    for y in (-1.0, -0.4, 0.2):
        pts = [(x, y, (luge_top(x, y) or zmax) + 0.035 + th + 0.012) for x in xs]
        tube(a, "FabricCream", pts, 0.022, seg=3, caps=True)
    # noeud de ruban rouge au sommet du dossier (le point le plus haut de la luge, arriere)
    best = None
    for y in [-1.7 + 0.05 * i for i in range(10)]:
        loc, nrm, idx = G.hit(LG_BVH, (0, y, 6.0), (0, 0, -1))
        if loc is not None and (best is None or loc.z > best.z):
            best = loc
    bow(a, "Fabric", tuple(best + Vector((0, -0.06, 0.05))), Matrix.Rotation(R(90), 3, "X") @ Matrix.Rotation(R(180), 3, "Y"),
        s=0.9)
    hx, hy, hz = G.sym_anchor(a, LG_BOX["_all"])
    INFO["sled"] = dict(anchor=(hx, hy, hz), seat=round(zmax, 3), back=tuple(round(c, 2) for c in best))
    return dict(cols=V.Cols(), markers={}, attrs={"OverlayOf": '"MET_Glisse_Luge_A"'}, groups_doc=[
        "**Habillage** de `MET_Glisse_Luge_A` (attribut `OverlayOf`) : boîte `_Anchor` symétrique = boîte de la luge (X ± "
        f"{V.fr(round(hx, 2))}, Y ± {V.fr(round(hy, 2))}, Z 0 à {V.fr(round(hz, 2))} studs Blender), donc "
        "`PivotTo(luge:GetPivot())` puis soudure ; repères de la luge inchangés (`Seat`, `Runner_*`, `Rope`, `Trail`).",
        "Signature Rare : **plaid écossais rouge** (`PlaidRed`) posé sur l'assise par **lancer de rayons** sur la luge "
        "(il épouse les lattes), **pans** qui tombent sur les flancs, **rayures crème** (`FabricCream`) ; **nœud de ruban "
        "rouge** (`Fabric`) au sommet du dossier.",
        "**Patins rouges** : recoloration de la pièce `_Iron` de la luge par le code (proposition dans la section "
        "« Recoloration ») : aucun maillage de patins en plus."])


# =========================================================================================================
# 3. PELLE A IGLOO (GadgetShovel, Rare, Instant) : manche de bois clair a poignee en D, douille et rivets de fer, pelle
#    d'acier creusee ; manchon de laine rouge tricotee a rayures creme (accessoire textile, signature Rare).
def scoop(a, key, w=0.8, h=0.85, depth=0.14, th=0.035, nx=7, nz=4):
    verts = []
    for layer in (0.0, th):
        for k in range(nz):
            z = h * k / (nz - 1)
            for i in range(nx):
                u = -1 + 2 * i / (nx - 1)
                ww = w / 2 * (1 - 0.18 * (k / (nz - 1)))
                y = depth * (u * u) * (1 - 0.3 * k / (nz - 1)) - layer
                verts.append((u * ww, y + 0.02, z + 0.02 * abs(u)))
    off = nx * nz
    faces = []
    for k in range(nz - 1):
        for i in range(nx - 1):
            a0, a1, a2, a3 = k * nx + i, k * nx + i + 1, (k + 1) * nx + i + 1, (k + 1) * nx + i
            faces.append((a0, a1, a2, a3))
            faces.append((off + a3, off + a2, off + a1, off + a0))
    for i in range(nx - 1):
        for k, sgn in ((0, 1), (nz - 1, -1)):
            p, q = k * nx + i, k * nx + i + 1
            f = (p, off + p, off + q, q)
            faces.append(f if sgn > 0 else tuple(reversed(f)))
    for k in range(nz - 1):
        for i, sgn in ((0, 1), (nx - 1, -1)):
            p, q = k * nx + i, (k + 1) * nx + i
            f = (p, q, off + q, off + p)
            faces.append(f if sgn > 0 else tuple(reversed(f)))
    a.faces(key, verts, faces, smooth=True)


def b_shovel(a):
    scoop(a, "Steel")
    a.cyl("Iron", 0.075, 0.32, (0, 0.03, 0.72), seg=8, r2=0.06)                          # douille
    for z in (0.82, 0.95):
        a.uvsphere("Iron", 0.025, (0, 0.1, z), seg=4, rings=3)
    lathe(a, "WoodLight", [(0, 0.95), (0.055, 0.95), (0.05, 2.6), (0.055, 2.72), (0, 2.72)], 8)
    tube(a, "WoodLight", [(-0.04, 0, 2.66), (-0.17, 0, 2.8), (-0.17, 0, 3.08), (0, 0, 3.15), (0.17, 0, 3.08),
                          (0.17, 0, 2.8), (0.04, 0, 2.66)], 0.04, seg=5)                    # poignee en D
    strut(a, "WoodLight", (-0.15, 0, 3.0), (0.15, 0, 3.0), 0.035, seg=6)
    a.cyl("WoolRed", 0.075, 0.6, (0, 0, 1.75), seg=8, caps=False)                         # manchon tricote
    for z in (1.8, 2.0, 2.2):
        ring(a, "FabricCream", (0, 0, z), Matrix.Identity(3), 0.076, 0.016, n=8, seg=3)
    a.uvsphere("WoolRed", 0.08, (0, 0, 2.35), scale=(1, 1, 0.5), seg=8, rings=4)
    markers = {"Grip": ((0, 0, 2.0), (0, 1, 0)), "Grip_2": ((0, 0, 3.0), (0, 1, 0)), "Blade": ((0, 0.1, 0.3), (0, 1, 0))}
    sh = G.normalize(a)
    return dict(cols=V.Cols(), markers=G.shift_markers(markers, sh), avatar_at=None,
                attrs={"HoldAttach": '"RightGripAttachment"', "HoldPose": '"TwoHands"'}, groups_doc=[
        "Pelle à igloo de 3,2 studs : **manche de bois clair** (`WoodLight`, texture déjà envoyée) à **poignée en D**, "
        "douille et rivets de **fer** (`Iron`), **pelle d'acier creusée** (`Steel`).",
        "Signature Rare : **manchon de laine rouge tricotée** (`WoolRed`) à 3 rayures crème (`FabricCream`) sur le manche.",
        "Repères : `Grip` (manchon, main droite, regard vers l'avant), `Grip_2` (poignée en D, main gauche), `Blade` "
        "(pelle : le petit mur de neige décoratif de 30 s apparaît devant, code)."])


# =========================================================================================================
# 4-5. THERMOS (GadgetThermos, Rare, Instant ; PotionSpeed, Rare, consommable) : une forme commune (DEC-084) :
#    corps, bouchon-gobelet, anse de fer ; GadgetThermos : acier et chaussette tricotee bleu nuit a rayures et losanges
#    creme ; PotionSpeed : email bleu, plus elance, ruban rouge noue au col.
def thermos(a, body, cap, r=0.2, h=1.0, sleeve=None, ribbon=False):
    lathe(a, body, [(0, 0), (r * 0.92, 0), (r, 0.05), (r, h), (r * 0.85, h + 0.07), (r * 0.6, h + 0.1), (0, h + 0.1)], 12)
    lathe(a, cap, [(0, h + 0.08), (r * 0.98, h + 0.08), (r * 1.04, h + 0.3), (r * 0.9, h + 0.33), (0, h + 0.33)], 12)
    ring(a, "Iron", (0, 0, h + 0.33), Matrix.Rotation(R(90), 3, "X"), 0.08, 0.018, n=8, seg=3)
    tube(a, "Iron", [(r + 0.005, 0, h - 0.12), (r + 0.12, 0, h - 0.2), (r + 0.14, 0, h * 0.5), (r + 0.12, 0, 0.3),
                     (r + 0.005, 0, 0.22)], 0.025, seg=4)                                     # anse
    if sleeve:
        a.cyl(sleeve, r + 0.015, h * 0.5, (0, 0, h * 0.18), seg=12, caps=False)
        for z in (h * 0.22, h * 0.64):
            ring(a, "FabricCream", (0, 0, z), Matrix.Identity(3), r + 0.017, 0.014, n=12, seg=3)
        for k in range(6):
            t = 2 * math.pi * k / 6 + math.pi / 6
            p = Vector((math.cos(t), math.sin(t), 0)) * (r + 0.02) + Vector((0, 0, h * 0.43))
            Mx = Vector((math.cos(t), math.sin(t), 0)).to_track_quat("Z", "Y").to_matrix()
            G.diamond(a, "FabricCream", tuple(p), 0.045, 0.06, 0.012, Mx=Mx)
    if ribbon:
        ring(a, "Fabric", (0, 0, h - 0.02), Matrix.Identity(3), r + 0.012, 0.022, n=12, seg=3)
        bow(a, "Fabric", (0, r + 0.04, h - 0.04), MXZ, s=0.55)
        ring(a, "FabricCream", (0, 0, h * 0.25), Matrix.Identity(3), r + 0.008, 0.015, n=12, seg=3)


def b_thermos(a):
    thermos(a, "Steel", "Red", sleeve="WoolNavy")
    markers = {"Grip": ((0, 0, 0.55), (0, 1, 0)), "Steam": ((0, 0, 1.45), None)}
    sh = G.normalize(a)
    return dict(cols=V.Cols(), markers=G.shift_markers(markers, sh), avatar_at=None,
                attrs={"HoldAttach": '"RightGripAttachment"'}, groups_doc=[
        "Thermos tenu de 1,4 stud (le thermos de l'arbre `MET_Tree_TeaThermos` en version de poche) : corps d'**acier** "
        "(`Steel`), **bouchon-gobelet rouge** (`Red`), anse et anneau de **fer** (`Iron`).",
        "Signature Rare : **chaussette tricotée bleu nuit** (`WoolNavy`) à 2 rayures et 6 losanges crème "
        "(`FabricCream`). On boit : vapeur au repère `Steam` (code), aucun effet de jeu.",
        "Repère `Grip` (milieu du corps, regard vers l'avant) = main droite."])


def b_potion_speed(a):
    thermos(a, "EnamelBlue", "Steel", r=0.16, h=1.2, ribbon=True)
    markers = {"Grip": ((0, 0, 0.6), (0, 1, 0)), "Steam": ((0, 0, 1.65), None)}
    sh = G.normalize(a)
    return dict(cols=V.Cols(), markers=G.shift_markers(markers, sh), avatar_at=None,
                attrs={"HoldAttach": '"RightGripAttachment"'}, groups_doc=[
        "Thermos de vitesse de 1,55 stud, **même forme que le thermos** (kit, DEC-084) en plus élancé : **émail bleu** "
        "(`EnamelBlue`), bouchon d'acier (`Steel`), anse de fer (`Iron`).",
        "Signature Rare : **ruban rouge noué au col** (`Fabric`), bague crème (`FabricCream`). Objet consommable "
        "(+10 % hors course, 10 min) : la carte et la tenue au moment de boire (`Grip`, vapeur à `Steam`)."])


# =========================================================================================================
# 6. CHOCOLAT CHAUD DE CHANCE (PotionLuckCocoa, Commun, consommable) : grande tasse rouge, chocolat, chantilly en
#    rosace, 3 guimauves, baton de cannelle (bois). Commun : rien qui brille.
def b_cocoa(a):
    lathe(a, "Red", [(0, 0), (0.24, 0), (0.27, 0.05), (0.28, 0.5), (0.29, 0.56), (0.26, 0.56), (0.25, 0.47), (0, 0.47)], 12)
    a.cyl("Cocoa", 0.255, 0.02, (0, 0, 0.47), seg=12)
    tube(a, "Red", [(0.27, 0, 0.46), (0.38, 0, 0.47), (0.45, 0, 0.4), (0.46, 0, 0.27), (0.4, 0, 0.17), (0.27, 0, 0.13)],
         0.04, seg=6)                                                                       # anse
    a.cone("White", 0.21, 0.24, (0, 0, 0.48), seg=12, star=0.25, twist=0.0)                             # chantilly
    a.cone("White", 0.13, 0.14, (0, 0, 0.62), seg=12, star=0.25, twist=R(15))
    for k in range(3):
        t = 2 * math.pi * k / 3 + 0.4
        a.box("White", (0.08, 0.08, 0.07), (0.17 * math.cos(t), 0.17 * math.sin(t), 0.6), rot=(R(15), R(20), t), bevel=0.0)
    a.cyl("WoodLight", 0.025, 0.5, (0.05, -0.08, 0.45), rot=(R(25), R(18), 0), seg=6)                 # cannelle
    markers = {"Grip": ((0.42, 0, 0.3), (0, 1, 0)), "Steam": ((0, 0, 0.8), None)}
    sh = G.normalize(a)
    return dict(cols=V.Cols(), markers=G.shift_markers(markers, sh), avatar_at=None,
                attrs={"HoldAttach": '"RightGripAttachment"'}, groups_doc=[
        "Grande tasse de 0,9 stud : **tasse rouge** (`Red`) et son anse, **chocolat** (`Cocoa`), **chantilly en rosace** "
        "et **3 guimauves** (`White`), **bâton de cannelle** (`WoodLight`).",
        "Signature Commun : couleurs de la palette, rien qui brille. Objet consommable (+25 % de variantes, 10 min) : "
        "la carte et la tenue au moment de boire (`Grip` à l'anse, vapeur à `Steam`)."])


# =========================================================================================================
# 7. MARMOTTE AU BONNET TRICOTE (PalMarmotBeanie, Rare, Companion) : ACCESSOIRE de MET_Companion_Marmot : petit bonnet
#    tricote rouge a revers et pompon creme, pose sur le haut de la tete (mesure par lancer de rayons sur la marmotte).
#    Meme boite `_Anchor` que la marmotte (origine du compagnon), soude a l'os `Head` par le code.
def b_marmot_beanie(a):
    # sommet du crane sur l'axe (les oreilles et le noeud de l'echarpe depassent sur les cotes : x = 0 seulement ;
    # sondage du 2026-12-10 : tete de y 0,55 a 1,05, sommet z = 1,00 vers y = 0,70)
    top = None
    for j in range(23):
        y = 0.5 + 0.025 * j
        loc, nrm, idx = G.hit(MM_BVH, (0.0, y, 5.0), (0, 0, -1))
        if loc is not None and (top is None or loc.z > top.z):
            top = loc
    top = Vector((0.0, top.y - 0.03, top.z))
    zc = top.z - 0.1
    hw = []
    for sx in (-1, 1):
        loc, nrm, idx = G.hit(MM_BVH, (sx * 5.0, top.y, zc), (-sx, 0, 0))
        hw.append(abs(loc.x - top.x) if loc is not None else 0.18)
    rh = max(0.12, min(0.26, max(hw)))
    c = Vector((top.x, top.y, zc))
    a.uvsphere("WoolRed", 1.0, tuple(c + Vector((0, 0, 0.02))), scale=(rh * 1.08, rh * 1.0, rh * 0.95), seg=10, rings=6)
    ring(a, "WoolRed", tuple(c), Matrix.Identity(3), rh * 1.06, 0.045, n=12, seg=4)        # revers
    ring(a, "FabricCream", tuple(c + Vector((0, 0, 0.055))), Matrix.Identity(3), rh * 1.06, 0.02, n=12, seg=3)
    a.uvsphere("FabricCream", rh * 0.42, tuple(c + Vector((0, 0, rh * 0.95 + 0.06))), seg=8, rings=5)     # pompon
    hx, hy, hz = G.sym_anchor(a, MM_BOX["_all"])
    INFO["marmot"] = dict(anchor=(hx, hy, hz), head_top=tuple(round(v, 3) for v in top), radius=round(rh, 3))
    return dict(cols=V.Cols(), markers={"HatPoint": (tuple(c), (0, 1, 0))},
                attrs={"AccessoryOf": '"MET_Companion_Marmot"', "AttachBone": '"Head"'}, groups_doc=[
        "**Accessoire** de `MET_Companion_Marmot` (attribut `AccessoryOf`) : boîte `_Anchor` symétrique autour de "
        f"l'origine de la marmotte (X ± {V.fr(round(hx, 2))}, Y ± {V.fr(round(hy, 2))}, Z 0 à {V.fr(round(hz, 2))} studs "
        "Blender) : à la pose de repos, `PivotTo` sur le pivot de la marmotte tombe juste ; le code le soude ensuite à "
        "l'os `Head` (attribut `AttachBone`, `RigidConstraint` sur le repère `HatPoint`). Posé sur le haut de la tête "
        "mesuré par **lancer de rayons** sur le FBX de la marmotte.",
        "Signature Rare : **bonnet de laine rouge tricotée** (`WoolRed`) à revers et rayure crème, **pompon crème** "
        "(`FabricCream`) ; la marmotte garde son écharpe peinte."])


# =========================================================================================================
SPECS, ROLE = [], {}


def add(cid, fn, budget, rarity, cat, slot, role, prestige):
    name = f"MET_Collection_{cid}"

    def wrapped(a, *args):
        info = fn(a, *args) or {}
        attrs = dict(info.get("attrs", {}))
        attrs.update({"CollectionId": f'"{cid}"', "Rarity": f'"{rarity}"', "SlotType": f'"{slot}"'})
        info["attrs"] = attrs
        return info
    SPECS.append(dict(name=name, builder=wrapped, folder="Collection", budget=budget, file=cid.lower(), short=name, cid=cid))
    ROLE[name] = dict(cid=cid, rarity=rarity, cat=cat, slot=slot, role=role, prestige=prestige)


add("SignCarvedWood", b_sign_carved, 1200, "Rare", "Skin", "SkinSigns", "habillage des panneaux de piste",
    "2/3/0/0/0/0 = 5")
add("RideSledRed", b_sled_red, 900, "Rare", "Ride", "Ride", "habillage de la luge à patins rouges", "1/2/0/1/0/0 = 4")
add("GadgetShovel", b_shovel, 800, "Rare", "Gadget", "Instant", "pelle à igloo", "1/3/0/0/0/1 = 5")
add("GadgetThermos", b_thermos, 800, "Rare", "Gadget", "Instant", "thermos", "1/2/0/1/0/1 = 5")
add("PalMarmotBeanie", b_marmot_beanie, 400, "Rare", "Companion", "Companion", "bonnet de la marmotte", "2/2/0/0/0/0 = 4")
add("PotionSpeed", b_potion_speed, 800, "Rare", "Potion", "Consumable", "thermos de vitesse", "1/2/0/1/0/1 = 5")
add("PotionLuckCocoa", b_cocoa, 600, "Common", "Potion", "Consumable", "chocolat chaud de chance", "1/1/0/1/0/0 = 3")

# Recoloration proposee de la luge quand l'habillage est porte (fichier du Lead) : patins rouges.
SLED_PAINT = {"Iron": ("PaintRed", "A8262C", "Metal")}


# =========================================================================================================
# Rendus
def skin_mat(objs, png, name):
    m = T.image_mat(name, os.path.join(root, png), rough=0.85)
    for o in objs:
        if G.key_of(o) == "Skin":
            o.data.materials.clear()
            o.data.materials.append(m)


def composite(by, coll, cid, card=False):
    base = []
    if cid == "SignCarvedWood":
        base = [o for o in G.import_fbx(root, SIGN_FBX, coll) if G.key_of(o) != "Anchor"]
        G.paint(base, COLORS, EMIT, None, card)
    elif cid == "RideSledRed":
        base = [o for o in G.import_fbx(root, LUGE_FBX, coll) if G.key_of(o) != "Anchor"]
        G.paint(base, COLORS, EMIT, {k: v[0] for k, v in SLED_PAINT.items()}, card)
    elif cid == "PalMarmotBeanie":
        base = [o for o in G.import_fbx(root, MARMOT_FBX, coll) if G.key_of(o) != "Anchor"]
        G.paint(base, COLORS, EMIT, None, card)
        skin_mat(base, MARMOT_SKIN, "M_marmot_skin")
    extra = [o.copy() for o in by[f"MET_Collection_{cid}"] if G.key_of(o) != "Anchor"]
    for o in extra:
        coll.objects.link(o)
    G.paint(extra, COLORS, EMIT, None, card)
    out = base + extra
    for o in out:
        o.hide_render = False
    return out


CARD_DIR = {"SignCarvedWood": (0.7, 1.3, 0.35), "RideSledRed": (1.1, 0.8, 0.9), "GadgetShovel": (1.0, 1.3, 0.45),
            "GadgetThermos": (1.0, 1.3, 0.5), "PalMarmotBeanie": (1.0, 1.2, 0.5), "PotionSpeed": (1.0, 1.3, 0.5),
            "PotionLuckCocoa": (1.0, 1.3, 0.7)}


def render(sc, built, mdir):
    by = {b["spec"]["name"]: b["objs"] for b in built}
    for b in built:
        G.paint(b["objs"], COLORS, EMIT)
        for o in b["objs"]:
            if G.key_of(o) == "Anchor":
                o.hide_render = True
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    tiles = S.render_tiles(sc, built, mdir, "colM5_tmp", ref, res=(620, 480), samples=32)
    W_, H_ = S.save_grid(tiles, 4, os.path.join(mdir, f"{SLUG}_sheet.png"))
    print(f"SHEET {SLUG}_sheet.png {W_}x{H_}", flush=True)
    for o in ref:
        o.hide_render = True
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    info = {b["spec"]["cid"]: b["info"] for b in built}
    out_tiles = []
    hand = Vector((1.5, 0.6, 2.4))
    for cid, lab in (("GadgetShovel", "GadgetShovel : Grip dans la main droite"),
                     ("GadgetThermos", "GadgetThermos : Grip dans la main droite"),
                     ("PotionSpeed", "PotionSpeed : Grip dans la main droite"),
                     ("PotionLuckCocoa", "PotionLuckCocoa : Grip à l'anse")):
        coll = bpy.data.collections.new(f"P_{cid}")
        sc.collection.children.link(coll)
        objs = composite(by, coll, cid)
        grip = Vector(info[cid]["markers"]["Grip"][0])
        for o in objs:
            o.matrix_world = Matrix.Translation((hand - grip) * U) @ o.matrix_world
        ppl = V.person(coll, 0.0, 0.0)
        out_tiles.append(G.shot(sc, Vector((-1.5, -1.0, 0)), Vector((2.8, 2.0, 5.4)),
                                os.path.join(mdir, f"colM5_porte_{cid.lower()}.png"), lab, (1.2, 1.0, 0.45)))
        for o in objs + ppl:
            o.hide_render = True
    for cid, mn, mx, pp, lab, direction in (
            ("SignCarvedWood", (-1.6, -1.0, 0), (3.6, 1.2, 7.8), (2.5, 0.6), "SignCarvedWood : panneau vert + habillage",
             (0.7, 1.3, 0.3)),
            ("RideSledRed", (-1.0, -2.5, 0), (3.2, 2.5, 5.2), (2.2, 0.0), "RideSledRed : luge recolorée + plaid",
             (1.1, 0.8, 0.8)),
            ("PalMarmotBeanie", (-0.8, -1.4, 0), (2.4, 1.4, 5.2), (1.6, -0.2), "PalMarmotBeanie : marmotte + bonnet",
             (1.0, 1.2, 0.4))):
        coll = bpy.data.collections.new(f"P_{cid}")
        sc.collection.children.link(coll)
        objs = composite(by, coll, cid)
        ppl = V.person(coll, *pp)
        out_tiles.append(G.shot(sc, Vector(mn), Vector(mx), os.path.join(mdir, f"colM5_porte_{cid.lower()}.png"), lab,
                                direction))
        for o in objs + ppl:
            o.hide_render = True
    S.save_grid(out_tiles, 4, os.path.join(mdir, f"{SLUG}_porte.png"))
    print(f"SHEET {SLUG}_porte.png", flush=True)
    G.card_mode(sc)
    out = []
    for b in built:
        cid = b["spec"]["cid"]
        coll = bpy.data.collections.new(f"C_{cid}")
        sc.collection.children.link(coll)
        objs = composite(by, coll, cid, card=True)
        p = os.path.join(root, "assets", "icons", "collection", f"{cid}.png")
        G.card_shot(sc, objs, p, CARD_DIR[cid])
        print(f"CARD {os.path.relpath(p, root)} parts={len(objs)}", flush=True)
        out.append(f"assets/icons/collection/{cid}.png")
        for o in objs:
            o.hide_render = True
    sc.render.film_transparent = False
    return [f"assets/models/{CAT}/{SLUG}_sheet.png", f"assets/models/{CAT}/{SLUG}_porte.png"] + out


# =========================================================================================================
# Fiche
INTRO = ["Commande : Studio Director, 2026-12-10 (agent Art permanent, DEC-088) : lot M5 = les **Rares puis les Communs "
         "qui sont des objets 3D sans modèle** (vérifiés dans `Config/Catalog` et l'audit v6), par ordre de visibilité. "
         "Mêmes règles que M1 à M4 : **aucun envoi Open Cloud, aucune insertion Studio**. Les coffres de rareté et "
         "l'arène (DEC-133, autre agent Art) ne sont pas touchés.",
         "",
         "Rares du catalogue (18) : déjà modélisés (`PalMarmot`, `RideSledWood`, `SnowmanSkier`, `SnowmanFamily`, "
         "`BigFirWool`) ; sans maillage (traînées, danses, aura : `TrailFlakes`, `TrailBlueMist`, `TrailStars`, "
         "`DanceChamois`, `DanceWaltz`, `DanceJig`, `AuraFrost`) ; **6 objets 3D faits ici**, dans l'ordre de "
         "visibilité : `SignCarvedWood` (habillage des panneaux, vu sur chaque piste), `RideSledRed` (habillage de la "
         "luge), `GadgetShovel` et `GadgetThermos` (tenus), `PalMarmotBeanie` (accessoire de la marmotte), `PotionSpeed` "
         "(consommable).",
         "",
         "Communs du catalogue (28) : déjà modélisés (compagnons, décors et façades des lots 1 et 2) ; sans maillage "
         "(autocollants = images, émotes, titres, impact `ImpactPof`) ; **1 objet 3D fait ici** : `PotionLuckCocoa`. "
         "Les 4 autocollants demandent des images (voir les limites).",
         "",
         "**7 FBX** : 4 objets complets, 2 habillages (`SignCarvedWood` sur les 4 panneaux de piste, `RideSledRed` sur la "
         "luge : `PivotTo(base:GetPivot())`) et 1 accessoire de compagnon (`PalMarmotBeanie`, soudé à l'os `Head`).",
         "",
         "Budgets : ≤ 2 000 triangles par objet (visé < 1 200), ≤ 5 MeshParts, une matière par MeshPart. Signatures "
         "(Art Bible §55.2) : **Rare** = un accessoire **textile ou végétal** (ruban rouge, plaid, laine tricotée, "
         "guirlande de sapin), aucun mouvement ; **Commun** = couleurs de la palette, rien qui brille. Aucun Neon, aucune "
         "PointLight, aucun texte ni logo, aucune image nouvelle.",
         "",
         "**Cartes 512 × 512** (fond transparent, cadrage 3/4) : `assets/icons/collection/<Id>.png` pour les 7 objets "
         "(habillages rendus sur leur base : panneau vert, luge recolorée, marmotte peinte)."]


def sections(models):
    rows = ["| Modèle | Id | Rareté | Emplacement | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | "
            "Prestige proposé (S/D/L/P/M/Son) |", "|---|---|---|---|---|---|---|---|"]
    for m in models:
        r = ROLE[m["name"]]
        x, y, z = m["rr"]["size_studio"]
        n = len([p for p in m["rr"]["parts"] if not p.endswith("_Anchor")])
        tri = m["rr"]["triangles"]
        rows.append(f"| `{m['name']}` | `{r['cid']}` | {r['rarity']} | `{r['slot']}` | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | "
                    f"{tri} / {m['budget']} | {n}{' (+ `_Anchor`)' if n < len(m['rr']['parts']) else ''} | {r['prestige']} |")
    tot = sum(m["rr"]["triangles"] for m in models)
    rows += ["", f"Total : **{tot} triangles** pour {len(models)} FBX.",
             "", "Paliers (§55.2) : Commun 1 à 3, Rare 4 à 6 (D ≥ 2, M = 0). Notes proposées par l'Art (P et Son supposent "
             "les effets et sons proposés : rien n'est codé)."]
    keys = ["Clés du lot (couleur et matière posées par la finition, table `EXTRA`) :", "",
            "| Clé | Couleur | Matière | Usage |", "|---|---|---|---|"]
    for k, (hx, mt, *_r, use) in KEYS.items():
        keys.append(f"| `{k}` | #{hx} | {mt} | {use} |")
    keys += ["", "Clés de la palette reprises : `WoodDark`, `WoodLight` (textures déjà envoyées), `Snow`, `Fir`, "
             "`Fabric` (ruban rouge), `FabricCream`, `WoolNavy`, `Steel`, `Iron`, `Red`, `White`."]
    paint_ = ["Quand l'habillage est porté, le code recolore la pièce `_Iron` de `MET_Glisse_Luge_A` (les patins). "
              "**Proposition** de l'Art (fichier du **Lead**) :", "",
              "| Pièce de `MET_Glisse_Luge_A` | Couleur | Matière |", "|---|---|---|"]
    for k, (_, hx, mt) in SLED_PAINT.items():
        paint_.append(f"| `_{k}` | #{hx} | {mt} |")
    use = ["Usages proposés (rien n'est codé) :", "", "| Objet | Pose et repères | Effet ou son proposé |", "|---|---|---|",
           "| `SignCarvedWood` | soudé sur chacun des 4 panneaux de piste | — |",
           "| `RideSledRed` | soudé sur la luge, patins recolorés | traînée de neige de la luge inchangée (P = 1) |",
           "| `GadgetShovel` | `Grip` main droite, `Grip_2` main gauche | « pelletée » de neige, petit mur 30 s devant "
           "`Blade` |",
           "| `GadgetThermos` | `Grip` main droite | vapeur à `Steam`, gorgée |",
           "| `PalMarmotBeanie` | `HatPoint` sur l'os `Head` | — |",
           "| `PotionSpeed` | `Grip` main droite, au moment de boire | vapeur à `Steam` |",
           "| `PotionLuckCocoa` | `Grip` à l'anse, au moment de boire | vapeur à `Steam` |"]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Clés et matières", keys),
            ("Recoloration de la luge (proposition)", paint_), ("Usages", use)]


LIMITS = ["Rien n'est importé ; aucune capture Studio (qualité haute et basse, éclairage Realistic, à faire à l'import, "
          "DEC-025). Statut : **exécuté localement** (généré, exporté, FBX relus, planches et cartes rendues dans Blender). "
          "Aucun envoi Open Cloud.",
          "**Autocollants** (`StickerPeak`, `StickerGroomer`, `StickerCocoa`, `StickerHeart`, Communs) : ce sont des "
          "**images** (Decal sur le badge ou le sac), pas des maillages : il faut 4 images à dessiner et à envoyer (accord "
          "du créateur). Pas faits dans ce lot.",
          "**Panneaux de piste** : l'habillage est calé sur le gabarit commun des 4 panneaux (`MET_Sign_Piste_Green` "
          "mesuré) ; il couvre aussi le cadre de fer forgé `PisteSignIron` si les deux sont portés : un seul habillage "
          "à la fois (code).",
          "**Luge à patins rouges** : patins rouges seulement si le code recolore `_Iron` (proposition) ; le plaid est "
          "posé sur l'assise mesurée, l'avatar assis le recouvre en partie.",
          "**Bonnet de la marmotte** : posé sur le haut de la tête mesuré à la pose de repos ; il suit la tête seulement "
          "si le code le soude à l'os `Head`.",
          "**Consommables** (`PotionSpeed`, `PotionLuckCocoa`) : modèles pour la carte et la tenue au moment de boire "
          "(proposition) ; leur effet est du code.",
          "**Cartes** : rendus Blender (Eevee, fond transparent, 512 × 512), pas des captures Studio. Aucune image n'est "
          "envoyée."]


models = V.run_pipeline(root, "model_collection_lotM5.py", SLUG, "Collection v7, lot M5 (Rares et Communs)",
                        SPECS, render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                        finish_title="collection v7, lot M5", category=CAT, fiche_prefix="import", finish_prefix="finish")
print(f"COLM5_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)} info={INFO}", flush=True)
d = dict(title="Collection v7, lot M5 : 6 Rares et 1 Commun (objets 3D sans modèle)",
         script="model_collection_lotM5.py", blend=f"assets/blender/{CAT}/{SLUG}.blend", models=models,
         renders=([f"assets/models/{CAT}/{SLUG}_sheet.png", f"assets/models/{CAT}/{SLUG}_porte.png"]
                  + [f"assets/icons/collection/{s['cid']}.png" for s in SPECS]) if DO_RENDER else [],
         finish=f"finish_{SLUG}_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-collection-lotM5-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
