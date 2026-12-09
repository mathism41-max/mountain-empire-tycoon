# model_collection_lot2.py : COLLECTION V6, LOT 2 : decors poses Commun, Epique, Legendaire et Limited
# (ECONOMIE_BOUTIQUE_V2 §17.4 ; ids de src/shared/Config/Catalog.luau ; emplacements MODELES_STATION annexe A ;
# ordre de docs/reports/art-collection-v6-audit-2026-12-09.md : lots 2 et 3 de l'audit reunis).
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main, rien telecharge,
# aucune IA generative, aucune ressource exterieure, rien copie d'un autre jeu.
# Usage : blender --background --factory-startup --python tools/blender/model_collection_lot2.py -- <racine> [--no-render]
# Produit : assets/blender/collection/collection_lot2.blend, assets/models/collection/<id>.fbx (+ _parts.json),
#   planches assets/models/collection/collection_lot2_sheet.png et collection_lot2_contexte.png,
#   tools/blender/finish_collection_lot2_studio.luau, docs/reports/import-collection-lot2-<date>.md
#
# Regles (identiques au lot 1) : modele `MET_Collection_<Id>` range dans ReplicatedStorage.MET_Assets.Collection ; une
# matiere par MeshPart (cle de palette) ; objet COMPLET qui remplace la base sans coffre de son emplacement (pivot au sol au
# centre de l'emprise, facade cote +Y Blender = -Z Roblox) ; facade = habillage pose au pivot du batiment (`OverlayOf`).
# Aspect de rarete (Art Bible §47.3, §55) : Commun = rien qui brille ; Epique = fer forge, laiton et lueur chaude Neon,
# AUCUN mouvement ni particule ; Legendaire = or, scintillement `Glint` (Part separee), mouvement doux ; Limited = noir
# irise (fer noirci `Foil` + liseré Neon `Iris` dont la teinte glisse), etoile de cristal, mouvement. Aucune PointLight.
#
# Les 9 objets (10 modeles) :
#  Commun     : DeckchairPlaid (Deckchair, a adapter), RentalShutRed (Facade : habillages _L1 et _L2, a adapter)
#  Epique     : IglooLantern, IglooForged (Igloo, a adapter : coque d'igloo creuse commune), BigFirLantern (BigFir)
#  Limited    : LtdNoelSleigh (Monument, Noel : a livrer avant le 25 decembre)
#  Legendaire : StatueChamois, ClockAutomaton, Carousel (Monument)
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import chalet_kit as C

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
M = 1 / U
CAT = "collection"

KEYS = {
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton (reprise des lots A a K)"),
    "Gold": ("E2B03C", "Metal", 0.30, 1.0, False, "or : dorures, bronze dore (reprise du lot K)"),
    "GoldLight": ("FFD27A", "Neon", 0.30, 0.0, False, "lumiere doree (Legendaire) : lanternes, halo du cadran, ampoules"),
    "PlaidRed": ("9E2B2B", "Fabric", 0.95, 0.0, False, "plaid ecossais : fond rouge (reprise du lot Epique)"),
    "PlaidGreen": ("2F4F3A", "Fabric", 0.95, 0.0, False, "plaid ecossais : bandes vert sapin (reprise)"),
    "PaintRed": ("A8322D", "Wood", 0.75, 0.0, False, "bois peint rouge : volets et jardinieres de la location"),
    "Fur": ("D8CBB0", "Fabric", 0.95, 0.0, False, "peaux de mouton : coussins de l'igloo aux lanternes"),
    "FurBrown": ("8A6A4E", "Fabric", 0.95, 0.0, False, "peaux brunes : banc de l'igloo a la porte forgee"),
    "Crystal": ("BFE9FF", "Ice", 0.10, 0.0, False, "cristal de glace (reprise du lot K) : patins et etoile du traineau"),
    "NightIron": ("16161C", "Foil", 0.25, 1.0, False, "fer noirci irise (Limited) : Reflectance 0,25 posee par la finition"),
    "Iris": ("4B2A7A", "Neon", 0.30, 0.0, False, "liseré irise (Limited) : teinte qui glisse violet, sarcelle, vert, cuivre (code)"),
    "Velvet": ("3A1F4F", "Fabric", 0.90, 0.0, False, "velours nuit violine : banquettes du traineau (Limited)"),
    "GiftViolet": ("4B2A7A", "Fabric", 0.90, 0.0, False, "papier des paquets : violet de la palette Limited"),
    "GiftTeal": ("0F6B6B", "Fabric", 0.90, 0.0, False, "papier des paquets : sarcelle de la palette Limited"),
    "Copper": ("B06A3B", "Metal", 0.35, 1.0, False, "cuivre : rubans des paquets, grelots (Limited)"),
}
S.register_keys(KEYS)
EMIT = {"Light": ("FFB65C", 2.0), "GoldLight": ("FFD27A", 2.2), "Iris": ("7A4FC0", 2.4)}
REFLECT = {"NightIron": 0.25}
TRANSP = {"Crystal": 0.25}

# Emplacements (MODELES_STATION annexe A) : L x P (studs, l'objet peut tourner de 90 degres), hauteur maximale.
# Monument : emplacement 24 x 24 x 40 ; les objets de la v6 visent la base « Sculpture de neige » (14 x 14).
SLOTS = {"Deckchair": (4, 6, 4), "Igloo": (12, 12, 8), "BigFir": (14, 14, 30), "Monument": (14, 14, 40), "Facade": None}


# =========================================================================================================
# Bases lues sur les FBX du depot (studs Blender)
def fbx_info(rel, want=("_Red",)):
    K.reset_scene()
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(root, rel), axis_forward="-Z", axis_up="Y")
    objs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    mn, mx = K.world_bbox(objs)
    mn, mx = mn / U, mx / U
    box = ((round(mn.x, 3), round(mn.y, 3), round(mn.z, 3)), (round(mx.x, 3), round(mx.y, 3), round(mx.z, 3)))
    parts = {}
    for o in objs:
        nm = o.name.split(".")[0]
        if any(nm.endswith(w) for w in want):
            a, b = K.world_bbox([o])
            parts[nm] = tuple(round(c, 4) for c in ((a + b) / 2))   # metres
    print(f"BASE_BOX {rel} {box} {parts}", flush=True)
    return box, parts


BASES = {"rental1": "assets/models/buildings/rental_l1_v3.fbx", "rental2": "assets/models/buildings/rental_l2_v2.fbx",
         "igloo": "assets/models/decor/garden_igloo_a.fbx", "fir": "assets/models/vegetation/fir_l.fbx",
         "deckchair": "assets/models/decor/deckchair.fbx", "sculpture": "assets/models/decor/snow_sculpture_a.fbx",
         "firwool": "assets/models/collection/bigfirwool.fbx", "deck_epic": "assets/models/catalog/decor_deckchair_plaid.fbx"}
INFO = {k: fbx_info(v) for k, v in BASES.items()}
BOX = {k: v[0] for k, v in INFO.items()}


def red_shift(key, name, y_red):
    """Decalage (m) entre le repere du script de la location et le FBX recentre : centre mesure de l'enseigne `_Red`
    (x = 0, y = y_red dans le script d'origine)."""
    c = INFO[key][1][name]
    return Vector((c[0] - 0.0, c[1] - y_red, 0.0))


# =========================================================================================================
# Outils
def center_xy(a):
    """Recentre la boite en X et Y sur l'origine (pivot de FinishImport). Renvoie le decalage applique (a soustraire)."""
    lo = Vector((1e9, 1e9))
    hi = Vector((-1e9, -1e9))
    for b in a.bms.values():
        for v in b.verts:
            lo.x, lo.y = min(lo.x, v.co.x), min(lo.y, v.co.y)
            hi.x, hi.y = max(hi.x, v.co.x), max(hi.y, v.co.y)
    c = (lo + hi) / 2
    for b in a.bms.values():
        for v in b.verts:
            v.co.x -= c.x
            v.co.y -= c.y
    return Vector((c.x, c.y, 0.0))


def shifted(sh, cols_spec, markers):
    """Colliders et reperes ecrits avant center_xy : on leur applique le meme decalage."""
    cols = V.Cols()
    for c in cols_spec:
        cc = Vector(c[1]) - sh
        cols.add_c(c[0], tuple(cc), c[2], rotz=c[3] if len(c) > 3 else 0.0)
    mk = {k: (tuple(Vector(p) - sh), look) for k, (p, look) in markers.items()}
    return cols, mk


def anchor_about(a, box):
    """Boite `_Anchor` symetrique autour du centre de la base (meme pivot que la base, meme hauteur)."""
    (mnx, mny, _), (mxx, mxy, mxz) = box
    cx, cy = (mnx + mxx) / 2, (mny + mxy) / 2
    hx, hy = (mxx - mnx) / 2, (mxy - mny) / 2
    for b in a.bms.values():
        for v in b.verts:
            hx, hy = max(hx, abs(v.co.x - cx)), max(hy, abs(v.co.y - cy))
    V.anchor(a, (cx - hx, cy - hy, 0.0), (cx + hx, cy + hy, mxz))


def taper(a, key, p0, p1, r0, r1, seg=6):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    q = d.normalized().to_track_quat("Z", "Y")
    a.cyl(key, r0, d.length, tuple(p0), rot=tuple(q.to_euler()), seg=seg, r2=r1)


def ell(a, key, c, s, seg=12, rings=8, rot=(0, 0, 0)):
    a.uvsphere(key, 1.0, tuple(c), scale=tuple(s), rot=rot, seg=seg, rings=rings)


def polyline(a, key, pts, w, h):
    for p, q in zip(pts, pts[1:]):
        a.beam(key, tuple(p), tuple(q), w, h)


def merge(a, t, Mx):
    """Copie les maillages d'un asset temporaire `t` (cles sans groupe) dans `a` (groupe courant de `a`), transformes."""
    for k, src in t.bms.items():
        dst = a.bm(k)
        mp = {}
        for v in src.verts:
            mp[v] = dst.verts.new(Mx @ v.co)
        for f in src.faces:
            try:
                nf = dst.faces.new([mp[v] for v in f.verts])
                nf.smooth = f.smooth
            except ValueError:
                pass


def tmp():
    return V.VAsset("TMP")


def spiral_xz(a, key, c, r0, r1, a0, turns, w=0.1, seg=10, y=0.0):
    """Volute de fer forge dans le plan XZ (y fixe), pour les facades : c = (x, z)."""
    pts = []
    for i in range(seg + 1):
        t = i / seg
        ang = a0 + t * turns * 2 * math.pi
        r = r0 + (r1 - r0) * t
        pts.append(Vector((c[0] + r * math.cos(ang), y, c[1] + r * math.sin(ang))))
    for i in range(seg):
        a.beam(key, tuple(pts[i]), tuple(pts[i + 1]), w, w)
    return pts


def star_profile(r, inner=0.45, n=5):
    return [((r if i % 2 == 0 else r * inner) * math.cos(math.pi / 2 + i * math.pi / n),
             (r if i % 2 == 0 else r * inner) * math.sin(math.pi / 2 + i * math.pi / n)) for i in range(2 * n)]


def brass_lantern(a, base, s=1.0, body="Brass", glass="Light", glass_group=None, posts=True):
    """Lanterne de laiton (ou de fer), base = centre du dessous ; hauteur ~1,45 s. Renvoie le centre de la vitre."""
    x, y, z = base
    a.box(body, (0.62 * s, 0.62 * s, 0.1 * s), (x, y, z + 0.05 * s))
    g = a.group
    if glass_group:
        a.group = glass_group
    a.box(glass, (0.44 * s, 0.44 * s, 0.64 * s), (x, y, z + 0.42 * s))
    a.group = g
    if posts:
        for sx in (-1, 1):
            for sy in (-1, 1):
                a.box(body, (0.07 * s, 0.07 * s, 0.7 * s), (x + sx * 0.25 * s, y + sy * 0.25 * s, z + 0.43 * s))
    a.cone(body, 0.5 * s, 0.38 * s, (x, y, z + 0.76 * s), seg=4, twist=R(45), smooth=False)
    a.ico(body, 0.1 * s, (x, y, z + 1.2 * s), sub=1)
    return (x, y, z + 0.42 * s)


# --- booleens exacts (coque creuse d'igloo) ---------------------------------------------------------------------
def _bm_obj(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def bm_ellipsoid(c, s, seg=24, rings=12):
    b = bmesh.new()
    bmesh.ops.create_uvsphere(b, u_segments=seg, v_segments=rings, radius=1.0, matrix=K.mat4(c, (0, 0, 0), s))
    return b


def bm_prism_y(profile, y0, y1):
    """Prisme ferme : profil (x, z) convexe ou non, de y0 a y1."""
    b = bmesh.new()
    a0 = [b.verts.new((x, y0, z)) for x, z in profile]
    a1 = [b.verts.new((x, y1, z)) for x, z in profile]
    n = len(profile)
    b.faces.new(a0)
    b.faces.new(list(reversed(a1)))
    for i in range(n):
        j = (i + 1) % n
        b.faces.new((a0[i], a1[i], a1[j], a0[j]))
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    return b


def boolean_chain(base_bm, ops):
    """base_bm puis [(operation, bm)] -> nouveau bmesh (solveur exact)."""
    ob = _bm_obj("BOOL_base", base_bm)
    tmp_objs = [ob]
    for i, (op, bm) in enumerate(ops):
        c = _bm_obj(f"BOOL_{i}", bm)
        c.hide_render = c.hide_viewport = True
        tmp_objs.append(c)
        m = ob.modifiers.new(f"b{i}", "BOOLEAN")
        m.operation = op
        m.object = c
        m.solver = "EXACT"
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    out = bmesh.new()
    out.from_mesh(me)
    for o in tmp_objs:
        md = o.data
        bpy.data.objects.remove(o)
        bpy.data.meshes.remove(md)
    bpy.data.meshes.remove(me)
    return out


def append_bm(a, key, src, smooth=True):
    dst = a.bm(key)
    mp = {v: dst.verts.new(v.co) for v in src.verts}
    for f in src.faces:
        try:
            nf = dst.faces.new([mp[v] for v in f.verts])
            nf.smooth = smooth
        except ValueError:
            pass


def arch_profile(hw, zs, seg=10, z0=-0.6):
    """Profil d'arche (x, z) : piedroits verticaux de z0 a zs, demi-cercle de rayon hw."""
    pts = [(hw, z0), (hw, zs)]
    for i in range(1, seg):
        t = math.pi * i / seg
        pts.append((hw * math.cos(t), zs + hw * math.sin(t)))
    pts += [(-hw, zs), (-hw, z0)]
    return pts


# =========================================================================================================
# 1. Transat au plaid (DeckchairPlaid, Commun, Deckchair 4 x 6 x 4) : ramene du transat Epique (v5) a l'aspect Commun :
#    bois simple, pieds droits, plaid jete sur le dossier (rouge, 2 bandes vertes), sans coussin, volute ni fronton.
SLOPE = math.atan((0.95 - 0.78) / 2.3)
BK0, BK1 = Vector((-0.35, 0.80)), Vector((-1.85, 2.45))
BD = (BK1 - BK0).normalized()
BN = Vector((BD.y, -BD.x))
if BN.x < 0:
    BN = -BN


def zr_d(y):
    return 0.78 + (y + 0.35) / 2.3 * 0.17


def b_deckchair(a):
    for s in (-1, 1):
        x = s * 0.98
        a.beam("WoodLight", (x, 1.98, zr_d(1.98)), (x, -0.40, zr_d(-0.40)), 0.15, 0.30)             # longerons
        a.beam("WoodLight", (x, -0.35, 0.80), (x, -1.85, 2.45), 0.14, 0.26)                         # montants du dossier
        a.beam("WoodLight", (x * 0.99, -2.0, 0.0), (x * 0.99, -1.30, 1.55), 0.12, 0.2)              # bequille arriere
        for y in (1.72, -0.22):                                                                     # pieds droits
            a.box("WoodLight", (0.17, 0.17, zr_d(y) - 0.08), (x, y, (zr_d(y) - 0.08) / 2))
    for y in (1.72, -0.22):
        a.beam("WoodLight", (-0.98, y, 0.32), (0.98, y, 0.32), 0.08, 0.08)                          # entretoises
    for k in range(7):                                                                              # lattes d'assise
        y = 1.86 - k * 0.34
        a.box("WoodLight", (2.1, 0.24, 0.07), (0, y, zr_d(y) + 0.19), rot=(SLOPE, 0, 0))
    for xk in (-0.64, -0.32, 0.0, 0.32, 0.64):                                                      # lattes du dossier
        p0 = BK0 + BN * 0.13 + BD * 0.18
        p1 = BK1 + BN * 0.13 - BD * 0.05
        a.beam("WoodLight", (xk, p0.x, p0.y), (xk, p1.x, p1.y), 0.24, 0.07)
    # plaid jete sur le dossier : pan avant, rouleau sur le haut, pan arriere ; deux bandes vertes (ecossais)
    pw = 1.72
    f0 = BK0.lerp(BK1, 0.38) + BN * 0.22
    f1 = BK1 + BN * 0.22 - BD * 0.02
    a.beam("PlaidRed", (0, f0.x, f0.y), (0, f1.x, f1.y), pw, 0.07)
    top = BK1 + BN * 0.06 + BD * 0.05
    a.cyl("PlaidRed", 0.17, pw, (-pw / 2, top.x, top.y), rot=(0, R(90), 0), seg=8)
    b1 = BK1 - BN * 0.11 - BD * 0.55
    b0 = BK1 - BN * 0.11 + BD * 0.02
    a.beam("PlaidRed", (0, b0.x, b0.y), (0, b1.x, b1.y), pw, 0.06)
    for xk in (-0.48, 0.42):
        a.beam("PlaidGreen", (xk, f0.x + BN.x * 0.04, f0.y + BN.y * 0.04), (xk, f1.x + BN.x * 0.04, f1.y + BN.y * 0.04), 0.16, 0.02)
    m = f0.lerp(f1, 0.55) + BN * 0.04
    a.beam("PlaidGreen", (-pw / 2, m.x, m.y), (pw / 2, m.x, m.y), 0.14, 0.02)
    center_xy(a)
    return dict(cols=V.Cols(), markers={}, groups_doc=[
        "Remplace la base `Deckchair` (`MET_Decor_Deckchair_A`) : même emprise, dossier vers +Z Roblox comme la base. "
        "Transat de mélèze simple (`WoodLight` : longerons, pieds droits, 7 lattes d'assise, 5 lattes de dossier) et **plaid "
        "écossais jeté sur le dossier** (`PlaidRed`, 2 bandes et une traverse `PlaidGreen`).",
        "Aspect Commun (Art Bible §55.2) : **pas de coussin, de volute, de fronton ni de pied tourné** (ils restent à l'ancien "
        "transat Épique `MET_Decor_Deckchair_Plaid`, à ne plus envoyer). Aucune lumière. Aucune collision propre (comme la base)."])


# =========================================================================================================
# 2. Location aux volets rouges (RentalShutRed, Commun, Facade) : habillages de MET_Building_Rental_L1_V3 et
#    MET_Building_Rental_L2_V2 (aucun des deux n'a de volets : on les ajoute, ouverts contre le mur, peints en rouge)
def heart(r):
    pts = []
    for i in range(12):
        t = 2 * math.pi * i / 12
        x = 16 * math.sin(t) ** 3
        z = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((x / 17 * r, z / 17 * r))
    return pts


def shutter(a, face, hinge, lw, z0, z1, outward):
    """Volet ouvert a plat contre le mur. face : 'F' (mur +Y, plan y = hinge[1]) ou 'L' (mur -X, plan x = hinge[0]).
    hinge : point (studs) du bord de la fenetre ; outward : +1 / -1 le long du mur."""
    lh = z1 - z0
    zc = (z0 + z1) / 2
    if face == "F":
        x0, yw = hinge[0], hinge[1]
        cx = x0 + outward * (0.04 + lw / 2)
        a.box("PaintRed", (lw, 0.11, lh), (cx, yw + 0.055, zc), grain=(0, 0, 1))
        for zz in (z0 + 0.32, z1 - 0.32):
            a.box("PaintRed", (lw - 0.1, 0.07, 0.22), (cx, yw + 0.14, zz), grain=(1, 0, 0))
            a.box("Iron", (lw * 0.62, 0.05, 0.08), (x0 + outward * (0.04 + lw * 0.31), yw + 0.2, zz))
        a.prism("Timber", heart(0.24), 0.04, (cx, yw + 0.12, z0 + lh * 0.66))
    else:
        xw, y0 = hinge[0], hinge[1]
        cy = y0 + outward * (0.04 + lw / 2)
        a.box("PaintRed", (0.11, lw, lh), (xw - 0.055, cy, zc), grain=(0, 0, 1))
        for zz in (z0 + 0.32, z1 - 0.32):
            a.box("PaintRed", (0.07, lw - 0.1, 0.22), (xw - 0.14, cy, zz), grain=(0, 1, 0))
            a.box("Iron", (0.05, lw * 0.62, 0.08), (xw - 0.2, y0 + outward * (0.04 + lw * 0.31), zz))
        a.prism("Timber", heart(0.24), 0.04, (xw - 0.12, cy, z0 + lh * 0.66), rot=(0, 0, R(90)))


def window_box(a, xc, yw, w, zt, depth):
    """Jardiniere peinte en rouge sous l'appui (studs), brins de sapin et neige."""
    h = 0.62
    a.box("PaintRed", (w, depth, h), (xc, yw + depth / 2 + 0.02, zt - h / 2), bevel=0.03, grain=(1, 0, 0))
    a.box("Snow", (w - 0.1, depth - 0.06, 0.12), (xc, yw + depth / 2 + 0.02, zt + 0.02), bevel=0.04, smooth=True)
    n = max(3, int(w / 0.75))
    for i in range(n):
        x = xc - w / 2 + 0.3 + i * (w - 0.6) / max(1, n - 1)
        a.cone("Fir", 0.2, 0.55, (x, yw + depth / 2 + 0.02, zt - 0.05), seg=5, rot=(R(-12 if i % 2 else 10), 0, 0))


def b_rental_l1(a):
    sh = red_shift("rental1", "MET_Building_Rental_L1_V3_Red", 1.30 + 0.06)
    yF = (1.30 + sh.y) * M
    x0, wv, z0, hv, cw = 0.72, 0.74, 1.00, 0.82, 0.10
    lw = 0.24 * M
    zlo, zhi = (z0 - cw) * M, (z0 + hv + cw) * M
    for side in (-1, 1):
        xe = (x0 + sh.x + side * (wv / 2 + cw)) * M
        shutter(a, "F", (xe, yF), lw, zlo, zhi, side)
    window_box(a, (x0 + sh.x) * M, yF, (wv + 2 * cw) * M, (z0 - 0.06) * M, 0.5)
    anchor_about(a, BOX["rental1"])
    return dict(cols=V.Cols(), markers={}, attrs={"OverlayOf": '"MET_Building_Rental_L1_V3"'}, groups_doc=[
        "Habillage de `MET_Building_Rental_L1_V3` (location niveau 1 ; même pivot : boîte `_Anchor` centrée sur le bâtiment, "
        "même hauteur) : **2 volets de bois peints en rouge** (`PaintRed`) ouverts à plat contre le mur de part et d'autre "
        "de la fenêtre, traverses, pentures de fer (`Iron`), cœur découpé (`Timber`, sombre) ; **jardinière rouge** sous "
        "l'appui, brins de sapin (`Fir`) et neige.",
        "Volets étroits (0,24 m) : la fenêtre est serrée entre la porte, le poteau d'angle et les skis posés contre le mur. "
        "Aucune lumière, aucune collision."])


def b_rental_l2(a):
    sh = red_shift("rental2", "MET_Building_Rental_L2_V2_Red", 1.55 + 0.045)
    yF = (1.55 + sh.y) * M
    xW = (-2.15 + sh.x) * M
    for (x0, wv, z0, hv, lw) in ((1.30, 0.80, 0.80, 1.05, 0.31), (-1.50, 0.62, 0.85, 1.00, 0.24)):
        cw = 0.09
        for side in (-1, 1):
            xe = (x0 + sh.x + side * (wv / 2 + cw)) * M
            shutter(a, "F", (xe, yF), lw * M, (z0 - 0.05) * M, (z0 + hv + 0.07) * M, side)
        window_box(a, (x0 + sh.x) * M, yF, (wv + 2 * cw) * M, (z0 - 0.06) * M, 0.42)
    # petite fenetre du mur -X (y = 0, largeur 0,60)
    yw, wv, z0, hv, cw = 0.0, 0.60, 1.00, 0.75, 0.09
    for side in (-1, 1):
        ye = (yw + sh.y + side * (wv / 2 + cw)) * M
        shutter(a, "L", (xW, ye), 0.23 * M, (z0 - 0.05) * M, (z0 + hv + 0.07) * M, side)
    anchor_about(a, BOX["rental2"])
    return dict(cols=V.Cols(), markers={}, attrs={"OverlayOf": '"MET_Building_Rental_L2_V2"'}, groups_doc=[
        "Habillage de `MET_Building_Rental_L2_V2` (location niveau 2 ; même pivot que le bâtiment) : **6 volets rouges** "
        "(`PaintRed`, traverses, pentures `Iron`, cœur découpé `Timber`) aux 2 fenêtres de la façade et à la petite fenêtre "
        "du mur latéral, **2 jardinières rouges** fleuries de sapin sous les fenêtres de façade (peu profondes : les "
        "râteliers à skis sont juste devant).",
        "Pas de volets aux 2 fenêtres du pignon (trop rapprochées). Aucune lumière, aucune collision."])


# =========================================================================================================
# 3 et 4. Igloos Epiques (type Igloo 12 x 12 x 8 ; meme emprise que l'igloo gratuit, 10 x 10) : COQUE CREUSE commune
#    (kit : un seul dessin, deux habillages), porche en arc assez haut pour un avatar de 5 studs, 4 places assises.
IRX, IRZ, ITH = 4.5, 6.75, 0.5          # demi-axes exterieurs (studs) et epaisseur de la coque
IDW, IDZ = 1.3, 4.25                     # demi-largeur de la porte, depart de l'arc (sommet 5,55)
IPW = 2.0                                # demi-largeur exterieure du porche
IPF = 5.45                               # face avant du porche (y, depuis le centre du dome)


def igloo_shell(a):
    outer = bm_ellipsoid((0, 0, 0), (IRX, IRX, IRZ), seg=20, rings=10)
    porch = bm_prism_y(arch_profile(IPW, IDZ, seg=9), 0.6, IPF)
    inner = bm_ellipsoid((0, 0, 0), (IRX - ITH, IRX - ITH, IRZ - ITH), seg=20, rings=10)
    door = bm_prism_y(arch_profile(IDW, IDZ, seg=9, z0=-1.0), -0.5, IPF + 2.0)
    res = boolean_chain(outer, [("UNION", porch), ("DIFFERENCE", inner), ("DIFFERENCE", door)])
    append_bm(a, "Snow", res, smooth=True)
    res.free()
    # assises de blocs : joints a l'ombre en arcs (rien devant le porche)
    for i in (1, 2, 4):
        phi = (math.pi / 2) * i / 5.4
        z = IRZ * math.sin(phi)
        rr = IRX * math.cos(phi) + 0.03
        n = 22
        b = a.bm("SnowShade")
        for j in range(n):
            t0, t1 = 2 * math.pi * j / n, 2 * math.pi * (j + 1) / n
            tm = (t0 + t1) / 2
            if math.sin(tm) > 0 and abs(rr * math.cos(tm)) < IPW + 0.25:
                continue
            v = [b.verts.new((rr * math.cos(t), rr * math.sin(t), z + dz)) for t, dz in ((t0, -0.05), (t1, -0.05), (t1, 0.05), (t0, 0.05))]
            f = b.faces.new(v)
            f.smooth = True
    # joints du porche (claveaux de l'arc, face avant)
    for k in range(1, 6):
        t = math.pi * k / 6
        p_in = Vector((IDW * math.cos(t), IPF + 0.03, IDZ + IDW * math.sin(t)))
        p_out = Vector((IPW * math.cos(t), IPF + 0.03, IDZ + IPW * math.sin(t)))
        a.beam("SnowShade", tuple(p_in), tuple(p_out), 0.08, 0.04)
    for s in (-1, 1):
        a.beam("SnowShade", (s * IDW, IPF + 0.03, 2.1), (s * IPW, IPF + 0.03, 2.1), 0.08, 0.04)


def igloo_cols_markers(seat_z, seats_r=2.75):
    """Collisions : anneau de 9 + 4 boites (porte libre), 2 piedroits du porche ; 4 places assises au fond."""
    cols = []
    rc = 4.0
    for k in range(1, 10):
        th = math.pi / 2 + R(36) * k
        c = (rc * math.cos(th), rc * math.sin(th), 1.5)
        cols.append((f"Wall_{k}", c, (2 * rc * math.tan(R(18)) + 0.15, 0.7, 3.0), th - math.pi / 2))
    rc2 = 3.4
    for k in range(1, 5):
        th = math.pi / 2 + R(72) * k
        c = (rc2 * math.cos(th), rc2 * math.sin(th), 4.0)
        cols.append((f"WallHigh_{k}", c, (2 * rc2 * math.tan(R(36)) + 0.1, 0.7, 2.0), th - math.pi / 2))
    for s, nm in ((-1, "PorchL"), (1, "PorchR")):
        y0 = math.sqrt(max(0.0, (IRX - ITH) ** 2 - (IDW + 0.35) ** 2))
        cols.append((nm, (s * (IDW + IPW) / 2, (y0 + IPF) / 2, 2.2), ((IPW - IDW), IPF - y0, 4.4)))
    markers = {}
    for i, ang in enumerate((-62, -21, 21, 62)):
        t = R(-90 + ang)
        p = (seats_r * math.cos(t), seats_r * math.sin(t), seat_z)
        look = (-math.cos(t), -math.sin(t), 0.0)
        markers[f"Seat_{i + 1}"] = (p, look)
    markers["Entrance"] = ((0, IPF + 1.0, 0.0), (0, 1, 0))
    return cols, markers


def b_igloo_lantern(a):
    igloo_shell(a)
    # banquette de neige en arc au fond, 4 peaux de mouton
    b_r, b_z = 2.75, 1.45
    for k in range(5):
        t0, t1 = R(-90 - 80 + 32 * k), R(-90 - 80 + 32 * (k + 1))
        p0 = Vector((b_r * math.cos(t0), b_r * math.sin(t0), b_z / 2))
        p1 = Vector((b_r * math.cos(t1), b_r * math.sin(t1), b_z / 2))
        a.beam("Snow", tuple(p0), tuple(p1), 1.15, b_z, smooth=True)
    for ang in (-62, -21, 21, 62):
        t = R(-90 + ang)
        a.ico("Fur", 1.0, (b_r * math.cos(t), b_r * math.sin(t), b_z + 0.08), scale=(0.72, 0.72, 0.16), rot=(0, 0, t), sub=1)
    # table de glace au centre et petite lanterne de laiton posee dessus
    a.cyl("Ice", 0.75, 0.95, (0, 0.2, 0), seg=8)
    a.cyl("Ice", 0.95, 0.14, (0, 0.2, 0.95), seg=8)
    brass_lantern(a, (0, 0.2, 1.09), s=0.75, posts=False)
    # lanterne suspendue sous la voute (chaine de fer)
    a.beam("Iron", (0, 0, IRZ - ITH - 0.02), (0, 0, 4.75), 0.06, 0.06)
    brass_lantern(a, (0, 0, 3.4), s=0.9, posts=False)
    # 2 piliers de blocs de glace devant le porche, grandes lanternes de laiton allumees
    for s in (-1, 1):
        x, y = s * 3.15, IPF - 0.6
        a.box("Ice", (1.0, 1.0, 1.25), (x, y, 0.625))
        a.box("Ice", (0.86, 0.86, 1.15), (x, y, 1.25 + 0.575), rot=(0, 0, R(8)))
        a.box("Snow", (0.95, 0.95, 0.16), (x, y, 2.44), bevel=0.05, smooth=True)
        brass_lantern(a, (x, y, 2.48), s=1.15)
        a.cone("Snow", 0.5, 0.2, (x, y, 2.48 + 0.76 * 1.15 + 0.1), seg=4, twist=R(45), smooth=False)
    # epi de laiton au sommet du dome
    a.cyl("Brass", 0.16, 0.3, (0, 0, IRZ - 0.12), seg=8)
    a.cone("Brass", 0.1, 0.65, (0, 0, IRZ + 0.15), seg=6)
    V.drift(a, (2.6, IPF - 1.4, 0), (1.0, 0.8, 0.4), key="Snow", sub=1)
    V.drift(a, (-2.9, -2.9, 0), (1.5, 1.2, 0.55), key="Snow", sub=1)
    cols, mk = igloo_cols_markers(b_z + 0.25)
    sh = center_xy(a)
    cols, mk = shifted(sh, cols, mk)
    return dict(cols=cols, markers=mk, groups_doc=[
        "**Coque d'igloo creuse** commune aux deux igloos Épiques (kit) : dôme de blocs de neige (`Snow`, joints d'assises "
        "`SnowShade`), **porche en arc** de 2,6 studs de large et 5,55 de haut (un avatar de 5 studs y passe debout), "
        "intérieur de 4 studs de rayon et 6,25 de haut.",
        "Habillage aux lanternes : **2 piliers de blocs de glace** (`Ice`) portant de grandes **lanternes de laiton allumées** "
        "(`Brass`, vitres `Light` #FFB65C), une lanterne suspendue sous la voûte et une petite sur la table de glace "
        "(la lueur chaude se voit par la porte), banquette de neige en arc et **4 peaux de mouton** (`Fur`), épi de laiton.",
        "Aspect Épique (§55.2) : laiton, glace taillée, lueur chaude ; aucun mouvement, aucune particule, aucune PointLight.",
        "Repères `Seat_1` à `Seat_4` (sur les peaux, regard vers la porte) et `Entrance` (devant le porche) pour la capacité "
        "« abri » (4 places). Collisions : 13 boîtes en anneau (2 rangs, la porte reste libre) et les 2 piédroits du porche."])


def b_igloo_forged(a):
    igloo_shell(a)
    # banc de rondins au fond, couvert de peaux brunes
    b_r = 2.8
    for k in range(3):
        t0, t1 = R(-90 - 70 + 47 * k), R(-90 - 70 + 47 * (k + 1))
        p0 = Vector((b_r * math.cos(t0), b_r * math.sin(t0), 1.15))
        p1 = Vector((b_r * math.cos(t1), b_r * math.sin(t1), 1.15))
        a.beam("WoodLight", tuple(p0), tuple(p1), 1.0, 0.35)
        for p in (p0, p1):
            a.cyl("Bark", 0.22, 1.0, (p.x * 0.97, p.y * 0.97, 0), seg=6)
        a.beam("FurBrown", tuple(p0 + Vector((0, 0, 0.22))), tuple(p1 + Vector((0, 0, 0.22))), 1.2, 0.12, smooth=True)
    for ang in (-60, 0, 60):
        t = R(-90 + ang)
        a.ico("FurBrown", 1.0, (b_r * 1.12 * math.cos(t), b_r * 1.12 * math.sin(t), 1.0), scale=(0.75, 0.3, 0.7), rot=(0, 0, t), sub=1)
    # brasero de fer au centre, braises chaudes (Neon)
    for k in range(3):
        t = R(120 * k)
        a.beam("Iron", (0.55 * math.cos(t), 0.3 + 0.55 * math.sin(t), 0.0), (0.3 * math.cos(t), 0.3 + 0.3 * math.sin(t), 0.9), 0.1, 0.1)
    a.cyl("Iron", 0.65, 0.35, (0, 0.3, 0.85), seg=10, r2=0.8)
    a.cyl("Light", 0.62, 0.08, (0, 0.3, 1.12), seg=10)
    # porte forgee : cadre en arc sur la face du porche, double grille ouverte vers l'exterieur, rabattue a 20 deg de la
    # facade (elle encadre l'entree sans allonger l'emprise)
    yf = IPF + 0.06
    pts = [Vector((IDW + 0.05, yf, 0.0)), Vector((IDW + 0.05, yf, IDZ))]
    for i in range(1, 6):
        t = math.pi * i / 6
        pts.append(Vector(((IDW + 0.05) * math.cos(t), yf, IDZ + (IDW + 0.05) * math.sin(t))))
    pts += [Vector((-IDW - 0.05, yf, IDZ)), Vector((-IDW - 0.05, yf, 0.0))]
    polyline(a, "Iron", pts, 0.14, 0.14)
    lw = IDW - 0.06
    for s in (-1, 1):
        hinge = Vector((s * (IDW + 0.1), yf + 0.12, 0.0))
        du = Vector((s * math.cos(R(20)), math.sin(R(20)), 0.0))

        def P(u, z):
            return tuple(hinge + du * u + Vector((0, 0, z)))

        def top(u):     # haut du vantail ferme : quart de l'arc de la porte
            xx = IDW - u
            return IDZ + math.sqrt(max(0.0, IDW ** 2 - xx ** 2)) - 0.08
        arc = [P(u, top(u)) for u in (0.0, lw * 0.35, lw * 0.7, lw)]
        polyline(a, "Iron", [P(lw, 0.15), P(0.0, 0.15)] + [P(0.0, top(0.0))] + arc[1:] + [P(lw, 0.15)], 0.1, 0.1)
        for u in (lw * 0.35, lw * 0.7):
            a.beam("Iron", P(u, 0.15), P(u, top(u) - 0.05), 0.06, 0.06)
        a.beam("Iron", P(0.0, 1.6), P(lw, 1.6), 0.07, 0.07)
        oc = hinge + du * (lw * 0.5)
        pts_v = []
        for i in range(6):
            tt = i / 5
            ang = R(90) + tt * 0.85 * 2 * math.pi
            r = 0.04 + 0.3 * tt
            pts_v.append(tuple(oc + du * (r * math.cos(ang)) + Vector((0, 0, 3.0 + r * math.sin(ang)))))
        polyline(a, "Iron", [Vector(p) for p in pts_v], 0.06, 0.06)
        a.cone("Iron", 0.07, 0.28, P(lw * 0.5, top(lw * 0.5) + 0.02), seg=4)
        for zz in (0.5, 3.6):
            a.cyl("Iron", 0.09, 0.4, (hinge.x, hinge.y, zz), seg=6)          # gonds
    # 2 lanternes de fer forge sur consoles, de part et d'autre de la porte
    for s in (-1, 1):
        x = s * (IPW + 0.55)
        a.box("Iron", (0.12, 0.5, 0.12), (s * (IPW - 0.05), IPF - 0.4, 4.0))
        a.beam("Iron", (s * (IPW - 0.05), IPF - 0.4, 4.0), (x, IPF - 0.4, 4.0), 0.1, 0.1)
        spiral_xz(a, "Iron", (s * (IPW + 0.22), 3.76), 0.03, 0.2, R(0), 0.8, w=0.06, seg=5, y=IPF - 0.4)
        V.lantern(a, (x, IPF - 0.4, 2.55), s=0.92)
    # epi de fer forge au sommet
    a.cyl("Iron", 0.08, 0.9, (0, 0, IRZ - 0.15), seg=6)
    a.ico("Iron", 0.16, (0, 0, IRZ + 0.42), sub=1)
    a.cone("Iron", 0.08, 0.3, (0, 0, IRZ + 0.55), seg=4)
    V.drift(a, (-3.0, IPF - 1.2, 0), (1.3, 0.9, 0.45), key="Snow", sub=1)
    V.drift(a, (3.1, -2.6, 0), (1.4, 1.1, 0.5), key="Snow", sub=1)
    cols, mk = igloo_cols_markers(1.5, seats_r=2.7)
    sh = center_xy(a)
    cols, mk = shifted(sh, cols, mk)
    return dict(cols=cols, markers=mk, groups_doc=[
        "Même **coque d'igloo creuse** que `IglooLantern` (kit), habillée de **fer forgé** (`Iron`) : cadre en arc sur la "
        "face du porche, **porte forgée à deux vantaux** (barreaux, traverse, volute, fleuron au sommet) ouverte vers "
        "l'extérieur et rabattue à 20° de la façade, 2 **lanternes de fer forgé** sur consoles à volute (vitres `Light`), "
        "épi de fer au sommet.",
        "Intérieur : **banc de rondins couvert de peaux brunes** (`WoodLight`, `Bark`, `FurBrown`) et **brasero de fer** à "
        "braises chaudes (`Light`, Neon : la lueur se voit par la porte ; aucune particule, aucune PointLight).",
        "Aspect Épique (§55.2) : fer forgé et lueur chaude, aucun mouvement (la porte est fixe). Repères `Seat_1` à `Seat_4` "
        "et `Entrance`, collisions comme `IglooLantern` (la porte ouverte n'a pas de collision)."])


# =========================================================================================================
# 5. Grand sapin aux lanternes (BigFirLantern, Epique, BigFir 14 x 14 x 30) : silhouette du sapin aux noeuds de laine
#    (lot 1), lanternes de laiton allumees suspendues sous les etages, epi de fer forge et lanterne au sommet.
def fir_studs(a, h, tiers, seed, rmul):
    rnd = random.Random(seed)
    trunk_h = h * 0.16
    a.cyl("Bark", h * 0.035, trunk_h + h * 0.2, (0, 0, 0), seg=8, r2=h * 0.02)
    span = h - trunk_h
    step = span / (tiers + 0.6)
    env = []
    for i in range(tiers):
        t = i / max(1, tiers - 1)
        r = h * rmul * (1 - 0.72 * t) * rnd.uniform(0.93, 1.05)
        th = step * 1.9 if i < tiers - 1 else span - i * step
        zb = trunk_h + i * step
        tw = rnd.uniform(0, math.pi)
        a.cone("Fir", r, th, (0, 0, zb), seg=12, star=0.22, twist=tw)
        if i < tiers - 1:
            z_a, z_b = th * 0.18, min(th * 0.9, step + 0.08)
            ra, rb = r * (1 - z_a / th), r * (1 - z_b / th)
            a.cone("Snow", ra, z_b - z_a, (0, 0, zb + z_a + 0.16), seg=12, star=0.22, twist=tw, rtop=rb)
        else:
            a.cone("Snow", r * 0.42, th * 0.42 + 0.18, (0, 0, zb + th * 0.58 + 0.06), seg=12, star=0.22, twist=tw)
        env.append((r, th, zb, tw))
    return env


def b_bigfir_lantern(a):
    h = 26.6
    env = fir_studs(a, h, 7, 41, 0.262)
    n = 0
    for i, (rr, th, zb, tw) in enumerate(env[1:6], start=1):
        k = 3 if i < 4 else 2
        for j in range(k):
            yaw = 0.35 + i * 1.1 + j * 2 * math.pi / k
            r = rr * 0.83
            x, y = r * math.cos(yaw), r * math.sin(yaw)
            s = 0.95 - 0.06 * i
            a.beam("Iron", (x, y, zb + 0.35), (x, y, zb - 0.32), 0.06, 0.06)              # crochet
            brass_lantern(a, (x, y, zb - 0.32 - 1.25 * s), s=s, posts=False)
            n += 1
    # epi de fer forge et lanterne de laiton au sommet (a la place d'une etoile : l'etoile reste Legendaire)
    zt = h - 0.4
    a.cyl("Iron", 0.12, 1.6, (0, 0, zt), seg=6)
    for s in (-1, 1):
        spiral_xz(a, "Iron", (s * 0.34, zt + 0.9), 0.03, 0.3, R(180 if s > 0 else 0), 0.85, w=0.07, seg=7, y=0.0)
        S.spiral_yz(a, "Iron", (s * 0.34, zt + 0.9), 0.03, 0.3, R(180 if s > 0 else 0), 0.85, w=0.07, seg=7, x=0.0)
    brass_lantern(a, (0, 0, zt + 1.6), s=1.05)
    a.cone("Snow", 0.5, 0.18, (0, 0, zt + 1.6 + 0.76 * 1.05 + 0.06), seg=4, twist=R(45), smooth=False)
    n += 1
    sh = center_xy(a)
    cols, mk = shifted(sh, [("Trunk", (0, 0, 3.0), (2.0, 2.0, 6.0))], {"Meet": ((0, 7.5, 0.0), (0, 1, 0))})
    return dict(cols=cols, markers=mk, groups_doc=[
        f"Grand sapin enneigé à 7 couronnes (`Fir`, `Snow`, tronc `Bark` : même dessin que `BigFirWool`), **{n} lanternes "
        "de laiton allumées** (`Brass`, vitres `Light` #FFB65C) suspendues à des crochets de fer sous le bord des étages, "
        "**épi de fer forgé à volutes et lanterne au sommet** (pas d'étoile : elle reste aux Légendaires).",
        "Aspect Épique (§55.2) : laiton, fer forgé, la lumière dessine la silhouette ; aucun mouvement, aucune particule, "
        "aucune PointLight. Repère `Meet` (point de rendez-vous « Y aller » de la capacité, devant le sapin). "
        "Collision : le tronc."])


# =========================================================================================================
# 6. Traineau de la nuit de Noel (LtdNoelSleigh, Limited, Monument ; base Sculpture de neige 14 x 14) : grand traineau
#    de fer noirci irise, liseré Neon `Iris`, patins de cristal, charge de paquets, etoile de cristal qui tourne, grelots.
SIDE = [(-5.0, 1.55), (3.0, 1.55), (4.1, 1.9), (4.8, 2.6), (5.15, 3.5), (5.15, 4.4), (4.85, 5.2), (4.3, 5.65),
        (3.75, 5.5), (3.75, 5.05), (4.15, 4.75), (4.4, 4.1), (4.25, 3.35), (3.7, 2.85), (2.9, 2.75), (1.6, 3.0),
        (0.2, 3.15), (-1.2, 3.3), (-2.6, 3.65), (-3.6, 4.35), (-4.2, 5.2), (-4.75, 5.95), (-5.25, 5.75), (-5.35, 4.9),
        (-5.25, 3.0)]
TOP_EDGE = SIDE[2:9] + SIDE[13:24]          # bord du haut (front enroule puis dossier) pour le liseré


def b_noel_sleigh(a):
    hw = 2.75
    # flancs (profil Y-Z extrude sur X)
    for s in (-1, 1):
        a.prism_x("NightIron", SIDE, s * hw - 0.13, s * hw + 0.13)
        # liseré irise le long du bord haut, cote exterieur
        a.group = "Iris"
        pts = [Vector((s * (hw + 0.16), y, z + 0.02)) for y, z in SIDE[1:9]]
        polyline(a, "Iris", pts, 0.1, 0.12)
        pts = [Vector((s * (hw + 0.16), y, z + 0.02)) for y, z in SIDE[14:24]]
        polyline(a, "Iris", pts, 0.1, 0.12)
        a.group = None
        # grelots sur une courroie de velours
        a.group = "Bells"
        strap = [Vector((s * (hw + 0.2), y, z - 0.35)) for y, z in ((2.6, 2.45), (0.5, 2.8), (-1.5, 3.05), (-3.0, 3.45))]
        polyline(a, "Velvet", strap, 0.06, 0.16)
        for p, q in zip(strap, strap[1:]):
            for t in (0.25, 0.75):
                c = p.lerp(q, t)
                a.ico("Copper", 0.24, (c.x + s * 0.12, c.y, c.z - 0.25), sub=1)
        a.group = None
    # caisse : plancher, tablier avant cintre, dos
    a.box("NightIron", (2 * hw - 0.1, 8.1, 0.22), (0, -1.0, 1.62))
    dash = [(3.0, 1.6), (3.55, 2.0), (3.95, 2.7), (4.15, 3.5), (4.05, 4.2), (3.85, 4.2), (3.95, 3.5), (3.75, 2.8), (3.35, 2.15), (2.85, 1.75)]
    a.prism_x("NightIron", dash, -hw + 0.1, hw - 0.1)
    a.box("NightIron", (2 * hw - 0.1, 0.22, 4.1), (0, -5.15, 1.6 + 2.05))
    a.group = "Iris"
    a.beam("Iris", (-hw + 0.2, 4.12, 4.28), (hw - 0.2, 4.12, 4.28), 0.12, 0.1)
    a.group = None
    # 2 banquettes de velours (4 places)
    for yb in (1.0, -2.1):
        a.box("Velvet", (2 * hw - 0.5, 1.7, 0.5), (0, yb, 2.55), bevel=0.12, smooth=True)
        a.box("NightIron", (2 * hw - 0.4, 1.6, 0.75), (0, yb, 1.95))
        a.box("Velvet", (2 * hw - 0.5, 0.42, 1.8), (0, yb - 1.0, 3.5), rot=(R(12), 0, 0), bevel=0.12, smooth=True)
    # patins de cristal (col de cygne vers l'avant) et jambes de force
    run = [(-5.7, 0.55), (-5.3, 0.18), (-4.6, 0.12), (3.8, 0.12), (4.9, 0.4), (5.7, 1.1), (6.1, 2.1), (6.0, 3.0),
           (5.55, 3.55), (5.0, 3.6), (4.65, 3.25), (4.7, 2.85)]
    for s in (-1, 1):
        x = s * (hw - 0.45)
        polyline(a, "Crystal", [Vector((x, y, z + 0.01)) for y, z in run], 0.34, 0.26)
        for y in (-4.2, -1.6, 0.9, 3.0):
            a.beam("NightIron", (x, y, 0.3), (x, y, 1.52), 0.18, 0.18)
        for y0, y1 in ((-4.2, -1.6), (0.9, 3.0)):
            a.beam("NightIron", (x, y0, 0.35), (x, y1, 1.45), 0.1, 0.1)
    # chargement de paquets sur la plage arriere (entre le dossier arriere et le dos)
    gifts = [((-1.45, -4.05, 1.73), (1.9, 1.7, 1.5), "GiftViolet", 8), ((0.55, -4.1, 1.73), (1.7, 1.6, 1.9), "GiftTeal", -6),
             ((1.95, -4.15, 1.73), (1.1, 1.2, 1.1), "GiftViolet", 15), ((-0.4, -4.0, 3.62), (1.5, 1.4, 1.3), "GiftTeal", -14),
             ((1.05, -4.2, 3.63), (1.0, 1.0, 1.0), "GiftViolet", 20)]
    for (x, y, z), (w, d, hh), key, yaw in gifts:
        rz = R(yaw)
        a.box(key, (w, d, hh), (x, y, z + hh / 2), rot=(0, 0, rz))
        a.box("Copper", (w + 0.04, 0.16, hh + 0.04), (x, y, z + hh / 2), rot=(0, 0, rz))
        a.box("Copper", (0.16, d + 0.04, hh + 0.04), (x, y, z + hh / 2), rot=(0, 0, rz))
        for sg in (-1, 1):
            a.ico("Copper", 1.0, (x + sg * 0.18 * math.cos(rz), y + sg * 0.18 * math.sin(rz), z + hh + 0.12),
                  scale=(0.26, 0.1, 0.16), rot=(0, R(sg * 25), rz), sub=1)
    a.box("Snow", (1.3, 1.2, 0.14), (-0.4, -4.0, 3.62 + 1.3 + 0.05), rot=(0, 0, R(-14)), bevel=0.05, smooth=True)
    # mat cintre et etoile de cristal qui tourne (groupe Star), coeur irise
    mast = [Vector((0, 4.0, 4.1)), Vector((0, 4.5, 5.4)), Vector((0, 4.6, 6.8)), Vector((0, 4.4, 7.9))]
    polyline(a, "NightIron", mast, 0.16, 0.16)
    zs = 8.95
    a.group = "Star"
    a.prism("Crystal", star_profile(1.05, inner=0.42, n=5), 0.3, (0, 4.4, zs))
    a.cyl("Iris", 0.3, 0.42, (0, 4.4 - 0.21, zs), rot=(R(-90), 0, 0), seg=8)
    a.group = None
    a.cyl("NightIron", 0.2, 0.25, (0, 4.4, 7.85), seg=8)
    # congere au pied
    V.drift(a, (0, -0.4, 0), (6.6, 3.6, 0.4), key="Snow", sub=2)
    V.drift(a, (-3.6, -5.2, 0), (1.3, 1.0, 0.45), key="Snow", sub=1)
    markers = {}
    for i, (x, y) in enumerate(((-1.25, 1.1), (1.25, 1.1), (-1.25, -2.0), (1.25, -2.0))):
        markers[f"Seat_{i + 1}"] = ((x, y, 2.85), (0, 1, 0))
    markers["StarPivot"] = ((0, 4.4, zs), (0, 1, 0))
    markers["Board"] = ((-hw - 1.2, 0.0, 0.0), (0, 1, 0))
    markers["Glint"] = ((0, 4.4, zs + 0.6), None)
    cols = [("Hull", (0, -1.0, 1.8), (2 * hw + 0.3, 8.4, 3.6)), ("Runners", (0, 0.0, 0.3), (2 * hw - 0.4, 11.6, 0.6))]
    sh = center_xy(a)
    cols, markers = shifted(sh, cols, markers)
    return dict(cols=cols, markers=markers, sep_hosts={"Glint": "Glint"}, transp=dict(TRANSP), groups_doc=[
        "**Objet Limited de Noël** (à livrer avant le 25 décembre). Grand traîneau à 4 places : flancs à col de cygne, "
        "tablier cintré, dos et plancher en **fer noirci irisé** (`NightIron`, matière `Foil`, Reflectance 0,25 posée par la "
        "finition) ; **liseré Neon `Iris`** sur le bord des flancs et du tablier (groupe `Iris` : teinte qui glisse entre "
        "violet #4B2A7A, sarcelle #0F6B6B, vert #1F6B3A et cuivre #7A4A22, script commun aux objets Divins et Limited, §47.3) ; "
        "**patins de cristal** (`Crystal`, transparence 0,25) ; 2 banquettes de velours nuit (`Velvet`).",
        "**Chargé de 5 paquets** (`GiftViolet`, `GiftTeal`, rubans et nœuds de cuivre `Copper`) ; **étoile de cristal à cœur "
        "irisé** au bout d'un mât cintré (groupe `Star` : tourne, 1 tour en 8 s ; repère `StarPivot`) ; **grelots de cuivre** "
        "sur une courroie de velours (groupe `Bells` : tintent et bougent à l'approche, I 1).",
        "Repères : `Seat_1` à `Seat_4` (banquettes, regard vers l'avant), `Board` (montée à bord, côté gauche), `Glint` "
        "(étoile, sous la Part séparée `Glint`). Pas de marque, pas de texte (DEC-050). Collisions : caisse et patins."])


# =========================================================================================================
# 7. Statue d'or du chamois (StatueChamois, Legendaire, Monument ; base Sculpture de neige 14 x 14) : chamois de bronze
#    dore sur un rocher, socle de pierre, 4 lanternes de laiton dont la flamme vacille (groupe Flame).
def chamois(t):
    """Chamois stylise en unites de hauteur au garrot (1,0), regard vers +Y, sabots a z = 0 (patte avant droite levee)."""
    G = "Gold"
    ell(t, G, (0, -0.02, 0.80), (0.165, 0.40, 0.19), seg=14, rings=9)                 # tronc
    ell(t, G, (0, 0.27, 0.84), (0.16, 0.19, 0.22), seg=12, rings=8)                   # poitrail, epaules
    ell(t, G, (0, -0.30, 0.83), (0.165, 0.2, 0.2), seg=12, rings=8)                   # croupe
    for s in (-1, 1):
        ell(t, G, (s * 0.085, -0.31, 0.70), (0.075, 0.15, 0.18), seg=10, rings=7)     # cuisses
    taper(t, G, (0, 0.34, 0.86), (0, 0.54, 1.18), 0.115, 0.075, seg=10)               # cou
    ell(t, G, (0, 0.42, 1.0), (0.09, 0.12, 0.17), seg=10, rings=7, rot=(R(-35), 0, 0))
    ell(t, G, (0, 0.60, 1.25), (0.075, 0.13, 0.085), seg=10, rings=7, rot=(R(30), 0, 0))   # tete
    ell(t, G, (0, 0.70, 1.19), (0.05, 0.07, 0.05), seg=8, rings=6, rot=(R(30), 0, 0))       # museau
    for s in (-1, 1):
        ell(t, G, (s * 0.075, 0.55, 1.33), (0.022, 0.03, 0.065), seg=6, rings=4, rot=(R(-20), R(s * 35), 0))  # oreilles
        horn = [Vector((s * 0.03, 0.59, 1.31)), Vector((s * 0.035, 0.585, 1.42)), Vector((s * 0.04, 0.565, 1.52)),
                Vector((s * 0.042, 0.53, 1.565)), Vector((s * 0.044, 0.49, 1.55)), Vector((s * 0.045, 0.475, 1.51))]
        for i, (p, q) in enumerate(zip(horn, horn[1:])):
            taper(t, G, p, q, 0.02 - 0.0025 * i, 0.0175 - 0.0025 * i, seg=5)
    ell(t, G, (0, -0.53, 0.88), (0.035, 0.05, 0.07), seg=6, rings=5, rot=(R(30), 0, 0))     # queue
    legs = {
        "FL": [(-0.075, 0.30, 0.70), (-0.075, 0.32, 0.38), (-0.075, 0.31, 0.03)],
        "FR": [(0.075, 0.30, 0.70), (0.08, 0.46, 0.50), (0.08, 0.52, 0.27)],         # levee, posee sur la pierre avant
        "HL": [(-0.09, -0.34, 0.62), (-0.09, -0.43, 0.33), (-0.085, -0.39, 0.03)],
        "HR": [(0.09, -0.34, 0.62), (0.09, -0.42, 0.33), (0.085, -0.37, 0.03)],
    }
    for nm, (p0, p1, p2) in legs.items():
        taper(t, G, p0, p1, 0.05, 0.035, seg=7)
        taper(t, G, p1, p2, 0.032, 0.026, seg=7)
        t.ico(G, 0.036, p1, sub=1)
        t.cone(G, 0.035, 0.05, (p2[0], p2[1], p2[2] - 0.03), seg=6, rot=(0, 0, 0))
    return legs


def rock_hull(a, key, c, s, n, seed, top_r=0.7):
    """Rocher : enveloppe convexe de 3 anneaux irreguliers et d'un sommet ; le dessus est un plateau a z = c.z + s.z."""
    rnd = random.Random(seed)
    pts = []
    for i in range(n):
        th = 2 * math.pi * i / n + rnd.uniform(-0.2, 0.2)
        for zf, rf0 in ((0.0, 1.0), (0.55, 0.9), (0.97, top_r)):
            rf = rf0 * rnd.uniform(0.88, 1.06)
            zz = zf * (rnd.uniform(0.9, 1.04) if zf < 0.9 else rnd.uniform(0.98, 1.0))
            pts.append((c[0] + s[0] * rf * math.cos(th), c[1] + s[1] * rf * math.sin(th), c[2] + s[2] * zz))
    pts.append((c[0], c[1], c[2] + s[2]))
    a.hull(key, pts, smooth=False)


def b_statue_chamois(a):
    # socle : marche, de, corniche ; plaque vierge d'or en facade (aucun texte, DEC-050)
    a.box("Stone", (12.4, 12.4, 0.8), (0, 0, 0.4), bevel=0.12)
    a.box("Stone", (9.6, 9.6, 3.0), (0, 0, 0.8 + 1.5), bevel=0.15)
    a.box("Stone", (10.4, 10.4, 0.5), (0, 0, 3.8 + 0.25), bevel=0.12)
    a.box("Gold", (4.2, 0.14, 1.3), (0, 4.87, 2.3), bevel=0.04)
    for s in (-1, 1):
        a.box("Snow", (12.2, 0.9, 0.16), (0, s * 5.75, 0.84), bevel=0.06, smooth=True)
        a.box("Snow", (0.9, 10.4, 0.16), (s * 5.75, 0, 0.84), bevel=0.06, smooth=True)
    top = 4.3
    # chamois (garrot 6,3 studs), tourne de 14 deg ; les rochers sont poses sous ses sabots (mesures)
    k = 6.3
    t = tmp()
    legs = chamois(t)
    zc = top + 1.75
    Mx = Matrix.Translation((0.0, -0.55, zc)) @ Matrix.Rotation(R(-14), 4, "Z") @ Matrix.Scale(k, 4)
    merge(a, t, Mx)
    hooves = {nm: Mx @ Vector(p[2]) for nm, p in legs.items()}
    z_ground = min(hooves[n].z for n in ("FL", "HL", "HR")) - 0.03 * k + 0.12
    rock_hull(a, "Rock", (0, -0.75, top - 0.1), (4.3, 3.5, z_ground - (top - 0.1)), 9, 7, top_r=0.78)
    fr_ = hooves["FR"]
    rock_hull(a, "Rock", (fr_.x + 0.15, fr_.y + 0.1, top - 0.1), (1.35, 1.15, fr_.z - 0.03 * k + 0.1 - (top - 0.1)), 6, 11,
              top_r=0.6)
    V.drift(a, (-2.6, -2.9, z_ground - 0.5), (1.5, 1.1, 0.45), key="Snow", sub=1)
    V.drift(a, (3.0, -2.2, z_ground - 0.7), (1.1, 0.9, 0.4), key="Snow", sub=1)
    print(f"CHAMOIS hooves={ {n: tuple(round(c, 2) for c in v) for n, v in hooves.items()} } rock_top={z_ground:.2f}", flush=True)
    # 4 lanternes de laiton aux angles de la marche, flamme vacillante (groupe Flame)
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * 5.45, sy * 5.45
            a.cyl("Iron", 0.16, 2.6, (x, y, 0.8), seg=6)
            a.cyl("Brass", 0.28, 0.2, (x, y, 0.8), seg=8)
            brass_lantern(a, (x, y, 3.4), s=1.0, glass="GoldLight", glass_group="Flame")
    head = Mx @ Vector((0, 0.6, 1.3))
    cols = V.Cols()
    cols.add("Plinth", (-6.2, -6.2, 0.0), (6.2, 6.2, 0.8))
    cols.add("Die", (-5.2, -5.2, 0.8), (5.2, 5.2, top))
    cols.add("Rock", (-3.4, -3.6, top), (3.4, 2.1, z_ground - 0.4))
    return dict(cols=cols, markers={"Glint": (tuple(head + Vector((0, 0, 0.6))), None),
                                    "Spawn": ((0, 8.5, 0.0), (0, 1, 0))}, sep_hosts={"Glint": "Glint"}, groups_doc=[
        "**Chamois de bronze doré** (`Gold`) d'environ 6 studs au garrot et 10 de haut aux cornes, dressé sur un rocher "
        "(`Rock`), la patte avant droite posée sur une pierre plus haute, tête tournée vers la vallée ; socle de pierre à "
        "marche, dé et corniche (`Stone`, texture déjà envoyée), plaque d'or vierge en façade (aucun texte, DEC-050), neige.",
        "**4 lanternes de laiton** sur fûts de fer aux angles : vitres `GoldLight` dans le groupe `Flame` (la flamme vacille : "
        "Transparency animée par le script commun, §55.3).",
        "Repères : `Glint` (tête, sous la Part séparée `Glint`) et `Spawn` (point d'apparition de la capacité, devant le "
        "socle, regard vers −Z Roblox). Collisions : marche, dé, rocher (le chamois n'en a pas).",
        "Forme organique faite de volumes simples (ellipsoïdes, membres effilés) : silhouette stylisée lisible de loin "
        "(cornes en crochet, pattes fines), **pas une sculpture réaliste** ; voir les limites."])


# =========================================================================================================
# 8. Horloge aux automates (ClockAutomaton, Legendaire, Monument) : tour d'horloge alpine, cadran sans chiffres, balcon
#    ou 4 automates de bois dore dansent (groupe Automatons, plateau tournant), cloche (groupe Bell), lanternes dorees.
def dancer(t, kind):
    """Petit personnage de bois dore (hauteur ~2,4), regard vers +Y."""
    G = "Gold"
    if kind == "F":
        t.cone(G, 0.62, 1.15, (0, 0, 0.0), seg=10, rtop=0.24)                       # jupe
        t.cyl(G, 0.24, 0.55, (0, 0, 1.15), seg=8, r2=0.3)                            # buste
        t.ico(G, 0.27, (0, 0, 1.98), sub=2)
        t.cone(G, 0.3, 0.32, (0, -0.04, 2.08), seg=8)                                # coiffe
    else:
        for s in (-1, 1):
            t.cyl(G, 0.13, 0.95, (s * 0.15, 0, 0.0), seg=6)                         # jambes
        t.cyl(G, 0.3, 0.75, (0, 0, 0.9), seg=8, r2=0.27)                             # veste
        t.ico(G, 0.26, (0, 0, 1.92), sub=2)
        t.cyl(G, 0.42, 0.06, (0, 0, 2.08), seg=10)                                   # bord du chapeau
        t.cyl(G, 0.22, 0.3, (0, 0, 2.12), seg=8, r2=0.18)
    for s in (-1, 1):
        taper(t, G, (s * 0.28, 0, 1.55), (s * 0.62, 0.18, 1.95 if s > 0 else 1.25), 0.08, 0.07, seg=5)


def b_clock_automaton(a):
    a.box("Stone", (10.6, 10.6, 0.45), (0, 0, 0.225), bevel=0.1)
    a.box("Stone", (8.6, 8.6, 1.2), (0, 0, 0.45 + 0.6), bevel=0.12)
    a.box("Stone", (6.0, 6.0, 7.0), (0, 0, 1.65 + 3.5), bevel=0.12)                   # fut de pierre
    a.box("WoodLight", (6.9, 6.9, 0.45), (0, 0, 8.65 + 0.22), bevel=0.05)             # corniche
    a.box("WoodDark", (6.4, 6.4, 7.6), (0, 0, 9.1 + 3.8))                             # corps de bois
    a.box("WoodLight", (6.9, 6.9, 0.3), (0, 0, 16.7 + 0.15), bevel=0.04)
    for sx in (-1, 1):                                                                # poteaux d'angle
        for sy in (-1, 1):
            a.box("Timber", (0.4, 0.4, 7.6), (sx * 3.15, sy * 3.15, 12.9))
    for s in (-1, 1):
        a.box("Snow", (10.4, 0.8, 0.14), (0, s * 4.9, 0.5), bevel=0.05, smooth=True)
    # fenetres eteintes sur les cotes et l'arriere (GlassDark), petite porte de pierre
    for (x, y, rz) in ((3.21, 0, R(90)), (-3.21, 0, R(90)), (0, -3.21, 0)):
        a.box("GlassDark", (1.0, 0.1, 1.6), (x, y, 13.6), rot=(0, 0, rz))
        a.box("Timber", (1.3, 0.14, 0.18), (x, y, 12.75), rot=(0, 0, rz))
        a.box("Snow", (1.2, 0.3, 0.1), (x * 1.02, y * 1.02, 12.86), rot=(0, 0, rz), bevel=0.04, smooth=True)
    a.prism("Timber", arch_profile(0.9, 3.6, seg=6, z0=0.0), 0.12, (0, 3.03, 1.65))
    # cadran sans chiffres : fond d'enduit, lunette et 12 reperes d'or, halo GoldLight, aiguilles (groupe Hands)
    cy, cz, rd = 3.2, 13.7, 2.2
    a.cyl("Plaster", rd, 0.12, (0, cy, cz), rot=(R(-90), 0, 0), seg=24)
    a.cyl("Gold", rd + 0.18, 0.28, (0, cy - 0.06, cz), rot=(R(-90), 0, 0), seg=24, caps=False)
    a.cyl("GoldLight", rd + 0.42, 0.1, (0, cy - 0.04, cz), rot=(R(-90), 0, 0), seg=24, caps=False)
    for i in range(12):
        t_ = 2 * math.pi * i / 12
        L_ = 0.42 if i % 3 == 0 else 0.24
        a.box("Gold", (0.12 if i % 3 else 0.18, 0.06, L_), (math.sin(t_) * (rd - 0.35), cy + 0.13, cz + math.cos(t_) * (rd - 0.35)),
              rot=(0, -t_, 0))
    a.group = "Hands"
    a.beam("Gold", (0, cy + 0.2, cz - 0.25), (0.75, cy + 0.2, cz + 0.85), 0.16, 0.05)
    a.beam("Gold", (0, cy + 0.25, cz - 0.3), (-0.15, cy + 0.25, cz + 1.75), 0.1, 0.05)
    a.cyl("Gold", 0.16, 0.12, (0, cy + 0.2, cz), rot=(R(-90), 0, 0), seg=8)
    a.group = None
    # balcon des automates sous le cadran : plancher en demi-lune, consoles, garde-corps, 2 portes en arc
    by, bz, br = 3.2, 9.3, 2.9
    a.cyl("Timber", br, 0.3, (0, by - 0.05, bz - 0.3), seg=16)
    for s in (-1, 0, 1):
        a.beam("WoodLight", (s * 1.7, by, bz - 2.0), (s * 1.7, by + 1.9, bz - 0.32), 0.3, 0.3)
    posts = []
    for i in range(9):
        t_ = math.pi * i / 8
        p = Vector((br * 0.95 * math.cos(t_), by + br * 0.95 * math.sin(t_), bz))
        posts.append(p)
        a.box("WoodLight", (0.14, 0.14, 1.0), (p.x, p.y, bz + 0.5))
    polyline(a, "WoodLight", [p + Vector((0, 0, 1.0)) for p in posts], 0.18, 0.14)
    polyline(a, "Gold", [p + Vector((0, 0, 1.1)) for p in posts], 0.08, 0.06)
    for s in (-1, 1):
        a.prism("Timber", arch_profile(0.65, 1.6, seg=6, z0=0.0), 0.12, (s * 1.75, by + 0.03, bz))
    # 4 automates sur le plateau tournant (groupe Automatons)
    a.group = "Automatons"
    a.cyl("Gold", 1.85, 0.12, (0, by + 0.6, bz), seg=16, caps=True)
    for i, (ang, kind) in enumerate(((150, "M"), (110, "F"), (70, "M"), (30, "F"))):
        t = tmp()
        dancer(t, kind)
        t_ = R(ang)
        p = Vector((1.35 * math.cos(t_), by + 0.6 + 1.35 * math.sin(t_), bz + 0.12))
        Mx = Matrix.Translation(p) @ Matrix.Rotation(t_ - math.pi / 2 + R(10 if i % 2 else -10), 4, "Z") @ Matrix.Scale(0.95, 4)
        merge(a, t, Mx)
    a.group = None
    # 2 lanternes dorees sur consoles de part et d'autre du cadran
    for s in (-1, 1):
        x = s * 3.75
        a.beam("Iron", (s * 3.2, 2.6, 12.0), (x, 2.6, 12.0), 0.1, 0.1)
        spiral_xz(a, "Iron", (s * 3.45, 11.75), 0.03, 0.2, R(0), 0.8, w=0.06, seg=6, y=2.6)
        brass_lantern(a, (x, 2.6, 10.65), s=0.95, body="Gold", glass="GoldLight")
    # toit en pavillon enneige, clocheton a cloche d'or (groupe Bell), fleche et boule d'or
    zb0 = 22.6
    a.cone("Roof", 5.3, zb0 - 17.0, (0, 0, 17.0), seg=4, twist=R(45), smooth=False, rtop=0.66)
    a.cone("Snow", 4.8, zb0 - 17.45, (0, 0, 17.45), seg=4, twist=R(45), smooth=False, rtop=0.68)
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("Timber", (0.26, 0.26, 2.4), (sx * 0.85, sy * 0.85, zb0 + 1.2))
    a.box("WoodLight", (2.2, 2.2, 0.2), (0, 0, zb0 + 0.1))
    a.cone("Roof", 1.75, 1.6, (0, 0, zb0 + 2.4), seg=4, twist=R(45), smooth=False)
    a.cone("Snow", 1.5, 1.45, (0, 0, zb0 + 2.55), seg=4, twist=R(45), smooth=False)
    a.group = "Bell"
    a.cyl("Gold", 0.55, 0.95, (0, 0, zb0 + 0.7), seg=10, r2=0.3)
    a.ico("Gold", 0.32, (0, 0, zb0 + 1.62), sub=1)
    a.group = None
    a.cyl("Gold", 0.06, 1.4, (0, 0, zb0 + 3.95), seg=6)
    a.ico("Gold", 0.32, (0, 0, zb0 + 4.3), sub=2)
    a.prism("Gold", star_profile(0.55, inner=0.45, n=4), 0.08, (0, 0, zb0 + 5.1))
    sh = center_xy(a)
    cols = [("Plinth", (0, 0, 0.83), (8.6, 8.6, 1.65)), ("Tower", (0, 0, 9.2), (6.4, 6.4, 15.1))]
    markers = {"Glint": ((0, cy + 0.4, cz + rd + 0.5), None), "HandsPivot": ((0, cy + 0.2, cz), (0, 1, 0)),
               "AutomatonPivot": ((0, by + 0.6, bz), (0, 1, 0)), "BellPivot": ((0, 0, zb0 + 1.85), (0, 1, 0)),
               "Gather": ((0, 9.0, 0.0), (0, -1, 0))}
    cols, markers = shifted(sh, cols, markers)
    return dict(cols=cols, markers=markers, sep_hosts={"Glint": "Glint"}, groups_doc=[
        "Tour d'horloge alpine : socle et fût de pierre (`Stone`), corps de planches (`WoodDark`) à poteaux d'angle "
        "(`Timber`), corniches (`WoodLight`), toit en pavillon enneigé (`Roof`, `Snow`), clocheton à **cloche d'or** (groupe "
        "`Bell`, repère `BellPivot` : elle bat à l'heure), flèche, boule et étoile d'or.",
        "**Cadran sans chiffres** (enduit `Plaster`, lunette et 12 repères d'or, **halo `GoldLight`**) ; aiguilles d'or "
        "dans le groupe `Hands` (repère `HandsPivot`, axe vers −Z Roblox) ; 2 lanternes dorées sur consoles de fer.",
        "**Balcon des automates** en demi-lune (garde-corps de bois liseré d'or, 2 portes en arc) : **4 automates de bois "
        "doré** (2 danseurs au chapeau, 2 danseuses en jupe) sur un plateau tournant (groupe `Automatons`, repère "
        "`AutomatonPivot`) : à chaque heure du jeu, le plateau tourne et les personnages dansent (code).",
        "Repères `Glint` (au-dessus du cadran, Part séparée `Glint`) et `Gather` (devant l'horloge, pour l'émote de "
        "rendez-vous). Collisions : socle et tour."])


# =========================================================================================================
# 9. Carrousel de chevaux de bois (Carousel, Legendaire, Monument ; 14 x 14) : 6 chevaux de bois dore montables, plancher,
#    colonne, poteaux d'or, chapiteau raye rouge et creme a ampoules dorees ; tout le haut tourne (groupe Rotor).
def horse(t):
    """Cheval de manege stylise (~4,8 studs du nez a la queue), regard vers +Y, centre du corps a l'origine."""
    G = "Gold"
    body = []
    for (y, rz, rx) in ((-1.45, 0.62, 0.5), (-1.1, 0.78, 0.6), (-0.4, 0.8, 0.62), (0.4, 0.8, 0.62), (1.05, 0.85, 0.6),
                        (1.45, 0.62, 0.48)):
        for k in range(8):
            th = 2 * math.pi * k / 8
            body.append((rx * math.cos(th), y, rz * math.sin(th) + (0.1 if y > 0.8 else 0.0)))
    t.hull(G, body, smooth=True)
    neck = []
    for (p, r) in (((0, 1.2, 0.35), 0.5), ((0, 1.65, 1.15), 0.4), ((0, 1.85, 1.75), 0.33)):
        for k in range(8):
            th = 2 * math.pi * k / 8
            neck.append((p[0] + r * 0.8 * math.cos(th), p[1] + r * 0.6 * math.sin(th), p[2] + r * 0.5 * math.sin(th)))
    t.hull(G, neck, smooth=True)
    head = []
    for (p, r) in (((0, 1.75, 2.05), 0.34), ((0, 2.35, 1.75), 0.26), ((0, 2.8, 1.45), 0.2)):
        for k in range(8):
            th = 2 * math.pi * k / 8
            head.append((p[0] + r * math.cos(th), p[1], p[2] + r * math.sin(th)))
    t.hull(G, head, smooth=True)
    for s in (-1, 1):
        t.cone(G, 0.12, 0.42, (s * 0.15, 1.72, 2.3), seg=4, rot=(R(-15), R(s * 12), 0))     # oreilles
    t.prism("Fabric", [(1.25, 0.75), (1.75, 1.5), (1.85, 2.25), (1.55, 2.0), (1.35, 1.35), (1.05, 0.85)], 0.18, (0, 0, 0),
            rot=(0, 0, R(90)))                                                              # criniere (rouge)
    legs = [((s * 0.38, 1.0, -0.35), (s * 0.38, 1.55, -0.85), (s * 0.38, 1.25, -1.35)) for s in (-1, 1)]
    legs += [((s * 0.38, -1.05, -0.35), (s * 0.38, -1.65, -0.95), (s * 0.38, -2.2, -1.25)) for s in (-1, 1)]
    for p0, p1, p2 in legs:
        taper(t, G, p0, p1, 0.2, 0.15, seg=5)
        taper(t, G, p1, p2, 0.14, 0.1, seg=5)
    t.prism(G, [(-1.4, 0.35), (-2.15, -0.05), (-2.5, -0.85), (-2.2, -0.7), (-1.6, -0.1)], 0.24, (0, 0, 0), rot=(0, 0, R(90)))  # queue
    t.ico("Fabric", 1.0, (0, -0.1, 0.72), scale=(0.68, 0.62, 0.2), sub=1)                 # selle rouge
    t.box("FabricCream", (1.5, 1.1, 0.08), (0, -0.1, 0.62))                                # tapis de selle


def b_carousel(a):
    R0 = 6.75
    a.cyl("Stone", R0, 0.55, (0, 0, 0), seg=24)
    a.cyl("Stone", R0 - 0.5, 0.3, (0, 0, 0.55), seg=24)
    V.drift(a, (-5.6, 4.6, 0), (1.3, 1.0, 0.45), key="Snow", sub=1)
    V.drift(a, (5.4, -4.9, 0), (1.4, 1.0, 0.45), key="Snow", sub=1)
    a.group = "Rotor"
    zd = 0.85
    a.cyl("WoodLight", R0 - 0.6, 0.3, (0, 0, zd), seg=24)                       # plancher
    a.cyl("Gold", R0 - 0.55, 0.14, (0, 0, zd + 0.08), seg=24, caps=False)
    a.cyl("WoodLight", 1.25, 10.0, (0, 0, zd + 0.3), seg=12)                    # colonne centrale
    for z in (zd + 0.5, zd + 5.2, zd + 9.9):
        a.cyl("Gold", 1.38, 0.3, (0, 0, z), seg=12)
    for k in range(6):
        t_ = math.pi * k / 3 + math.pi / 6
        a.box("GoldLight", (0.5, 0.1, 1.6), (1.27 * math.cos(t_), 1.27 * math.sin(t_), zd + 3.2), rot=(0, 0, t_ + math.pi / 2))
    zc = 11.3
    a.cyl("FabricCream", R0 - 0.1, 0.9, (0, 0, zc), seg=24, caps=False)        # frise
    a.cyl("Gold", R0, 0.16, (0, 0, zc + 0.9), seg=24, caps=False)
    a.cyl("Gold", R0, 0.16, (0, 0, zc), seg=24, caps=False)
    for k in range(24):                                                          # lambrequins festonnes (fermes)
        t0, t1 = 2 * math.pi * k / 24, 2 * math.pi * (k + 1) / 24
        key = "Fabric" if k % 2 else "FabricCream"
        p0 = Vector((R0 * math.cos(t0), R0 * math.sin(t0), zc + 0.05))
        p1 = Vector((R0 * math.cos(t1), R0 * math.sin(t1), zc + 0.05))
        tip = (p0 + p1) / 2 + Vector((0, 0, -0.8))
        nrm = ((p0 + p1) / 2).normalized() * 0.05
        a.hull(key, [tuple(q + n) for q in (p0, p1, tip) for n in (nrm, -nrm)])
    for k in range(18):                                                          # ampoules dorees sous la frise
        t_ = 2 * math.pi * (k + 0.5) / 18
        a.box("GoldLight", (0.22, 0.22, 0.22), ((R0 + 0.05) * math.cos(t_), (R0 + 0.05) * math.sin(t_), zc + 0.45),
              rot=(0, 0, t_))
    # toit conique a pans rayes, sous-face creme
    zr0, zr1 = zc + 0.9, zc + 5.0
    RR = R0 + 0.12
    a.cyl("FabricCream", RR, 0.08, (0, 0, zr0 - 0.04), seg=24)
    apex = Vector((0, 0, zr1))
    for k in range(12):                                                          # pans rayes (coins fermes)
        t0, t1 = 2 * math.pi * k / 12, 2 * math.pi * (k + 1) / 12
        key = "Fabric" if k % 2 == 0 else "FabricCream"
        p0 = Vector((RR * math.cos(t0), RR * math.sin(t0), zr0))
        p1 = Vector((RR * math.cos(t1), RR * math.sin(t1), zr0))
        pm = Vector(((RR + 0.06) * math.cos((t0 + t1) / 2), (RR + 0.06) * math.sin((t0 + t1) / 2), zr0 + 0.12))
        a.hull(key, [tuple(p0), tuple(pm), tuple(p1), tuple(apex), (0.0, 0.0, zr0)])
    a.cone("Snow", 3.0, 2.0, (0, 0, zr1 - 1.6), seg=12)
    a.cyl("Gold", 0.4, 0.5, (0, 0, zr1 + 0.1), seg=10)
    a.ico("Gold", 0.5, (0, 0, zr1 + 0.95), sub=2)
    a.cyl("Gold", 0.07, 1.6, (0, 0, zr1 + 1.3), seg=6)
    a.hull("Fabric", [(x_, y_, z_) for (x_, z_) in ((0.05, zr1 + 2.8), (0.05, zr1 + 2.05), (1.35, zr1 + 2.45)) for y_ in (-0.03, 0.03)])
    # 6 chevaux sur poteaux d'or, regard dans le sens de rotation (anti-horaire vu du dessus)
    rh, hs = 5.0, 0.88
    seats = {}
    for k in range(6):
        t_ = 2 * math.pi * k / 6 + math.pi / 2
        p = Vector((rh * math.cos(t_), rh * math.sin(t_), 0))
        hz = zd + 3.3 + (0.35 if k % 2 else -0.15)
        a.cyl("Gold", 0.13, zc - (zd + 0.3), (p.x, p.y, zd + 0.3), seg=6)
        a.ico("Gold", 0.24, (p.x, p.y, zc - 0.3), sub=1)
        t = tmp()
        horse(t)
        yaw = t_ + math.pi       # tangente : regard vers -t (rotation anti-horaire -> +90 deg)
        Mx = Matrix.Translation((p.x, p.y, hz)) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Scale(hs, 4)
        merge(a, t, Mx)
        fwd = Vector((-math.sin(yaw), math.cos(yaw), 0))
        seats[f"Seat_{k + 1}"] = (tuple(Vector((p.x, p.y, hz + 0.95 * hs))), tuple(fwd))
    a.group = None
    cols = [("Base", (0, 0, 0.575), (9.7, 9.7, 1.15)), ("Base45", (0, 0, 0.575), (9.7, 9.7, 1.15), R(45)),
            ("Column", (0, 0, 6.2), (2.6, 2.6, 10.1))]
    markers = dict(seats)
    markers["RotorPivot"] = ((0, 0, zd), (0, 1, 0))
    markers["Glint"] = ((0, 0, zr1 + 1.0), None)
    sh = center_xy(a)
    cols, markers = shifted(sh, cols, markers)
    return dict(cols=cols, markers=markers, sep_hosts={"Glint": "Glint"}, groups_doc=[
        "Carrousel de 13,7 studs de diamètre (tient dans la base 14 × 14) : socle de pierre (`Stone`, fixe) ; **tout le haut "
        "tourne** (groupe `Rotor`, repère `RotorPivot`) : plancher de bois, colonne centrale à bagues d'or et miroirs "
        "`GoldLight`, **6 chevaux de bois doré** (`Gold`, crinière et selle rouges `Fabric`, tapis crème) sur poteaux d'or, "
        "chapiteau à frise crème, lambrequins festonnés et toit conique **rayé rouge et crème**, **18 ampoules dorées** "
        "(`GoldLight`), boule, flèche et fanion au sommet.",
        "Repères `Seat_1` à `Seat_6` (sur la selle de chaque cheval, regard dans le sens de rotation) pour la capacité « on "
        "monte dessus » ; `Glint` (boule du sommet, Part séparée `Glint`). Collisions : socle (2 boîtes en octogone) et "
        "colonne ; les chevaux n'en ont pas (le code assoit les joueurs).",
        "Chevaux faits de volumes simples (enveloppes convexes, membres effilés) au galop de manège : silhouette lisible, "
        "**pas une sculpture fine** ; voir les limites."])


# =========================================================================================================
SPECS, ROLE = [], {}


def add(cid, fn, budget, rarity, cat, slot, role, prestige, name=None, file=None):
    name = name or f"MET_Collection_{cid}"

    def wrapped(a, *args):
        info = fn(a, *args) or {}
        attrs = dict(info.get("attrs", {}))
        attrs.update({"CollectionId": f'"{cid}"', "Rarity": f'"{rarity}"', "SlotType": f'"{slot}"'})
        info["attrs"] = attrs
        return info
    SPECS.append(dict(name=name, builder=wrapped, folder="Collection", budget=budget, file=file or cid.lower(), short=name))
    ROLE[name] = dict(cid=cid, rarity=rarity, cat=cat, slot=slot, role=role, prestige=prestige)


add("DeckchairPlaid", b_deckchair, 800, "Common", "Decor", "Deckchair", "transat au plaid (à adapter, Épique v5 → Commun)",
    "1/2/0/0/0/0 = 3")
add("RentalShutRed", b_rental_l1, 600, "Common", "Facade", "Facade", "location aux volets rouges, niveau 1 (à adapter)",
    "1/1/0/0/0/0 = 2", name="MET_Collection_RentalShutRed_L1", file="rentalshutred_l1")
add("RentalShutRed", b_rental_l2, 1200, "Common", "Facade", "Facade", "location aux volets rouges, niveau 2 (à adapter)",
    "1/1/0/0/0/0 = 2", name="MET_Collection_RentalShutRed_L2", file="rentalshutred_l2")
add("IglooLantern", b_igloo_lantern, 2000, "Epic", "Decor", "Igloo", "igloo aux lanternes (à adapter : coque creuse)",
    "3/3/2/0/0/0 = 8")
add("IglooForged", b_igloo_forged, 2000, "Epic", "Decor", "Igloo", "igloo à la porte forgée (à adapter : coque creuse)",
    "3/3/2/0/0/0 = 8")
add("BigFirLantern", b_bigfir_lantern, 2000, "Epic", "Decor", "BigFir", "grand sapin aux lanternes (à adapter)",
    "2/3/3/0/0/0 = 8")
add("LtdNoelSleigh", b_noel_sleigh, 4000, "Limited", "Monument", "Monument", "traîneau de la nuit de Noël (à modéliser)",
    "3/4/3/2/3/0 = 15")
add("StatueChamois", b_statue_chamois, 4000, "Legendary", "Monument", "Monument", "statue d'or du chamois (à modéliser)",
    "4/4/2/2/1/0 = 13")
add("ClockAutomaton", b_clock_automaton, 4000, "Legendary", "Monument", "Monument", "horloge aux automates (à modéliser)",
    "3/4/3/2/2/0 = 14")
add("Carousel", b_carousel, 4500, "Legendary", "Monument", "Monument", "carrousel de chevaux de bois (à modéliser)",
    "3/4/3/2/2/0 = 14")


def fit(size, slot):
    lim = SLOTS.get(slot)
    x, y, z = size
    if lim is None:
        return "habillage (emprise du bâtiment)", True
    L, P, H = lim
    ok = ((x <= L + 1e-6 and z <= P + 1e-6) or (x <= P + 1e-6 and z <= L + 1e-6)) and y <= H + 1e-6
    if slot == "Monument":
        return ("base 14 × 14 (emplacement 24 × 24), ≤ 40 de haut", ok)
    if slot == "Igloo":
        ok10 = x <= 10.05 and z <= 10.05
        return ("12 × 12 × 8 (igloo gratuit : 10 × 10)" + ("" if ok10 else " ; dépasse 10 × 10"), ok)
    return (f"{L} × {P} × {H}", ok)


# =========================================================================================================
def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
        for o in b["objs"]:
            k = o.name.rsplit("_", 1)[-1]
            if k in EMIT:
                o.data.materials[0] = V.simple_mat(f"M_{k}_emit", EMIT[k][0], 0.3, emit=EMIT[k][1])
            elif k == "Crystal":
                o.data.materials[0] = V.simple_mat("M_Crystal_prev", "BFE9FF", 0.05, alpha=0.75)
            elif k == "NightIron":
                o.data.materials[0] = V.simple_mat("M_NightIron_prev", "1E1E26", 0.25)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    sheet_built = [b for b in built if "RentalShutRed" not in b["spec"]["name"]]
    for b in built:
        if "RentalShutRed" in b["spec"]["name"]:
            for o in b["objs"]:
                o.hide_render = True
    t = S.render_tiles(sc, sheet_built, mdir, "col2_tmp", ref, res=(560, 430), samples=24)
    W_, H_ = S.save_grid(t, 4, os.path.join(mdir, "collection_lot2_sheet.png"))
    print(f"SHEET collection_lot2_sheet.png {W_}x{H_}", flush=True)
    for o in ref:
        o.hide_render = True
    by = {b["spec"]["name"]: b["objs"] for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    tiles = []

    def show(objs, on=True):
        for o in objs:
            o.hide_render = (not on) or o.name.split(".")[0].endswith("_Anchor")

    # 1-2. location niveau 1 et niveau 2 habillees
    for bk, name, mn, mx, lab, pp in (
            ("rental1", "MET_Collection_RentalShutRed_L1", (-12, -4, 0), (12, 16, 16), "RentalShutRed (Commun) sur la location niv. 1", (-9.5, 8.5)),
            ("rental2", "MET_Collection_RentalShutRed_L2", (-14, -4, 0), (14, 18, 19), "RentalShutRed (Commun) sur la location niv. 2", (11.5, 9.0))):
        base = S.import_fbx_piece(root, BASES[bk], prev)
        show(by[name])
        ppl = V.person(prev, *pp)
        tiles.append(C.shot(sc, mn, mx, os.path.join(mdir, f"col2_ctx_{bk}.png"), label=lab, res=(700, 560), samples=32,
                            direction=(-0.45, 1.0, 0.3), lens=40))
        for o in base + ppl:
            o.hide_render = True
        show(by[name], False)
    # 3. igloos : base, aux lanternes, a la porte forgee (vue de face : l'interieur se voit par la porte)
    junk = []
    base = S.import_fbx_piece(root, BASES["igloo"], prev)
    for o in base:
        o.location.x -= 13 * U
    junk += base
    junk += S.place_copy(by["MET_Collection_IglooLantern"], prev, (0, 0, 0), 0.0)
    junk += S.place_copy(by["MET_Collection_IglooForged"], prev, (13, 0, 0), 0.0)
    ppl = V.person(prev, 6.5, 4.0)
    tiles.append(C.shot(sc, (-18, -6, 0), (19, 7, 9), os.path.join(mdir, "col2_ctx_igloos.png"), res=(700, 560), samples=32,
                        direction=(0.25, 1.0, 0.32), lens=40, label="Igloo gratuit · IglooLantern · IglooForged (Épique)"))
    for o in junk + ppl:
        o.hide_render = True
    # 4. grands sapins : base, noeuds de laine (Rare, lot 1), lanternes (Epique)
    junk = []
    for rel, dx in ((BASES["fir"], -15), (BASES["firwool"], 0)):
        p = S.import_fbx_piece(root, rel, prev)
        for o in p:
            o.location.x += dx * U
        junk += p
    junk += S.place_copy(by["MET_Collection_BigFirLantern"], prev, (15, 0, 0), 0.0)
    ppl = V.person(prev, 8.0, 7.0)
    tiles.append(C.shot(sc, (-23, -8, 0), (23, 8, 29), os.path.join(mdir, "col2_ctx_firs.png"), res=(700, 560), samples=32,
                        direction=(0.15, 1.0, 0.25), lens=40, label="Grand sapin · BigFirWool (Rare) · BigFirLantern (Épique)"))
    for o in junk + ppl:
        o.hide_render = True
    # 5. monuments : sculpture de neige (base) puis les 4 monuments du lot, cote a cote, avatar
    junk = []
    p = S.import_fbx_piece(root, BASES["sculpture"], prev)
    for o in p:
        o.location.x -= 16 * U
    junk += p
    x = 0.0
    for nm in ("MET_Collection_LtdNoelSleigh", "MET_Collection_StatueChamois", "MET_Collection_ClockAutomaton",
               "MET_Collection_Carousel"):
        junk += S.place_copy(by[nm], prev, (x, 0, 0), 0.0)
        x += 16.0
    ppl = V.person(prev, -7.5, 8.0)
    tiles.append(C.shot(sc, (-24, -8, 0), (x - 8, 8, 30), os.path.join(mdir, "col2_ctx_monuments.png"), res=(700, 560),
                        samples=32, direction=(0.12, 1.0, 0.22), lens=40,
                        label="Sculpture de neige (base) · Sleigh · Chamois · Clock · Carousel"))
    for o in junk + ppl:
        o.hide_render = True
    # 6. gros plan : traineau de Noel (Limited) et transats (base, Commun lot 2, ancien Epique)
    junk = S.place_copy(by["MET_Collection_LtdNoelSleigh"], prev, (0, 0, 0), 0.0)
    ppl = V.person(prev, -4.8, 6.0)
    tiles.append(C.shot(sc, (-8, -8, 0), (8, 8, 11), os.path.join(mdir, "col2_ctx_sleigh.png"), res=(700, 560), samples=32,
                        direction=(0.8, 1.0, 0.45), lens=40, label="LtdNoelSleigh (Limited, Noël)"))
    for o in junk + ppl:
        o.hide_render = True
    junk = []
    for rel, dx in ((BASES["deckchair"], -4.0), (BASES["deck_epic"], 4.0)):
        p = S.import_fbx_piece(root, rel, prev)
        for o in p:
            o.location.x += dx * U
        junk += p
    junk += S.place_copy(by["MET_Collection_DeckchairPlaid"], prev, (0, 0, 0), 0.0)
    ppl = V.person(prev, 7.5, 0.0)
    tiles.append(C.shot(sc, (-6, -3, 0), (9, 3, 5), os.path.join(mdir, "col2_ctx_deckchairs.png"), res=(700, 560), samples=32,
                        direction=(0.6, 1.0, 0.5), lens=40, label="Transat de base · DeckchairPlaid (Commun) · ancien Épique"))
    for o in junk + ppl:
        o.hide_render = True
    S.save_grid(tiles, 2, os.path.join(mdir, "collection_lot2_contexte.png"))
    print("SHEET collection_lot2_contexte.png", flush=True)
    return [f"assets/models/{CAT}/collection_lot2_sheet.png", f"assets/models/{CAT}/collection_lot2_contexte.png"]


INTRO = ["Commande : Studio Director, 2026-12-09 (agent Art permanent, DEC-088) : lot 2 de la collection v6, dans l'ordre "
         "de l'audit `docs/reports/art-collection-v6-audit-2026-12-09.md` : les 5 décors « à adapter » (DeckchairPlaid, "
         "RentalShutRed, IglooLantern, IglooForged, BigFirLantern), puis **LtdNoelSleigh** (Limited de Noël, à livrer avant "
         "le 25 décembre) et les 3 monuments Légendaires (StatueChamois, ClockAutomaton, Carousel). Après eux, l'ordre de "
         "l'audit ne contient plus de décor Épique ou Légendaire (les suivants sont Mythiques, Divin et Limited du carnaval) : "
         "le lot s'arrête à **9 objets, 10 modèles** (RentalShutRed a un habillage par niveau de la location).",
         "",
         "Même contrat de pose que le lot 1 : un objet posé **remplace** la base sans coffre de son emplacement (même pivot, "
         "au sol, au centre de l'emprise ; façade vers −Z Roblox) ; RentalShutRed est un **habillage** posé au pivot du "
         "bâtiment (attribut `OverlayOf`). Chaque Model porte `CollectionId`, `Rarity` et `SlotType`. Les repères des "
         "capacités (places assises, apparition, rendez-vous) sont des **propositions** pour le Lead.",
         "",
         "**Nom et rangement** : `MET_Collection_<Id>` (et `MET_Collection_RentalShutRed_L1` / `_L2`) dans "
         "`ReplicatedStorage.MET_Assets.Collection`."]


def sections(models):
    rows = ["| Modèle | Id | Rareté | Emplacement | Size Studio X × Y × Z (studs) | Limite (L × P × H) | Tient | "
            "Triangles / budget | MeshParts | Prestige proposé (S/D/L/P/M/Son) |",
            "|---|---|---|---|---|---|---|---|---|---|"]
    for m in models:
        r = ROLE[m["name"]]
        x, y, z = m["rr"]["size_studio"]
        txt, ok = fit((x, y, z), r["slot"])
        print(f"FIT {m['name']} slot={r['slot']} size=({x}, {y}, {z}) ok={ok}", flush=True)
        rows.append(f"| `{m['name']}` | `{r['cid']}` | {r['rarity']} | `{r['slot']}` | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | "
                    f"{txt} | {'oui' if ok else '**NON**'} | {m['rr']['triangles']} / {m['budget']} | {len(m['rr']['parts'])} | "
                    f"{r['prestige']} |")
    tot = sum(m["rr"]["triangles"] for m in models)
    rows += ["", f"Total : **{tot} triangles** pour {len(models)} modèles, "
             f"{sum(len(m['rr']['parts']) for m in models)} MeshParts. Paliers (§55.2) : Commun 1 à 3, Épique 8 à 10, "
             "Légendaire 12 à 14, Limited ≥ 12 (D = 4, M ≥ 3). Notes proposées par l'Art, à revoir avec la planche.",
             "", "Budgets : décor ≤ 2 000 (§23) ; les **monuments** (emplacement 24 × 24 × 40, objets héros montables) sont "
             "budgétés comme un petit bâtiment du village PS5 (2 500 à 5 500, §23), avec 6 monuments au plus par plan "
             "(MODELES_STATION, annexe A)."]
    keys = ["Nouvelles clés (couleur et matière posées par la finition, table `EXTRA`) :", "",
            "| Clé | Couleur | Matière | Usage |", "|---|---|---|---|"]
    for k in ("PaintRed", "Fur", "FurBrown", "NightIron", "Iris", "Velvet", "GiftViolet", "GiftTeal", "Copper"):
        hx, mat, *_r, use = KEYS[k]
        keys.append(f"| `{k}` | #{hx} | {mat} | {use} |")
    keys += ["", "Reprises : `Brass`, `Gold`, `GoldLight`, `PlaidRed`, `PlaidGreen`, `Crystal`, `Ice`.",
             "", "La finition pose aussi **Reflectance 0,25** sur `NightIron` (Limited, §47.3) et **Transparency 0,25** sur "
             "`Crystal`. À vérifier en qualité basse dans Studio (§47.4 : rendu de `Foil` sombre).",
             "", "Aucune image à envoyer : le bois `WoodLight` / `WoodDark` et la pierre `Stone` reprennent les textures déjà "
             "envoyées (SurfaceAppearance de la finition)."]
    anim = ["Groupes animables (script client commun, §55.3 ; rien n'est codé) :", "",
            "| Modèle | Groupe | Mouvement proposé | Repère |", "|---|---|---|---|",
            "| `LtdNoelSleigh` | `Star` | rotation lente (1 tour en 8 s) | `StarPivot` |",
            "| `LtdNoelSleigh` | `Iris` | teinte Neon qui glisse (violet, sarcelle, vert, cuivre, 12 s) | — |",
            "| `LtdNoelSleigh` | `Bells` | grelots qui tintent et oscillent ± 6° à l'approche (I 1) | — |",
            "| `StatueChamois` | `Flame` | flamme qui vacille (Transparency 0 à 0,35) | — |",
            "| `ClockAutomaton` | `Hands` | aiguilles à l'heure du jeu (axe vers −Z Roblox) | `HandsPivot` |",
            "| `ClockAutomaton` | `Automatons` | à chaque heure du jeu : le plateau tourne d'un tour en 6 s | `AutomatonPivot` |",
            "| `ClockAutomaton` | `Bell` | la cloche bat ± 20° à l'heure | `BellPivot` |",
            "| `Carousel` | `Rotor` | rotation (1 tour en 12 s quand des joueurs sont assis, sinon lente) | `RotorPivot` |",
            "", "Les Épiques (igloos, grand sapin aux lanternes) ne bougent pas (§55.2 : M = 0)."]
    base = ["| Objet | Base remplacée ou habillée | Base relue (studs, X × Y × hauteur) |", "|---|---|---|"]
    for k, nm, cid in (("deckchair", "MET_Decor_Deckchair_A", "DeckchairPlaid"),
                       ("rental1", "MET_Building_Rental_L1_V3 (habillé)", "RentalShutRed_L1"),
                       ("rental2", "MET_Building_Rental_L2_V2 (habillé)", "RentalShutRed_L2"),
                       ("igloo", "MET_Decor_GardenIgloo_A", "IglooLantern, IglooForged"),
                       ("fir", "MET_Tree_Fir_L", "BigFirLantern"),
                       ("sculpture", "MET_Landmark_SnowSculpture_A", "LtdNoelSleigh, StatueChamois, ClockAutomaton, Carousel")):
        (a0, a1) = BOX[k]
        base.append(f"| `{cid}` | `{nm}` | {V.fr(a1[0] - a0[0])} × {V.fr(a1[1] - a0[1])} × {V.fr(a1[2] - a0[2])} |")
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Clés et matières", keys), ("Mouvements", anim),
            ("Bases remplacées ou habillées", base)]


LIMITS = ["Rien n'est importé ; aucune capture Studio (qualité haute et basse, éclairage Realistic, à faire à l'import, "
          "DEC-025). Statut : **exécuté localement** (généré, exporté, FBX relus).",
          "**Formes organiques** (chamois, chevaux, automates) : faites de volumes simples (ellipsoïdes, enveloppes "
          "convexes, membres effilés). La silhouette se lit de loin (cornes en crochet du chamois, galop de manège), mais ce "
          "**n'est pas une sculpture fine** : de près, le chamois et les chevaux restent stylisés et un peu raides. Si le "
          "créateur veut un vrai niveau « statue », il faut un sculpteur 3D (modèle fait à la main) ou une ressource libre de "
          "droits vérifiée ; l'Art ne le force pas.",
          "**Igloos** : la coque creuse (booléens exacts dans Blender) laisse entrer un avatar de 5 studs ; les places "
          "assises sont des repères (`Seat_*`) : le code doit créer les sièges. Ils dépassent l'igloo gratuit en hauteur "
          "(7,6 contre 5,9) mais tiennent dans l'emplacement 12 × 12 × 8 (au sol : 9,0 × 10,0 pour IglooLantern, 9,0 × 10,6 pour IglooForged à cause des vantaux ouverts, contre 7,7 × 10,1 pour l'igloo gratuit).",
          "**RentalShutRed** : les bâtiments de la location n'ont ni volets ni balcon ; l'habillage ajoute des volets ouverts "
          "et des jardinières (pas de balcon). Au niveau 1, les volets sont étroits (place limitée) ; les skis posés contre "
          "le mur passent devant. Les versions v1 (`MET_Building_Rental_L1`) n'ont pas d'habillage.",
          "**Limited** : le noir irisé repose sur `Foil` + Reflectance et sur le script de teinte du liseré (Lead) ; le rendu "
          "de `Foil` sombre en qualité basse est à vérifier (§47.4). Sans le script, le liseré reste violet #4B2A7A.",
          "Les mouvements (étoile, grelots, automates, aiguilles, cloche, carrousel, flammes) ne sont que des **groupes "
          "nommés** : aucun code ne les anime encore (Lead). Les capacités (abri, rendez-vous, apparition, montée à bord) "
          "sont décrites dans ECONOMIE_BOUTIQUE_V2 §17.4 et restent à coder.",
          "L'ancien transat Épique `MET_Decor_Deckchair_Plaid` (et sa V2) ne correspond plus à la v6 (Commun) : ne pas "
          "l'envoyer."]


models = V.run_pipeline(root, "model_collection_lot2.py", "collection_lot2", "Collection v6, lot 2 (Commun, Épique, Légendaire, Limited)",
                        SPECS, render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                        finish_title="collection v6, lot 2", category=CAT, fiche_prefix="import", finish_prefix="finish")
print(f"COL2_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)

# Finition : Reflectance des pieces Limited (absent du generateur commun) : table REFLECT inseree dans le script genere
fin = os.path.join(root, "tools", "blender", "finish_collection_lot2_studio.luau")
with open(fin, encoding="utf-8") as f:
    src = f.read()
anchor1 = "\ntype Box = {"
anchor2 = "\t\t\tlocal tr = spec.transp[key]"
assert anchor1 in src and anchor2 in src, "points d'insertion de la finition introuvables"
refl = ("-- Reflectance (Limited, Art Bible §47.3 : fer noirci irisé ; à vérifier en qualité basse)\n"
        "local REFLECT: { [string]: number } = {\n" + "".join(f"\t{k} = {v},\n" for k, v in REFLECT.items()) + "}\n")
src = src.replace(anchor1, "\n" + refl + anchor1, 1)
src = src.replace(anchor2, "\t\t\tlocal refl = REFLECT[key]\n\t\t\tif refl then\n\t\t\t\tpart.Reflectance = refl\n\t\t\tend\n" + anchor2, 1)
with open(fin, "w", encoding="utf-8", newline="\n") as f:
    f.write(src)
print("FINISH_PATCHED reflectance", flush=True)

d = dict(title="Collection v6, lot 2 : 9 objets (Commun, Épique, Légendaire, Limited), 10 modèles",
         script="model_collection_lot2.py", blend=f"assets/blender/{CAT}/collection_lot2.blend", models=models,
         renders=[f"assets/models/{CAT}/collection_lot2_sheet.png", f"assets/models/{CAT}/collection_lot2_contexte.png"]
         if DO_RENDER else [], finish="finish_collection_lot2_studio.luau", intro=INTRO, sections=sections(models),
         limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-collection-lot2-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
