# model_companions.py : COMPAGNONS (animaux qui suivent le joueur), lot B de l'echelle des objets de coffre (DEC-097 points
# 15 et 20, liste validee par le createur le 2026-12-09 a 12:02 UTC).
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main, rien telecharge.
# Usage : blender --background --factory-startup --python tools/blender/model_companions.py -- <racine> [--no-render] [--only fox,owl]
#
# 7 compagnons, un par rarete (Commun : 2 au choix) : lagopede et hermine (Commun), marmotte (Rare), chouette (Epique),
# renard (Legendaire), chamois de braise (Mythique), esprit de l'aurore = loup translucide (Divine).
# Methode = celle des animaux de decor (model_animals.py, Art Bible §57) : lofts d'anneaux, UNE MeshPart skinnee par animal
# avec une image de couleur 512 x 512 peinte par le script, squelette simple, animations par images cles, une par FBX.
# Les fonctions de model_animals.py sont importees (son bloc principal est garde par __main__ : rien n'est relance ni
# reecrit). Chouette et chamois reprennent sa geometrie (mise a la taille compagnon) ; marmotte et renard en reprennent
# les couleurs, mais sont remodeles A QUATRE PATTES pour marcher et courir (la marmotte de decor est dressee, le renard assis).
# Lecons de la skill import-blender-roblox §2 bis appliquees : tete vers +Y Blender ; a l'import du 2026-12-09 les 7
# compagnons sont arrives tete vers +Z (et non -Z comme les animaux de decor) : le script de finition MESURE le sens sur un
# os de repere et fait le demi-tour lui-meme si besoin (rig_finish.py, cause probable notee la-bas) ; une VRAIE piece fixe (`_Anchor`, boite invisible au sol, non skinnee) dans chaque FBX, pour que le 3D Importer cree la
# RootPart du squelette meme sans socle (le renard de decor, seul sans socle, etait arrive sans RootPart et couche).
# Taille compagnon : a cote d'un avatar de 5 studs, sans le gener (1,2 a 2,8 studs de haut), sans socle.
# Budgets (PS5) : <= 2 500 triangles et <= 6 MeshParts par compagnon.
# Sorties : assets/blender/companions/companions.blend ; assets/models/companions/<cle>.fbx et anim_<cle>_<action>.fbx ;
#   assets/textures/companions/MET_Companion_<Nom>_Color.png ; planches companions_sheet.png, companions_closeups.png,
#   companions_poses.png ; tools/blender/finish_companions_studio.luau ; docs/reports/import-compagnons-<date>.md
import bpy, bmesh, sys, os, math, json, datetime
import numpy as np
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
import village_kit as V
import kit_sheet as S
import tex_tools as T
import chalet_kit as C
import rig_finish as RF
import model_animals as A
from model_animals import Part, tube, loft_rings, eye_part, fur, mix, smooth, side_elev, spots, fbm3, hexf

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
ONLY = set(argv[argv.index("--only") + 1].split(",")) if "--only" in argv else None
U = V.U
FPS = 30
TODAY = datetime.date.today().isoformat()
MDIR = os.path.join(root, "assets", "models", "companions")
TDIR = os.path.join(root, "assets", "textures", "companions")
BDIR = os.path.join(root, "assets", "blender", "companions")
for d in (MDIR, TDIR, BDIR):
    os.makedirs(d, exist_ok=True)
R = math.radians

# Cles des pieces d'accessoire (une MeshPart par cle ; couleur et matiere posees par la finition, table EXTRA)
KEYS = {
    "Iron": ("2A2D33", "Metal", 0.45, 1.0, False, "fer forge : lanterne de la chouette"),
    "Light": ("FFB65C", "Neon", 0.30, 0.0, False, "coeur ambre de la lanterne (Neon, aucune PointLight)"),
    "Gold": ("E2B03C", "Metal", 0.30, 1.0, False, "or : collier et medaille du renard"),
    "GoldLight": ("FFD27A", "Neon", 0.30, 0.0, False, "etoile lumineuse de la medaille du renard"),
    "Ember": ("E8343F", "Neon", 0.30, 0.0, False, "braise Mythique : cornes et criniere du chamois"),
    "Aurora": ("59E8B5", "Neon", 0.30, 0.0, False, "lisere de l'aurore (couleur animee par le code, 7 cles §47.2)"),
    "Anchor": ("F4F7FB", "SmoothPlastic", 0.90, 0.0, False, "piece fixe invisible : RootPart du squelette (§2 bis)"),
}
for _k, _v in KEYS.items():
    K.PALETTE.setdefault(_k, _v)


# =========================================================================================================
# Mammiferes a quatre pattes (hermine, marmotte, renard, loup) : generateur parametrique, metres, taille compagnon
def mammal(P):
    L, hb = P["L"], P["hb"]
    hh = P.get("hh", hb)
    g, dt, db = P["girth"], P["dtop"], P["dbot"]
    arch, chest = P.get("arch", 0.0), P.get("chest", 1.0)

    def env(t):
        return max(0.3, math.sin(math.pi * (0.06 + 0.88 * t))) ** 0.5

    def rt_(t):
        return dt * env(t)

    def zc(t):
        return hh + (hb - hh) * t + arch * math.sin(math.pi * t) - rt_(t)

    rings = []
    for k in range(9):
        t = k / 8
        e = env(t)
        y = -L / 2 + L * t
        ra = g * e * (0.92 + 0.14 * t * chest)
        rb = db * e * (0.85 + 0.3 * t * chest)
        rings.append(((0, y, zc(t)), ra, rt_(t), rb))
    rings = [((0, -L / 2 - 0.02, zc(0) + 0.005), g * 0.35, dt * 0.35, db * 0.35)] + rings + \
            [((0, L / 2 + 0.015, zc(1) + 0.01), g * 0.45, dt * 0.45, db * 0.45)]
    parts = [Part("torso", rings, n=14, bones=["Hips", "Spine", "Neck"])]
    # cou et tete
    nu, NL, nr = R(P["neck_up"]), P["neck_len"], P["neck_r"]
    n0 = Vector((0, L / 2 * 0.72, zc(0.9) + rt_(0.9) * 0.15))
    dn = Vector((0, math.cos(nu), math.sin(nu)))
    n1 = n0 + dn * NL
    parts.append(tube("neck", [n0, n0 + dn * NL * 0.5, n1], [nr, nr * 0.88, nr * 0.78], n=10, count=5, cap0=False,
                      bones=["Spine", "Neck", "Head"]))
    sr, ML, mr, hp = P["skull"], P["muzzle_len"], P["muzzle_r"], R(P["head_pitch"])
    hd = Vector((0, math.cos(hp), -math.sin(hp)))
    hc = n1 + Vector((0, sr * 0.25, sr * 0.3))
    prof = [(-0.95 * sr, 0.3 * sr, 0.3 * sr, 0.3 * sr), (-0.6 * sr, 0.85 * sr, 0.85 * sr, 0.8 * sr), (0.0, sr, 0.95 * sr, 0.9 * sr),
            (0.55 * sr, 0.85 * sr, 0.72 * sr, 0.8 * sr), (sr + 0.15 * ML, mr * 1.25, mr * 1.05, mr * 1.1),
            (sr + 0.55 * ML, mr, mr * 0.85, mr), (sr + 0.9 * ML, mr * 0.7, mr * 0.6, mr * 0.7), (sr + ML, mr * 0.25, mr * 0.25, mr * 0.25)]
    parts.append(Part("head", [(hc + hd * s, ra, rt, rb) for s, ra, rt, rb in prof], n=12, rigid="Head"))
    tip = hc + hd * (sr + ML)
    eh, ew = P["ear_h"], P["ear_w"]
    ears = {}
    for sx, side in ((-1, "L"), (1, "R")):
        base = hc + Vector((sx * P["ear_spread"] * sr, -0.15 * sr, 0.72 * sr))
        top = base + Vector((sx * eh * P.get("ear_out", 0.25), -0.05 * eh, eh))
        e = tube(f"ear{side}", [base, base.lerp(top, 0.35), base.lerp(top, 0.7), top], [ew, ew * 1.05, ew * 0.6, 0.002], n=6,
                 count=5, ref=(0, 1, 0), rigid=f"Ear.{side}", kind="ear")
        e.rings = [(c, ra * P.get("ear_thin", 0.35), rt, rb) for c, ra, rt, rb in e.rings]
        e.frames()
        parts.append(e)
        ears[side] = (base, top)
        parts.append(eye_part(f"eye{side}", hc + Vector((sx * 0.66 * sr, 0.58 * sr, 0.22 * sr)), (sx * 0.8, 0.55, 0.15),
                              0.16 * sr, "Head"))
    # pattes
    lr, knee = P["leg_r"], P["knee"] * hb
    yf, xf = L / 2 * 0.62, g * 0.55
    yb, xb = -L / 2 * 0.62, g * 0.6
    hzF, hzB = zc(0.85) + rt_(0.85) * 0.2, zc(0.15) + rt_(0.15) * 0.1
    legs = {}
    for sx, side in ((-1, "L"), (1, "R")):
        F = [(sx * xf, yf, hzF), (sx * xf, yf - 0.01 * hb, hzF - 0.35 * hb), (sx * xf, yf + 0.01 * hb, knee),
             (sx * xf, yf + 0.03 * hb, 0.2 * knee), (sx * xf, yf + 0.05 * hb, lr * 0.42)]
        B = [(sx * xb, yb, hzB), (sx * xb, yb + 0.12 * hb, hzB - 0.35 * hb), (sx * xb, yb - 0.08 * hb, knee + 0.08 * hb),
             (sx * xb, yb - 0.02 * hb, 0.2 * knee), (sx * xb, yb, lr * 0.42)]
        for fb, pts, rr, up in (("F", F, [1, 0.8, 0.48, 0.38, 0.4], "Spine"), ("B", B, [1.45, 1.15, 0.5, 0.38, 0.4], "Hips")):
            parts.append(tube(f"leg{fb}{side}", pts, [lr * r for r in rr], n=8, count=7, cap0=False,
                              bones=[up, f"Leg{fb}1.{side}", f"Leg{fb}2.{side}"], kind=f"leg{fb}"))
            fx, fy = pts[-1][0], pts[-1][1]
            pr = lr * 0.45
            parts.append(Part(f"paw{fb}{side}", loft_rings([Vector((fx, fy - 0.3 * lr, pr)), Vector((fx, fy + 0.6 * lr, pr * 0.95)),
                                                            Vector((fx, fy + 1.3 * lr, pr * 0.5))], [pr, pr * 1.02, pr * 0.45]),
                              n=8, rigid=f"Leg{fb}2.{side}", kind="paw"))
            legs[fb + side] = pts
    # queue
    tb = Vector((0, -L / 2 * 0.92, zc(0.05) + rt_(0.05) * 0.4))
    tp = [tb + Vector(o) for o in P["tail"]]
    parts.append(tube("tail", tp, P["tail_r"], n=10, count=max(6, 2 * len(tp)), cap0=False, bones=["Hips", "Tail1", "Tail2"]))
    mid = tp[len(tp) // 2]
    bones = [("Root", (0, 0, 0), (0, 0.1, 0), None),
             ("Hips", (0, yb - 0.02, zc(0.15) + 0.02), (0, 0.0, zc(0.5)), "Root"),
             ("Spine", (0, 0.0, zc(0.5)), (0, yf + 0.03, zc(0.85) + 0.03), "Hips"),
             ("Neck", tuple(n0), tuple(n1), "Spine"),
             ("Head", tuple(n1), tuple(tip), "Neck"),
             ("Tail1", tuple(tb), tuple(mid), "Hips"),
             ("Tail2", tuple(mid), tuple(tp[-1]), "Tail1")]
    for side in ("L", "R"):
        b, t = ears[side]
        bones.append((f"Ear.{side}", tuple(b), tuple(t), "Head"))
        for fb, up in (("F", "Spine"), ("B", "Hips")):
            pts = legs[fb + side]
            bones.append((f"Leg{fb}1.{side}", pts[0], pts[2], up))
            bones.append((f"Leg{fb}2.{side}", pts[2], (pts[4][0], pts[4][1], 0.0), f"Leg{fb}1.{side}"))
    return dict(parts=parts, bones=bones, hc=hc, tip=tip, n0=n0, n1=n1, hb=hb, zc=zc, L=L)


# =========================================================================================================
# Accessoires : pieces separees, rigides sur un os (une MeshPart par cle)
class Acc:
    def __init__(self):
        self.items = []          # (cle, bmesh, os)

    def add(self, key, bm, bone):
        self.items.append((key, bm, bone))


def bm_ring(c, r_major, r_minor, axis=(0, 0, 1), seg=14, segm=5, sx=1.0):
    bm = bmesh.new()
    ax = Vector(axis).normalized()
    q = ax.to_track_quat("Z", "Y")
    M = q.to_matrix()
    rows = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        cc = Vector((r_major * math.cos(a) * sx, r_major * math.sin(a), 0))
        rr = []
        for j in range(segm):
            b = 2 * math.pi * j / segm
            d = Vector((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b)))
            rr.append(bm.verts.new(Vector(c) + M @ (cc + d * r_minor)))
        rows.append(rr)
    for i in range(seg):
        for j in range(segm):
            bm.faces.new((rows[i][j], rows[(i + 1) % seg][j], rows[(i + 1) % seg][(j + 1) % segm], rows[i][(j + 1) % segm]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def bm_add(bm, fn):
    tmp = fn()
    me = bpy.data.meshes.new("tmp")
    tmp.to_mesh(me)
    tmp.free()
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)
    return bm


def bm_cyl(c, r, h, seg=8, axis=(0, 0, 1), r2=None):
    bm = bmesh.new()
    q = Vector(axis).normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()
    M = Matrix.Translation(Vector(c)) @ q @ Matrix.Translation((0, 0, h / 2))
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=h, matrix=M)
    return bm


def bm_star(c, r_out, r_in, th, n=5, normal=(0, 1, 0)):
    bm = bmesh.new()
    q = Vector(normal).normalized().to_track_quat("Z", "Y").to_matrix()
    top, bot = [], []
    for k in range(2 * n):
        a = math.pi / 2 + math.pi * k / n
        r = r_out if k % 2 == 0 else r_in
        p = Vector((r * math.cos(a), r * math.sin(a), 0))
        top.append(bm.verts.new(Vector(c) + q @ (p + Vector((0, 0, th / 2)))))
        bot.append(bm.verts.new(Vector(c) + q @ (p - Vector((0, 0, th / 2)))))
    ct = bm.verts.new(Vector(c) + q @ Vector((0, 0, th / 2 + th * 0.6)))
    cb = bm.verts.new(Vector(c) + q @ Vector((0, 0, -th / 2 - th * 0.6)))
    m = 2 * n
    for k in range(m):
        j = (k + 1) % m
        bm.faces.new((top[k], top[j], ct))
        bm.faces.new((bot[j], bot[k], cb))
        bm.faces.new((top[k], bot[k], bot[j], top[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def merge_bms(bms):
    out = bmesh.new()
    for b in bms:
        me = bpy.data.meshes.new("tmp")
        b.to_mesh(me)
        b.free()
        out.from_mesh(me)
        bpy.data.meshes.remove(me)
    return out


# =========================================================================================================
# Les compagnons. Chaque fonction renvoie dict(parts, bones, painter, acc, markers, real, kind, extra_parts)
def ptarmigan():
    """Lagopede alpin en plumage d'hiver : tout blanc, rectrices noires, caroncule rouge, trait noir du bec a l'oeil."""
    S_ = 1.35
    parts = []
    body = [((0, -0.13, 0.12), 0.02, 0.02, 0.02), ((0, -0.10, 0.125), 0.055, 0.05, 0.05), ((0, -0.05, 0.13), 0.07, 0.066, 0.07),
            ((0, 0.01, 0.135), 0.072, 0.068, 0.075), ((0, 0.06, 0.15), 0.064, 0.06, 0.065), ((0, 0.09, 0.172), 0.045, 0.045, 0.045),
            ((0, 0.105, 0.195), 0.03, 0.03, 0.03)]
    parts.append(Part("body", body, n=12, bones=["Body", "Head"], kind="body"))
    head = [((0, 0.075, 0.215), 0.022, 0.022, 0.022), ((0, 0.095, 0.225), 0.034, 0.033, 0.03), ((0, 0.12, 0.23), 0.033, 0.03, 0.03),
            ((0, 0.14, 0.226), 0.022, 0.02, 0.022), ((0, 0.15, 0.222), 0.01, 0.01, 0.01)]
    parts.append(Part("head", head, n=10, rigid="Head", kind="head"))
    parts.append(Part("beak", loft_rings([Vector((0, 0.147, 0.221)), Vector((0, 0.158, 0.217)), Vector((0, 0.166, 0.211))],
                                         [0.009, 0.006, 0.001]), n=6, cap0=False, rigid="Head", kind="beak"))
    parts.append(Part("tail", [((0, -0.11, 0.13), 0.032, 0.006, 0.006), ((0, -0.17, 0.12), 0.05, 0.005, 0.005),
                               ((0, -0.215, 0.112), 0.054, 0.004, 0.004)], n=6, rigid="Tail", kind="tail"))
    for sx, side in ((-1, "L"), (1, "R")):
        parts.append(eye_part(f"eye{side}", (sx * 0.028, 0.128, 0.233), (sx * 0.85, 0.4, 0.2), 0.0065, "Head", kind="beye", n=6))
        parts.append(tube(f"comb{side}", [(sx * 0.024, 0.114, 0.246), (sx * 0.027, 0.128, 0.251), (sx * 0.024, 0.14, 0.246)],
                          [0.003, 0.0045, 0.003], n=5, count=4, rigid="Head", kind="comb"))
        wing = [((sx * 0.06, 0.065, 0.168), 0.008, 0.02, 0.02), ((sx * 0.069, 0.01, 0.14), 0.011, 0.04, 0.04),
                ((sx * 0.066, -0.05, 0.11), 0.01, 0.038, 0.038), ((sx * 0.055, -0.10, 0.09), 0.006, 0.02, 0.02),
                ((sx * 0.045, -0.125, 0.085), 0.002, 0.004, 0.004)]
        parts.append(Part(f"wing{side}", wing, n=6, ref=(1, 0, 0), rigid=f"Wing.{side}", kind="wing"))
        parts.append(tube(f"leg{side}", [(sx * 0.035, -0.005, 0.10), (sx * 0.036, 0.005, 0.05), (sx * 0.037, 0.012, 0.012)],
                          [0.022, 0.018, 0.014], n=7, count=4, cap0=False, bones=["Body", f"Leg.{side}"], kind="leg"))
        for k, a in enumerate((-25, 0, 25)):
            d = Vector((math.sin(R(a)), math.cos(R(a)), 0))
            b = Vector((sx * 0.037, 0.015, 0.008))
            parts.append(Part(f"toe{side}{k}", loft_rings([b, b + d * 0.02, b + d * 0.034 + Vector((0, 0, -0.003))],
                                                          [0.006, 0.005, 0.002]), n=4, cap0=False, rigid=f"Leg.{side}", kind="toe"))
    bones = [("Root", (0, 0, 0), (0, 0.05, 0), None), ("Body", (0, -0.06, 0.12), (0, 0.07, 0.17), "Root"),
             ("Head", (0, 0.07, 0.2), (0, 0.15, 0.222), "Body"), ("Tail", (0, -0.11, 0.13), (0, -0.215, 0.112), "Body")]
    for sx, side in ((-1, "L"), (1, "R")):
        bones += [(f"Wing.{side}", (sx * 0.06, 0.065, 0.168), (sx * 0.05, -0.12, 0.086), "Body"),
                  (f"Leg.{side}", (sx * 0.035, -0.005, 0.10), (sx * 0.037, 0.012, 0.0), "Body")]

    def painter(p, P, Nn, s, t):
        k = p.kind
        flat = lambda h: np.broadcast_to(hexf(h), P.shape).astype(np.float32).copy()
        white = fur(P, "F4F3EE", 0.03, 71, 260)
        if k in ("body", "wing", "leg", "toe"):
            c = mix(white, smooth(-0.3, -0.9, Nn[..., 2]) * 0.25, "E3E6EA")
            if k == "toe":
                return flat("2A2622")
            return c
        if k == "head":
            e, sa = side_elev(s)
            lore = (np.abs(e - 5) < 14) * smooth(0.55, 0.7, t)
            return mix(white, lore, "1A1A1A")                                                 # trait noir bec -> oeil
        if k == "tail":
            return mix(white, smooth(0.25, 0.45, t), "151515")                                 # rectrices noires
        if k == "beak":
            return flat("1C1A18")
        if k == "comb":
            return flat("D8323A")
        if k == "beye":
            return mix(flat("120E0B"), smooth(0.8, 0.9, t), "030303")
        return white
    return dict(parts=parts, bones=bones, painter=painter, acc=None, scale=S_, kind="bird",
                markers={"HeadPoint": (0, 0.12, 0.23)}, real="lagopède alpin en plumage d'hiver : 0,36 m (×1,35)",
                carry=(0, 0.17, 0.215))


def ermine():
    P = dict(L=0.34, hb=0.15, hh=0.165, arch=0.04, girth=0.055, dtop=0.05, dbot=0.05, chest=0.9, neck_up=35, neck_len=0.085,
             neck_r=0.043, skull=0.043, muzzle_len=0.032, muzzle_r=0.022, head_pitch=8, ear_h=0.022, ear_w=0.017,
             ear_spread=0.72, ear_out=0.55, ear_thin=0.5, leg_r=0.024, knee=0.45,
             tail=[(0, 0, 0), (0, -0.06, -0.008), (0, -0.12, -0.004), (0, -0.175, 0.008), (0, -0.20, 0.014)],
             tail_r=[0.022, 0.019, 0.02, 0.018, 0.006])
    m = mammal(P)

    def painter(p, P_, Nn, s, t):
        k = p.kind
        flat = lambda h: np.broadcast_to(hexf(h), P_.shape).astype(np.float32).copy()
        c = fur(P_, "F3F1EA", 0.04, 81, 140)
        if k in ("torso", "neck", "legF", "legB", "paw"):
            return mix(c, smooth(-0.4, -0.9, Nn[..., 2]) * 0.5, "EFE5C9")                     # ventre creme
        if k == "tail":
            return mix(c, smooth(0.66, 0.74, t), "141210")                                     # bout de queue noir
        if k == "head":
            return mix(c, smooth(0.93, 0.98, t), "1E1716")                                     # truffe
        if k == "ear":
            return mix(c, (np.abs(np.cos(2 * math.pi * s)) < 0.5) * 0.5, "EAD9C9")
        if k == "eye":
            return mix(flat("0D0A09"), smooth(0.8, 0.9, t), "020202")
        return c
    m.update(painter=painter, acc=None, scale=1.0, kind="quad", markers={"HeadPoint": tuple(m["hc"])},
             real="hermine en pelage d'hiver : blanche, bout de queue noir (0,55 m avec la queue, ×1,8)", carry=tuple(m["tip"]))
    return m


def marmot_c():
    P = dict(L=0.40, hb=0.215, hh=0.245, arch=0.03, girth=0.12, dtop=0.10, dbot=0.10, chest=0.9, neck_up=22, neck_len=0.05,
             neck_r=0.082, skull=0.075, muzzle_len=0.036, muzzle_r=0.045, head_pitch=6, ear_h=0.02, ear_w=0.022,
             ear_spread=0.72, ear_out=0.6, ear_thin=0.5, leg_r=0.036, knee=0.45,
             tail=[(0, 0, 0), (0, -0.07, -0.025), (0, -0.14, -0.04), (0, -0.19, -0.035)], tail_r=[0.036, 0.031, 0.028, 0.014])
    m = mammal(P)
    # Rare : echarpe tricotee rouge (accessoire textile, Art Bible §55.2), peinte dans l'atlas, nouee, 2 pans
    n0, n1 = m["n0"], m["n1"]
    c = n0.lerp(n1, 0.45)
    ring = []
    for k in range(10):
        a = 2 * math.pi * k / 9
        ring.append(c + Vector((0.1 * math.cos(a), 0.083 * math.sin(a) * 0.6, 0.083 * math.sin(a) * 0.8 + 0.01)))
    m["parts"].append(tube("scarf", ring, [0.026] * 10, n=7, count=12, ref=(0, 0, 1), bones=["Spine", "Neck"], kind="scarf"))
    knot = c + Vector((0.06, 0.075, -0.02))
    m["parts"].append(tube("scarfend1", [knot, knot + Vector((0.02, 0.03, -0.06)), knot + Vector((0.03, 0.04, -0.12))],
                           [0.022, 0.024, 0.026], n=6, count=5, bones=["Spine", "Neck"], kind="scarf"))
    m["parts"].append(tube("scarfend2", [knot, knot + Vector((0.05, 0.0, -0.05)), knot + Vector((0.075, -0.02, -0.1))],
                           [0.022, 0.024, 0.026], n=6, count=5, bones=["Spine", "Neck"], kind="scarf"))

    def painter(p, P_, Nn, s, t):
        k = p.kind
        flat = lambda h: np.broadcast_to(hexf(h), P_.shape).astype(np.float32).copy()
        base = fur(P_, "93704A", 0.1, 91, 70)
        if k == "scarf":
            c = flat("C62F35") * (0.92 + 0.08 * np.sin(s * 2 * math.pi * 14))[..., None]       # cotes du tricot
            stripe = (np.sin(t * 2 * math.pi * (6 if p.name == "scarf" else 3)) > 0.55)
            return mix(c, stripe * 0.9, "EDE3CF")
        if k in ("torso", "neck"):
            c = mix(base, smooth(-0.3, -0.85, Nn[..., 2]) * 0.7, "B5976E")
            return mix(c, smooth(0.4, 0.9, Nn[..., 2]) * 0.35, "6E5236")
        if k == "head":
            c = mix(base, smooth(0.4, 0.8, Nn[..., 2]) * smooth(0.6, 0.25, t), "4E3A28")
            c = mix(c, smooth(0.6, 0.8, t) * smooth(0.3, -0.5, Nn[..., 2]) * 0.8, "BFA889")
            return mix(c, smooth(0.95, 0.99, t), "2A2019")
        if k in ("legF", "legB", "paw"):
            return mix(base, smooth(0.5, 0.95, t), "3A2B1E")
        if k == "tail":
            return mix(fur(P_, "6E5236", 0.1, 92), smooth(0.55, 0.85, t), "2A1F17")
        if k == "ear":
            return fur(P_, "6E5236", 0.08, 93)
        if k == "eye":
            return mix(flat("140F0B"), smooth(0.8, 0.9, t), "050404")
        return base
    m.update(painter=painter, acc=None, scale=1.0, kind="quad", markers={"HeadPoint": tuple(m["hc"])},
             real="marmotte des Alpes à quatre pattes, écharpe tricotée rouge (0,75 m avec la queue, ×1,3)", carry=tuple(m["tip"]))
    return m


def fox_c():
    P = dict(L=0.50, hb=0.34, hh=0.33, arch=0.01, girth=0.085, dtop=0.08, dbot=0.095, chest=1.2, neck_up=50, neck_len=0.13,
             neck_r=0.06, skull=0.06, muzzle_len=0.10, muzzle_r=0.026, head_pitch=12, ear_h=0.075, ear_w=0.03,
             ear_spread=0.55, ear_out=0.22, ear_thin=0.3, leg_r=0.03, knee=0.42,
             tail=[(0, 0, 0), (0, -0.12, -0.05), (0, -0.26, -0.09), (0, -0.38, -0.10), (0, -0.45, -0.08)],
             tail_r=[0.035, 0.06, 0.068, 0.052, 0.018])
    m = mammal(P)
    # Legendaire : collier d'or et medaille a etoile lumineuse (os `Medal`, qui se balance : M = 1)
    n0, n1 = m["n0"], m["n1"]
    cc = n0.lerp(n1, 0.55)
    dn = (n1 - n0).normalized()
    acc = Acc()
    acc.add("Gold", bm_ring(cc, 0.064, 0.011, axis=tuple(dn), seg=14, segm=5), "Neck")
    med = cc + Vector((0, 0.055, -0.07))
    gold = bmesh.new()
    bm_add(gold, lambda: bm_cyl(med + Vector((0, -0.006, 0)), 0.034, 0.012, seg=12, axis=(0, 1, 0)))
    bm_add(gold, lambda: bm_cyl(cc + Vector((0, 0.05, -0.03)), 0.008, 0.04, seg=5, axis=(0, 0.2, -1)))
    acc.add("Gold", gold, "Medal")
    acc.add("GoldLight", bm_star(med + Vector((0, 0.006, 0)), 0.03, 0.013, 0.008, n=5, normal=(0, 1, 0)), "Medal")
    m["bones"].append(("Medal", tuple(cc + Vector((0, 0.04, -0.02))), tuple(med), "Neck"))

    def painter(p, P_, Nn, s, t):
        k = p.kind
        flat = lambda h: np.broadcast_to(hexf(h), P_.shape).astype(np.float32).copy()
        orange = fur(P_, "C2602A", 0.09, 101)
        if k in ("torso", "neck"):
            front = smooth(-0.2, -0.75, Nn[..., 2]) if k == "torso" else smooth(0.0, -0.6, Nn[..., 2])
            c = mix(orange, front * 0.9, "EDE6DA")                                             # gorge et ventre blancs
            return mix(c, smooth(0.5, 0.9, Nn[..., 2]) * 0.3, "9A4520")
        if k in ("legF", "legB"):
            return mix(orange, smooth(0.25, 0.55, t), "2A1D16")                                 # bas de pattes noirs
        if k == "paw":
            return fur(P_, "2A1D16", 0.06, 102)
        if k == "head":
            e, sa = side_elev(s)
            c = mix(orange, smooth(-5, -25, e) * smooth(0.45, 0.62, t), "EFE9DE")               # joues et babines blanches
            return mix(c, smooth(0.93, 0.98, t), "161210")
        if k == "ear":
            inner = np.abs(np.cos(2 * math.pi * s)) < 0.5
            c = mix(orange, inner * 0.7, "E9DDCB")
            return mix(c, smooth(0.45, 0.8, t) * (1 - inner), "1E1612")
        if k == "tail":
            c = mix(orange, smooth(0.5, 0.9, Nn[..., 2]) * 0.25, "8E3E1C")
            return mix(c, smooth(0.8, 0.88, t), "F1ECE3")                                       # bout blanc
        if k == "eye":
            c = mix(flat("C48A2A"), smooth(0.35, 0.5, t) * (1 - smooth(0.5, 0.6, t)), "8A5A14")
            return mix(c, smooth(0.78, 0.86, t), "080605")
        return orange
    m.update(painter=painter, acc=acc, scale=1.0, kind="quad", markers={"HeadPoint": tuple(m["hc"]), "Glint": tuple(med)},
             bone_markers={"Glint": "Medal"},
             real="renard roux debout, collier d'or et médaille à étoile (1,15 m avec la queue)", carry=tuple(m["tip"]))
    return m


def wolf_c():
    P = dict(L=0.64, hb=0.55, hh=0.53, arch=0.0, girth=0.115, dtop=0.11, dbot=0.14, chest=1.3, neck_up=42, neck_len=0.15,
             neck_r=0.095, skull=0.08, muzzle_len=0.11, muzzle_r=0.042, head_pitch=10, ear_h=0.075, ear_w=0.038,
             ear_spread=0.55, ear_out=0.18, ear_thin=0.32, leg_r=0.048, knee=0.43,
             tail=[(0, 0, 0), (0, -0.10, -0.07), (0, -0.19, -0.17), (0, -0.25, -0.26), (0, -0.265, -0.31)],
             tail_r=[0.04, 0.06, 0.066, 0.05, 0.02])
    m = mammal(P)
    # Divine : criniere de l'aurore (piece `Aurora`, Neon a couleur animee) de la nuque au bout de la queue
    zc, L = m["zc"], m["L"]
    crest = [m["n1"] + Vector((0, -0.04, 0.05))] + [Vector((0, -L / 2 + L * t, zc(t) + m["parts"][0].rings[1 + round(t * 8)][2] + 0.012))
                                                     for t in (0.95, 0.75, 0.5, 0.25, 0.05)]
    tb = Vector((0, -L / 2 * 0.92, 0))
    tail_pts = [Vector(p[0]) for p in m["parts"][-1].rings]
    crest_t = [p + Vector((0, 0, r[2] + 0.008)) for p, r in zip(tail_pts[1::2], m["parts"][-1].rings[1::2])]
    pts = crest + crest_t
    rr = [0.012, 0.018, 0.02, 0.02, 0.018, 0.016] + [0.016] * (len(crest_t) - 1) + [0.01]
    aur = Part("aurora", loft_rings(pts, rr), n=6, bones=["Neck", "Spine", "Hips", "Tail1", "Tail2"], kind="aurora")
    aur.rings = [(c, ra * 0.55, rt * 1.6, rb * 0.6) for c, ra, rt, rb in aur.rings]
    aur.frames()

    def painter(p, P_, Nn, s, t):
        k = p.kind
        flat = lambda h: np.broadcast_to(hexf(h), P_.shape).astype(np.float32).copy()
        c = fur(P_, "DCEBF6", 0.05, 111, 90)
        c = mix(c, smooth(0.3, 0.9, Nn[..., 2]) * 0.45, "AFCBE6")                               # dos bleu glacier
        c = mix(c, smooth(-0.3, -0.9, Nn[..., 2]) * 0.6, "F6FAFF")                              # ventre blanc
        band = smooth(-0.2, 0.2, np.sin(P_[..., 1] * 9.0 + P_[..., 2] * 6.0))
        c = mix(c, band * smooth(0.6, 0.0, np.abs(Nn[..., 2])) * 0.35, "8FE6CF")                # voiles d'aurore sur les flancs
        c = mix(c, (1 - band) * smooth(0.6, 0.0, np.abs(Nn[..., 2])) * 0.25, "C2A8F0")
        sp = spots(P_, 0.03, 0.18, 0.2, 113)
        c = mix(c, sp * 0.8, "FFFFFF")                                                           # poussiere d'etoiles
        if k == "head":
            c = mix(c, smooth(0.93, 0.98, t), "5A7FA6")
        if k == "eye":
            return mix(flat("7FF2FF"), smooth(0.8, 0.9, t), "E8FFFF")                           # yeux lumineux
        if k == "tail":
            c = mix(c, smooth(0.8, 0.95, t) * 0.7, "8FE6CF")
        return c
    m.update(painter=painter, acc=None, scale=1.0, kind="quad", extra_parts={"Aurora": [aur]},
             markers={"HeadPoint": tuple(m["hc"]), "Sparkle": (0, 0.0, m["hb"])}, bone_markers={"Sparkle": "Spine"},
             real="esprit de l'aurore : loup translucide, crinière d'aurore (0,75 m aux oreilles, 1,15 m avec la queue)", carry=tuple(m["tip"]))
    return m


def owl_c():
    o = A.owl()
    S_ = 0.72
    for p in o["parts"]:
        if p.name.startswith("foot"):
            p.bones, p.rigid = [], f"Foot.{p.name[-1]}"
        if p.name.startswith("claw"):
            p.rigid = f"Foot.{p.name[4]}"
    o["bones"] = [b for b in o["bones"]] + [("Foot.L", (-0.05, 0.0, 0.07), (-0.05, 0.085, 0.0), "Body"),
                                            ("Foot.R", (0.05, 0.0, 0.07), (0.05, 0.085, 0.0), "Body")]
    # Epique : lanterne de fer forge a coeur ambre pendue au cou (capacite « eclaire la nuit ») et sa chainette
    acc = Acc()
    iron = bmesh.new()
    lc = Vector((0, 0.205, 0.215))
    tilt = math.atan2(0.35, 1.0)
    bm_add(iron, lambda: bm_ring((0, 0.0, 0.38), 0.138, 0.008, axis=(0, 0.35, 1), seg=14, segm=4, sx=1.05))
    front = Vector((0, 0.138 * math.cos(tilt), 0.38 - 0.138 * math.sin(tilt)))
    bm_add(iron, lambda: bm_cyl(lc + Vector((0, 0, -0.045)), 0.03, 0.012, seg=6))
    bm_add(iron, lambda: bm_cyl(lc + Vector((0, 0, 0.035)), 0.034, 0.03, seg=6, r2=0.008))
    for k in range(4):
        a = R(45 + 90 * k)
        off = Vector((0.026 * math.cos(a), 0.026 * math.sin(a), -0.035))
        bm_add(iron, lambda off=off: bm_cyl(lc + off, 0.004, 0.072, seg=4))
    top = lc + Vector((0, 0, 0.066))
    bm_add(iron, lambda: bm_cyl(top, 0.004, (front - top).length, seg=4, axis=tuple(front - top)))
    acc.add("Iron", iron, "Body")
    acc.add("Light", bm_cyl(lc + Vector((0, 0, -0.033)), 0.019, 0.062, seg=6), "Body")

    def painter(p, P_, Nn, s, t):
        return o["painter"](p, P_, Nn, s, t)
    return dict(parts=o["parts"], bones=o["bones"], painter=painter, acc=acc, scale=S_, kind="owl",
                markers={"HeadPoint": (0, 0.0, 0.48), "LightPoint": tuple(lc)}, bone_markers={"LightPoint": "Body"},
                real="chouette type harfang avec lanterne de fer forgé (0,58 m, ×0,72)", carry=(0, 0.12, 0.44))


def chamois_c():
    c = A.chamois()
    S_ = 0.62
    horns = [p for p in c["parts"] if p.kind == "horn"]
    parts = [p for p in c["parts"] if p.kind != "horn"]
    # Mythique : criniere de braise le long du dos (piece Ember, avec les cornes)
    crest = [Vector((0, 0.36, 0.96)), Vector((0, 0.27, 0.86)), Vector((0, 0.2, 0.78)), Vector((0, 0.05, 0.79)),
             Vector((0, -0.15, 0.79)), Vector((0, -0.35, 0.78)), Vector((0, -0.44, 0.74))]
    cr = Part("crest", loft_rings(crest, [0.01, 0.02, 0.022, 0.02, 0.02, 0.016, 0.006]), n=5,
              bones=["Head", "Neck", "Spine", "Hips"], kind="crest")
    cr.rings = [(cc, ra * 0.5, rt * 1.4, rb * 0.5) for cc, ra, rt, rb in cr.rings]
    cr.frames()

    def painter(p, P_, Nn, s, t):
        k = p.kind
        flat = lambda h: np.broadcast_to(hexf(h), P_.shape).astype(np.float32).copy()
        z = P_[..., 2]
        c = fur(P_, "2B2523", 0.1, 121, 70)
        n = np.abs(fbm3(P_, 22.0, 122, 3))
        vein = smooth(0.16, 0.04, n)                                                             # failles de braise
        c = mix(c, smooth(-0.35, -0.85, Nn[..., 2]) * 0.6, "171313")
        c = mix(c, vein * 0.85, "E0542C")
        c = mix(c, vein * smooth(0.05, 0.0, n) * 0.8, "FFB067")
        if k.startswith("leg"):
            c = mix(c, smooth(0.06, 0.02, z), "FF6A2C")                                          # sabots de braise
        if k == "head":
            e, sa = side_elev(s)
            ac = 52 - 85 * t
            stripe = (1 - smooth(10, 20, np.abs(e - ac))) * smooth(0.12, 0.25, t) * (1 - smooth(0.9, 0.98, t))
            c = mix(c, stripe, "FF7A3C")                                                          # masque de braise
        if k == "eye":
            return mix(flat("FFB347"), smooth(0.8, 0.88, t), "3A1206")
        return c
    return dict(parts=parts, bones=c["bones"], painter=painter, acc=None, scale=S_, kind="quad",
                extra_parts={"Ember": horns + [cr]},
                markers={"HeadPoint": c["markers"]["HeadPoint"], "Embers": (0, 0.0, 0.8)}, bone_markers={"Embers": "Spine"},
                real="chamois de braise : pelage de charbon veiné de braise, cornes et crinière de braise (×0,62)",
                carry=(0, 0.59, 0.905))


COMPANIONS = [
    ("ptarmigan", "Ptarmigan", "lagopède", "Commun", ptarmigan, "suit et réagit"),
    ("ermine", "Ermine", "hermine", "Commun", ermine, "suit et réagit"),
    ("marmot", "Marmot", "marmotte", "Rare", marmot_c, "rapporte les boules de neige"),
    ("owl", "Owl", "chouette", "Épique", owl_c, "éclaire la nuit"),
    ("fox", "Fox", "renard", "Légendaire", fox_c, "flaire les secrets"),
    ("ember_chamois", "EmberChamois", "chamois de braise", "Mythique", chamois_c, "petit élan hors course"),
    ("aurora_wolf", "AuroraWolf", "esprit de l'aurore (loup)", "Divine", wolf_c, "emmène jusqu'à un ami ou un objectif"),
]


# =========================================================================================================
# Animations (repere de l'armature : X lateral, Y avant, Z haut). Les durees sont en images a 30 i/s.
def kf(f, rots, off=None):
    return (f, rots, off)


def osc(L_, amp, axis, cycles=1, phase=0.0, step=2, base=0.0):
    return [kf(f + 1, [(axis, base + amp * math.sin(2 * math.pi * (cycles * f / L_ + phase)))])
            for f in list(range(0, L_, step)) + [L_]]


def leg_cycle(phi, amp, flex, stance):
    phi %= 1.0
    if phi < stance:
        return amp * math.cos(math.pi * phi / stance), 0.0
    t = (phi - stance) / (1 - stance)
    return -amp * math.cos(math.pi * t), flex * math.sin(math.pi * t)


def quad_gait(L_, phases, ampF, ampB, flex, stance, step=1):
    tr = {}
    for leg, ph in phases.items():
        fb, sd = leg[0], leg[1]
        k1, k2 = [], []
        for f in list(range(0, L_, step)) + [L_]:
            a, fl = leg_cycle(f / L_ + ph, ampF if fb == "F" else ampB, flex, stance)
            k1.append(kf(f + 1, [("X", a)]))
            k2.append(kf(f + 1, [("X", -fl)]))
        tr[f"Leg{fb}1.{sd}"], tr[f"Leg{fb}2.{sd}"] = k1, k2
    return tr


def bob(L_, h, cycles, step=1, phase=0.0):
    return [kf(f + 1, [("X", 0)], (0, 0, h * 0.5 * (1 + math.sin(2 * math.pi * (cycles * f / L_ + phase)))))
            for f in list(range(0, L_, step)) + [L_]]


def tail_names(bones):
    return [b for b in ("Tail1", "Tail2", "Tail") if b in bones]


def quad_anims(Name, bones, hb, style):
    """style : 'canid' (renard, loup : galop), 'bound' (hermine, marmotte : bonds), 'goat' (chamois : galop sec)."""
    has = set(bones)
    tails = tail_names(bones)
    out = []
    # Idle : respiration, oreilles, queue (4 s)
    Li = 120
    idle = {"Spine": osc(Li, 1.2, "X", 2), "Hips": osc(Li, -0.6, "X", 2), "Neck": osc(Li, 2.0, "X", 2, 0.1),
            "Head": [kf(1, [("Z", 0)]), kf(30, [("Z", 14), ("X", -3)]), kf(55, [("Z", 14)]), kf(70, [("Z", 0)]),
                     kf(90, [("Z", -12), ("X", 3)]), kf(110, [("Z", -12)]), kf(121, [("Z", 0)])]}
    if "Ear.L" in has:
        idle["Ear.L"] = [kf(1, [("Y", 0)]), kf(40, [("Y", 0)]), kf(44, [("Y", -22)]), kf(48, [("Y", 0)]), kf(121, [("Y", 0)])]
        idle["Ear.R"] = [kf(1, [("Y", 0)]), kf(80, [("Y", 0)]), kf(84, [("Y", 22)]), kf(88, [("Y", 0)]), kf(121, [("Y", 0)])]
    for i, tn in enumerate(tails):
        idle[tn] = osc(Li, 8 + 4 * i, "Z", 2, 0.1 * i)
    if "Medal" in has:
        idle["Medal"] = osc(Li, 4, "X", 2, 0.2)
    out.append((f"MET_Anim_Companion_{Name}_Idle", Li, idle))
    # Walk : pas en sequence laterale (1 s ; 0,8 s pour les petits)
    Lw = 24 if style == "bound" else 30
    walk = quad_gait(Lw, {"BL": 0.0, "FL": 0.25, "BR": 0.5, "FR": 0.75}, 22, 20, 36, 0.6, step=2)
    walk["Hips"] = osc(Lw, 2.5, "Y", 1)
    walk["Spine"] = osc(Lw, -2.0, "Y", 1)
    walk["Neck"] = osc(Lw, 3.0, "X", 2, 0.1)
    walk["Head"] = osc(Lw, -2.0, "X", 2, 0.1)
    for i, tn in enumerate(tails):
        walk[tn] = osc(Lw, 10 + 4 * i, "Z", 1, 0.15 * i)
    if "Medal" in has:
        walk["Medal"] = osc(Lw, 10, "X", 2, 0.25)
    out.append((f"MET_Anim_Companion_{Name}_Walk", Lw, walk))
    # Run : galop (renard, loup, chamois) ou bonds (hermine, marmotte)
    if style == "bound":
        Lr = 12 if Name == "Ermine" else 14
        run = quad_gait(Lr, {"BL": 0.0, "BR": 0.05, "FL": 0.5, "FR": 0.55}, 42, 40, 70, 0.4)
        run["Hips"] = osc(Lr, 14, "X", 1, 0.25, step=1)
        run["Spine"] = osc(Lr, -14, "X", 1, 0.25, step=1)
        run["Root"] = bob(Lr, 0.35 * hb, 1, phase=0.0)
    else:
        Lr = 16 if style == "canid" else 14
        run = quad_gait(Lr, {"BL": 0.0, "BR": 0.08, "FL": 0.48, "FR": 0.56}, 40, 34, 70, 0.38)
        run["Hips"] = osc(Lr, 7, "X", 1, 0.25, step=1)
        run["Spine"] = osc(Lr, -6, "X", 1, 0.25, step=1)
        run["Root"] = bob(Lr, 0.12 * hb, 2)
    run["Neck"] = osc(Lr, 6, "X", 1, 0.0, step=1)
    run["Head"] = osc(Lr, -5, "X", 1, 0.0, step=1)
    if "Ear.L" in has:
        run["Ear.L"] = [kf(1, [("X", -25)]), kf(Lr + 1, [("X", -25)])]
        run["Ear.R"] = [kf(1, [("X", -25)]), kf(Lr + 1, [("X", -25)])]
    for i, tn in enumerate(tails):
        run[tn] = osc(Lr, 8, "Z", 1, 0.1 * i, step=1, base=0.0)
    if "Medal" in has:
        run["Medal"] = osc(Lr, 16, "X", 2, 0.3, step=1)
    out.append((f"MET_Anim_Companion_{Name}_Run", Lr, run))
    # Joy : deux bonds sur place, queue qui fouette, tete levee (1,5 s, une fois)
    Lj = 45
    up = [(1, 0.0), (8, 0.0), (14, 0.42), (19, 0.48), (24, 0.0), (28, 0.0), (33, 0.25), (37, 0.0), (46, 0.0)]
    joy = {"Root": [kf(f, [("X", 0)], (0, 0, h * hb)) for f, h in up]}
    tuck = lambda a: [kf(1, [("X", 0)]), kf(8, [("X", 0)]), kf(14, [("X", a)]), kf(22, [("X", a)]), kf(26, [("X", 0)]),
                      kf(31, [("X", a * 0.6)]), kf(36, [("X", 0)]), kf(46, [("X", 0)])]
    for sd in ("L", "R"):
        joy[f"LegF1.{sd}"] = tuck(28)
        joy[f"LegF2.{sd}"] = tuck(-45)
        joy[f"LegB1.{sd}"] = tuck(-24)
        joy[f"LegB2.{sd}"] = tuck(-30)
    joy["Neck"] = [kf(1, [("X", 0)]), kf(10, [("X", 14)]), kf(30, [("X", 14)]), kf(46, [("X", 0)])]
    joy["Head"] = [kf(1, [("X", 0)]), kf(12, [("X", 8), ("Z", 10)]), kf(24, [("X", 8), ("Z", -10)]), kf(36, [("X", 4)]), kf(46, [("X", 0)])]
    for i, tn in enumerate(tails):
        joy[tn] = osc(Lj, 32 - 8 * i, "Z", 6, 0.1 * i, step=1)
    if "Ear.L" in has:
        joy["Ear.L"] = [kf(1, [("Y", 0)]), kf(10, [("Y", -18)]), kf(35, [("Y", -18)]), kf(46, [("Y", 0)])]
        joy["Ear.R"] = [kf(1, [("Y", 0)]), kf(10, [("Y", 18)]), kf(35, [("Y", 18)]), kf(46, [("Y", 0)])]
    if "Medal" in has:
        joy["Medal"] = osc(Lj, 22, "X", 3, 0.0, step=1)
    out.append((f"MET_Anim_Companion_{Name}_Joy", Lj, joy))
    return out


def bird_anims(Name, owl=False):
    """Lagopede (os Body, Head, Tail, Wing.L/R, Leg.L/R) et chouette (Body, Head, Wing.L/R, Lid.L/R, Foot.L/R).
    Aile : + autour de Y = aile gauche vers l'exterieur (-X) ; aile droite : signe oppose."""
    leg = "Foot" if owl else "Leg"
    out = []
    h = 0.42 if owl else 0.26
    # Idle (4 s)
    Li = 120
    idle = {"Body": osc(Li, 1.2, "X", 2), "Head": [kf(1, [("Z", 0)]), kf(25, [("Z", 70 if owl else 35)]), kf(55, [("Z", 70 if owl else 35)]),
                                                     kf(70, [("Z", 0)]), kf(90, [("Z", -55 if owl else -30)]), kf(110, [("Z", -55 if owl else -30)]),
                                                     kf(121, [("Z", 0)])],
            "Wing.L": osc(Li, 2.0, "Y", 2, 0.2), "Wing.R": osc(Li, -2.0, "Y", 2, 0.2)}
    if owl:
        for sd in ("L", "R"):
            idle[f"Lid.{sd}"] = [kf(1, [("X", 0)]), kf(60, [("X", 0)]), kf(64, [("X", -110)]), kf(68, [("X", 0)]), kf(121, [("X", 0)])]
    else:
        idle["Tail"] = [kf(1, [("X", 0)]), kf(40, [("X", 0)]), kf(44, [("X", 18)]), kf(50, [("X", 0)]), kf(121, [("X", 0)])]
    out.append((f"MET_Anim_Companion_{Name}_Idle", Li, idle))
    # Walk : dandinement, pattes alternees, tete qui hoche (0,8 s)
    Lw = 24
    walk = {"Body": osc(Lw, 6 if owl else 4, "Y", 1), f"{leg}.L": osc(Lw, 24, "X", 1, 0.0), f"{leg}.R": osc(Lw, -24, "X", 1, 0.0),
            "Head": osc(Lw, 6, "X", 2, 0.15), "Root": bob(Lw, 0.03 * h, 2)}
    if not owl:
        walk["Tail"] = osc(Lw, 6, "Z", 1)
    out.append((f"MET_Anim_Companion_{Name}_Walk", Lw, walk))
    # Run : petits bonds rapides, ailes entrouvertes (0,4 s)
    Lr = 12
    run = {"Body": [kf(1, [("X", -12)]), kf(Lr + 1, [("X", -12)])], f"{leg}.L": osc(Lr, 35, "X", 1, 0.0, step=1),
           f"{leg}.R": osc(Lr, -35, "X", 1, 0.0, step=1), "Root": bob(Lr, 0.12 * h, 2),
           "Wing.L": osc(Lr, 8, "Y", 2, 0.0, step=1, base=25), "Wing.R": osc(Lr, -8, "Y", 2, 0.0, step=1, base=-25),
           "Head": osc(Lr, 5, "X", 2, 0.2, step=1)}
    out.append((f"MET_Anim_Companion_{Name}_Run", Lr, run))
    # Joy : deux sauts en battant des ailes (1,5 s)
    Lj = 45
    up = [(1, 0.0), (6, 0.0), (12, 0.35), (17, 0.4), (22, 0.0), (26, 0.0), (31, 0.25), (35, 0.0), (46, 0.0)]
    joy = {"Root": [kf(f, [("X", 0)], (0, 0, hh * h)) for f, hh in up],
           "Head": [kf(1, [("X", 0)]), kf(10, [("X", 12)]), kf(30, [("X", 12)]), kf(46, [("X", 0)])]}
    for sd, sg in (("L", 1), ("R", -1)):
        keys = [kf(1, [("Y", 0)]), kf(6, [("Y", 0)])]
        for j, f in enumerate(range(8, 38, 3)):
            keys.append(kf(f, [("Y", sg * (110 if j % 2 == 0 else 35))]))
        keys += [kf(40, [("Y", 0)]), kf(46, [("Y", 0)])]
        joy[f"Wing.{sd}"] = keys
        joy[f"{leg}.{sd}"] = [kf(1, [("X", 0)]), kf(10, [("X", -40)]), kf(20, [("X", 0)]), kf(29, [("X", -30)]), kf(35, [("X", 0)]), kf(46, [("X", 0)])]
    out.append((f"MET_Anim_Companion_{Name}_Joy", Lj, joy))
    # Fly : vol battu en boucle (0,53 s) ; le code porte le compagnon en l'air (aucun deplacement dans l'animation)
    Lf = 16
    fly = {"Body": [kf(1, [("X", -20)]), kf(Lf + 1, [("X", -20)])], "Head": [kf(1, [("X", 18)]), kf(Lf + 1, [("X", 18)])],
           f"{leg}.L": [kf(1, [("X", -70)]), kf(Lf + 1, [("X", -70)])], f"{leg}.R": [kf(1, [("X", -70)]), kf(Lf + 1, [("X", -70)])],
           "Root": bob(Lf, 0.05 * h, 1, phase=0.25)}
    for sd, sg in (("L", 1), ("R", -1)):
        fly[f"Wing.{sd}"] = [kf(f + 1, [("Y", sg * (75 + 50 * math.cos(2 * math.pi * f / Lf)))]) for f in range(0, Lf + 1)]
    if not owl:
        fly["Tail"] = [kf(1, [("X", -10)]), kf(Lf + 1, [("X", -10)])]
    out.append((f"MET_Anim_Companion_{Name}_Fly", Lf, fly))
    return out


def anims_for(key, Name, spec):
    names = [b[0] for b in spec["bones"]]
    if key == "ptarmigan":
        return bird_anims(Name)
    if key == "owl":
        return bird_anims(Name, owl=True)
    hb = spec.get("hb", 0.62) * spec["scale"]
    style = "bound" if key in ("ermine", "marmot") else ("goat" if key == "ember_chamois" else "canid")
    return quad_anims(Name, names, hb, style)


# =========================================================================================================
def scale_spec(spec, s):
    if abs(s - 1.0) < 1e-6:
        return spec
    for p in spec["parts"] + [q for v in spec.get("extra_parts", {}).values() for q in v]:
        p.rings = [(Vector(c) * s, ra * s, rt * s, rb * s) for c, ra, rt, rb in p.rings]
        p.frames()
    spec["bones"] = [(n, tuple(Vector(h) * s), tuple(Vector(t) * s), par) for n, h, t, par in spec["bones"]]
    spec["markers"] = {k: tuple(Vector(v) * s) for k, v in spec["markers"].items()}
    spec["carry"] = tuple(Vector(spec["carry"]) * s)
    if spec.get("acc"):
        for key, bm, bone in spec["acc"].items:
            for v in bm.verts:
                v.co = v.co * s
    return spec


def rigid_obj(name, bm, key, coll, arm, bone):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        poly.use_smooth = True
    me.materials.append(K.material(key))
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    ob.parent = arm
    m = ob.modifiers.new("Armature", "ARMATURE")
    m.object = arm
    g = ob.vertex_groups.new(name=bone)
    g.add(list(range(len(me.vertices))), 1.0, "REPLACE")
    return ob


def anchor_obj(model, coll, mn, mx):
    """Boite invisible au sol (empreinte du corps), NON skinnee : piece fixe -> RootPart du squelette a l'import."""
    bm = bmesh.new()
    hx, hy = max(-mn.x, mx.x) * 0.6, max(-mn.y, mx.y) * 0.6      # centree sur l'origine : pivot = milieu du corps au sol
    bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation((0, 0, 0.02)) @ Matrix.Diagonal((2 * hx, 2 * hy, 0.04, 1)))
    me0 = bpy.data.meshes.new("tmp_uv")
    bm.to_mesh(me0)
    bm.clear()
    bm.from_mesh(me0)
    bpy.data.meshes.remove(me0)
    me = bpy.data.meshes.new(f"{model}_Anchor")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(K.material("Anchor"))
    me.uv_layers.new(name="UVMap")
    ob = bpy.data.objects.new(f"{model}_Anchor", me)
    coll.objects.link(ob)
    return ob


def build(key, Name, fn, coll):
    spec = fn()
    spec = scale_spec(spec, spec["scale"])
    model = f"MET_Companion_{Name}"
    parts, bones = spec["parts"], spec["bones"]
    rects, dens = A.pack(parts)
    png = A.paint(parts, rects, lambda p, P, Nn, s, t: spec["painter"](p, P, Nn, s, t), os.path.join(TDIR, f"{model}_Color.png"))
    me, owner = A.build_mesh(f"{model}_Skin", parts, rects, Vector((0, 0, 0)))
    zmin = min(v.co.z for v in me.vertices)
    shift = Vector((0, 0, -zmin if zmin < 0 else 0.0))
    if shift.z:
        me.transform(Matrix.Translation(shift))
    ob = bpy.data.objects.new(f"{model}_Skin", me)
    coll.objects.link(ob)
    arm = A.make_armature(model, bones, shift, coll)
    ob.parent = arm
    mod = ob.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    A.skin(ob, parts, owner, bones, shift)
    objs = [ob]
    # pieces lumineuses ou metalliques : lofts skinnes (Ember, Aurora) ou maillages rigides (accessoires)
    for k, eps in spec.get("extra_parts", {}).items():
        dummy = {p.name: (0, 0, 8, 8) for p in eps}
        me2, own2 = A.build_mesh(f"{model}_{k}", eps, dummy, shift)
        for poly in me2.polygons:
            poly.use_smooth = True
        me2.materials.append(K.material(k))
        o2 = bpy.data.objects.new(f"{model}_{k}", me2)
        coll.objects.link(o2)
        o2.parent = arm
        m2 = o2.modifiers.new("Armature", "ARMATURE")
        m2.object = arm
        A.skin(o2, eps, own2, bones, shift)
        objs.append(o2)
    if spec.get("acc"):
        by_key = {}
        for k, bm, bone in spec["acc"].items:
            for v in bm.verts:
                v.co += shift
            by_key.setdefault((k, bone), []).append(bm)
        merged = {}
        for (k, bone), bms in by_key.items():
            merged.setdefault(k, []).append((merge_bms(bms), bone))
        for k, lst in merged.items():
            if len(lst) == 1:
                objs.append(rigid_obj(f"{model}_{k}", lst[0][0], k, coll, arm, lst[0][1]))
            else:
                # une cle sur plusieurs os : un seul maillage, chaque sous-ensemble rigide sur son os
                me3 = bpy.data.meshes.new(f"{model}_{k}")
                full = bmesh.new()
                spans = []
                for bm, bone in lst:
                    n0 = len(full.verts)
                    tmp = bpy.data.meshes.new("t")
                    bm.to_mesh(tmp)
                    bm.free()
                    full.from_mesh(tmp)
                    bpy.data.meshes.remove(tmp)
                    spans.append((n0, len(full.verts), bone))
                full.to_mesh(me3)
                full.free()
                me3.uv_layers.new(name="UVMap")
                for poly in me3.polygons:
                    poly.use_smooth = True
                me3.materials.append(K.material(k))
                o3 = bpy.data.objects.new(f"{model}_{k}", me3)
                coll.objects.link(o3)
                o3.parent = arm
                m3 = o3.modifiers.new("Armature", "ARMATURE")
                m3.object = arm
                for a0, a1, bone in spans:
                    g = o3.vertex_groups.get(bone) or o3.vertex_groups.new(name=bone)
                    g.add(list(range(a0, a1)), 1.0, "REPLACE")
                objs.append(o3)
    mn, mx = K.world_bbox(objs)
    anc = anchor_obj(model, coll, mn, mx)
    acts = []
    for an, length, tracks in anims_for(key, Name, spec):
        tracks = {b: k for b, k in tracks.items() if b in arm.pose.bones}
        acts.append((an, length, A.make_action(arm, an, length, tracks)))
    arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.rotation_quaternion, pb.location = (1, 0, 0, 0), (0, 0, 0)
    spec["markers"] = {k: tuple(Vector(v) + shift) for k, v in spec["markers"].items()}
    spec["carry"] = tuple(Vector(spec["carry"]) + shift)
    return dict(key=key, Name=Name, model=model, spec=spec, skin=ob, objs=objs, anchor=anc, rig=arm, png=png, acts=acts,
                shift=shift, bone_names=[b.name for b in arm.data.bones])


def rest_pose(arm):
    """Sans action, Blender garde la derniere pose evaluee : remise au repos explicite (gros plans, .blend)."""
    arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.rotation_quaternion, pb.location = (1, 0, 0, 0), (0, 0, 0)
    bpy.context.view_layer.update()


# =========================================================================================================
def main():
    sc = K.reset_scene()
    sc.render.fps = FPS
    coll = bpy.data.collections.new("Companions")
    sc.collection.children.link(coll)
    built = []
    for key, Name, fr_, rar, fn, cap in COMPANIONS:
        if ONLY and key not in ONLY:
            continue
        b = build(key, Name, fn, coll)
        b.update(fr=fr_, rarity=rar, cap=cap)
        built.append(b)
        print(f"BUILT {b['model']} tris={sum(K.tri_count(o) for o in b['objs'])} parts={len(b['objs']) + 1} "
              f"bones={len(b['rig'].data.bones)} actions={len(b['acts'])}", flush=True)
    for b in built:
        b["rig"].animation_data.action = None
        b["fbx"] = os.path.join(MDIR, f"{b['key']}.fbx")
        A.export_fbx(b["fbx"], [b["rig"]] + b["objs"] + [b["anchor"]], False)
        b["anim_fbx"] = []
        for an, length, act in b["acts"]:
            b["rig"].animation_data.action = act
            sc.frame_start, sc.frame_end = 1, length + 1
            p = os.path.join(MDIR, f"anim_{b['key']}_{an.rsplit('_', 1)[-1].lower()}.fbx")
            A.export_fbx(p, [b["rig"], b["skin"]], True)
            b["anim_fbx"].append((an, length, p))
        rest_pose(b["rig"])
    sc.frame_set(1)
    blend = os.path.join(BDIR, "companions.blend" if not ONLY else "companions_partial.blend")
    renders = render(sc, built) if DO_RENDER else [f"assets/models/companions/companions_{n}.png" for n in ("sheet", "closeups", "poses")
                                                   if os.path.exists(os.path.join(MDIR, f"companions_{n}.png"))]
    V.save_blend(blend)
    print("BLEND", os.path.relpath(blend, root), flush=True)
    res = []
    for b in built:
        rr = A.reread(b["fbx"])
        # taille du compagnon : MeshParts du corps (sans `_Anchor`)
        meshes = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.name.split(".")[0].endswith("_Anchor")]
        mn, mx = K.world_bbox(meshes)
        dd = (mx - mn) / U
        size = [round(dd.x, 2), round(dd.z, 2), round(dd.y, 2)]
        ok = rr["triangles"] <= 2500 and len(rr["parts"]) <= 6 and rr["max_influences"] <= 4 and not rr["below_ground"] and rr["uv"]
        print(f"FBX_REREAD {b['model']} tris={rr['triangles']}/2500 parts={len(rr['parts'])}/6 bones={rr['bones']} "
              f"skinned={len(rr['skinned'])} maxinf={rr['max_influences']} size_body={size} size_all={rr['size_studio']} "
              f"below={rr['below_ground']} ok={ok}", flush=True)
        an = []
        for name, length, p in b["anim_fbx"]:
            ra = A.reread(p)
            fr = list(ra["frames"].values())
            print(f"ANIM_REREAD {name} file={os.path.basename(p)} actions={len(ra['actions'])} frames={fr} bones={ra['bones']}", flush=True)
            an.append(dict(name=name, file=os.path.relpath(p, root).replace(os.sep, "/"), length=length, frames=fr,
                           seconds=round(length / FPS, 2)))
        res.append(dict(b=b, rr=rr, size=size, ok=ok, anims=an))
    return res, renders, blend


# =========================================================================================================
GLOW = {"Light": ("FFB65C", 2.5), "GoldLight": ("FFD27A", 2.5), "Ember": ("E8343F", 3.0), "Aurora": ("59E8B5", 3.0)}


def prev_mats(b):
    alpha = 0.65 if b["key"] == "aurora_wolf" else 1.0      # apercu de la transparence 0,35 posee par la finition
    m = T.image_mat(f"M_{b['model']}", b["png"], rough=0.85, alpha=alpha < 1)
    if alpha < 1:
        bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        for l in list(m.node_tree.links):
            if l.to_socket == bsdf.inputs["Alpha"]:
                m.node_tree.links.remove(l)
        bsdf.inputs["Alpha"].default_value = alpha
        bsdf.inputs["Emission Color"].default_value = (0.55, 0.8, 1.0, 1)
        bsdf.inputs["Emission Strength"].default_value = 0.35
    b["skin"].data.materials.clear()
    b["skin"].data.materials.append(m)
    for o in b["objs"][1:]:
        k = T.key_of(o)
        if k in GLOW:
            hx, em = GLOW[k]
            o.data.materials[0] = V.simple_mat(f"M_{k}_glow", hx, 0.3, emit=em)
    b["anchor"].hide_render = True


def render(sc, built):
    S._TXT_MAT[:] = []
    for b in built:
        prev_mats(b)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    xs, x, gap = [], 0.0, 0.45
    for b in built:
        mn, mx = K.world_bbox(b["objs"])
        xs.append((b, x - mn.x))
        x += (mx.x - mn.x) + gap
    total = x
    # alignement : chaque compagnon a cote de son avatar de 5 studs (en rang), vue 3/4 avant puis profil
    for b, dx in xs:
        b["rig"].location.x += dx - total / 2
        b["anchor"].location.x += dx - total / 2
    bpy.context.view_layer.update()
    ref = V.person(prev, (-total / 2 - 0.7) / U, 0.0)
    mn = Vector(((-total / 2 - 1.2) / U, -3.0, 0.0))
    mx = Vector(((total / 2 + 0.2) / U, 3.0, 5.2))
    tiles = [C.shot(sc, mn, mx, os.path.join(MDIR, "co_tmp_line.png"), label="Compagnons : lagopède, hermine (Commun), marmotte (Rare), "
                    "chouette (Épique), renard (Légendaire), chamois de braise (Mythique), esprit de l'aurore (Divine) · avatar de 5 studs",
                    res=(1800, 640), samples=48, direction=(0.3, 1.0, 0.25), lens=50, zoom=1.9)]
    tiles.append(C.shot(sc, mn, mx, os.path.join(MDIR, "co_tmp_line3.png"), label="Vue de la caméra de jeu (3/4 arrière, en hauteur)",
                        res=(1800, 640), samples=48, direction=(-0.5, -1.0, 0.65), lens=50, zoom=1.9))
    S.save_grid(tiles, 1, os.path.join(MDIR, "companions_sheet.png"))
    print("SHEET companions_sheet.png", flush=True)
    for o in ref:
        bpy.data.objects.remove(o)
    # gros plans et poses
    close, poses = [], []
    for b, dx in xs:
        others = [o for bb, _ in xs if bb is not b for o in bb["objs"]]
        for o in others:
            o.hide_render = True
        mnb, mxb = K.world_bbox(b["objs"])
        pad = Vector((0.06, 0.06, 0.04))
        close.append(C.shot(sc, (mnb - pad) / U, (mxb + pad) / U, os.path.join(MDIR, f"co_tmp_c_{b['key']}.png"),
                            label=f"{b['model']} ({b['rarity']})", res=(620, 520), samples=48, direction=(0.75, 1.0, 0.35), lens=60))
        close.append(C.shot(sc, (mnb - pad) / U, (mxb + pad) / U, os.path.join(MDIR, f"co_tmp_s_{b['key']}.png"),
                            label="profil, tête vers −Z Roblox", res=(620, 520), samples=48, direction=(1.0, 0.0001, 0.12), lens=60))
        for an, length, act in b["acts"]:
            b["rig"].animation_data.action = act
            tag = an.rsplit("_", 1)[-1]
            fr_ = {"Idle": 30, "Walk": 7, "Run": 4, "Joy": 17, "Fly": 1}.get(tag, length // 3)
            sc.frame_set(fr_)
            pad2 = pad * 3 + Vector((0, 0, 0.12 if tag in ("Joy", "Fly") else 0))
            poses.append(C.shot(sc, (mnb - pad2) / U, (mxb + pad2) / U, os.path.join(MDIR, f"co_tmp_p_{an}.png"),
                                label=f"{tag} · {b['Name']} (image {fr_})", res=(420, 360), samples=28,
                                direction=(0.9, 0.55, 0.3), lens=60))
        sc.frame_set(1)
        rest_pose(b["rig"])
        for o in others:
            o.hide_render = False
        for o in [b["anchor"]]:
            o.hide_render = True
    S.save_grid(close, 4, os.path.join(MDIR, "companions_closeups.png"))
    print("SHEET companions_closeups.png", flush=True)
    S.save_grid(poses, 6, os.path.join(MDIR, "companions_poses.png"))
    print("SHEET companions_poses.png", flush=True)
    for b, dx in xs:
        b["rig"].location.x -= dx - total / 2
        b["anchor"].location.x -= dx - total / 2
    return ["assets/models/companions/companions_sheet.png", "assets/models/companions/companions_closeups.png",
            "assets/models/companions/companions_poses.png"]


# =========================================================================================================
def rbv(p):
    return (p[0] / U, p[2] / U, -p[1] / U)


def num(v):
    return f"{v:.3f}".rstrip("0").rstrip(".") if abs(v) > 1e-9 else "0"


def fr2(x):
    return f"{x:.2f}".replace(".", ",")


PRESTIGE = {  # S, D, L, P, M, Son, I (Art Bible §55)
    "ptarmigan": (1, 1, 0, 0, 0, 0, 0), "ermine": (1, 1, 0, 0, 0, 0, 0), "marmot": (2, 2, 0, 0, 0, 0, 0),
    "owl": (3, 3, 2, 0, 0, 0, 0), "fox": (3, 4, 3, 2, 1, 0, 1), "ember_chamois": (3, 3, 3, 3, 2, 1, 1),
    "aurora_wolf": (4, 4, 4, 3, 3, 2, 2)}
FINISH = {  # cle -> (matiere de la peau, transparence de la peau)
    "aurora_wolf": ("Glass", 0.35)}


def write_finish(res):
    L = ["--!strict",
         "-- finish_companions_studio.luau : GÉNÉRÉ par tools/blender/model_companions.py (ne pas éditer à la main).",
         "-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu. Compagnons (lot B, DEC-097 points 15 et 20).",
         "-- Skill import-blender-roblox §2 bis : PAS de FinishImport. Avant ce script : `Model:ScaleTo(1 / 0.28)` si le modèle",
         "-- arrive à 1 m = 1 stud ; contrôle de la taille sur les MeshParts SANS `_Anchor`. Puis sélectionner les Models et coller",
         "-- ce fichier : demi-tour AUTOMATIQUE si la tête arrive vers +Z (mesuré sur l'os de la table FRONT ; constaté le",
         "-- 2026-12-09 sur les 7 compagnons), pivot au sol au milieu du corps (LookVector = avant), TextureID de la peau, couleurs",
         "-- et matières des pièces, `_Anchor` invisible (pièce fixe), tout ancré et sans collision, AnimationController + Animator",
         "-- (l'Animator est ajouté même si l'AnimationController existe déjà), dossier `Animations` (IDs de la table ANIMS à",
         "-- remplir après l'envoi), repères (Attachments sous `Markers`), attributs Rarity / Ability / EffectBone.",
         "local Selection = game:GetService(\"Selection\")",
         "local TEXTURES: { [string]: string } = {"]
    for r in res:
        L.append(f'\t{r["b"]["model"]} = "", -- rbxassetid:// de {r["b"]["model"]}_Color.png')
    L += ["}", "local KEYS: { [string]: { color: string, material: Enum.Material } } = {"]
    for k in ("Iron", "Light", "Gold", "GoldLight", "Ember", "Aurora"):
        v = KEYS[k]
        L.append(f"\t{k} = {{ color = \"{v[0]}\", material = Enum.Material.{v[1]} }},")
    L += ["}", "local SKIN: { [string]: { material: Enum.Material, transparency: number } } = {"]
    for r in res:
        k = r["b"]["key"]
        if k in FINISH:
            L.append(f"\t{r['b']['model']} = {{ material = Enum.Material.{FINISH[k][0]}, transparency = {FINISH[k][1]} }},")
    L += ["}", "local ANIMS: { [string]: { [string]: string } } = {"]
    for r in res:
        L.append(f"\t{r['b']['model']} = {{ " + ", ".join(f"{a['name'].rsplit('_', 1)[-1]} = \"\"" for a in r["anims"]) + " },")
    L += ["}", "local MARKERS: { [string]: { [string]: Vector3 } } = {"]
    for r in res:
        b = r["b"]
        mk = dict(b["spec"]["markers"])
        mk["Carry"] = b["spec"]["carry"]
        L.append(f"\t{b['model']} = {{ " + ", ".join(f"{n} = Vector3.new({', '.join(num(c) for c in rbv(p))})" for n, p in mk.items()) + " },")
    L += ["}", "local ATTRS: { [string]: { [string]: any } } = {"]
    for r in res:
        b = r["b"]
        bm = b["spec"].get("bone_markers", {})
        eff = ", ".join(f"{n}Bone = \"{bn}\"" for n, bn in bm.items())
        L.append(f"\t{b['model']} = {{ Rarity = \"{b['rarity']}\", Ability = \"{b['cap']}\"" + (", " + eff if eff else "") + " },")
    L += ["}",
          "-- os de repère du sens (tête de l'os le plus loin du centre, en avant ou en arrière) et son Z attendu (studs, tête vers −Z)",
          "local FRONT: { [string]: { bone: string, z: number } } = {"]
    for r in res:
        fb, fz = RF.front_bone(r["b"]["spec"]["bones"])
        L.append(f"\t{r['b']['model']} = {{ bone = \"{fb}\", z = {num(fz)} }},")
    L += ["}"] + RF.luau_orient_fn() + [
          "local n = 0",
          "for _, model in Selection:Get() do",
          "\tif not (model:IsA(\"Model\") and MARKERS[model.Name]) then",
          "\t\tcontinue",
          "\tend",
          "\tlocal name = model.Name"] + RF.luau_anchor_origin() + [
          "\tlocal orient = orientHead(model, FRONT[name].bone, FRONT[name].z, origin)",
          "\tlocal pivot = model:GetPivot() -- repères : origine au sol, au milieu du corps, −Z = avant",
          "\tfor _, p in model:GetDescendants() do",
          "\t\tif p:IsA(\"BasePart\") then",
          "\t\t\tp.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false",
          "\t\t\tlocal key = string.match(p.Name, \"_(%a+)$\") or \"\"",
          "\t\t\tif key == \"Anchor\" then",
          "\t\t\t\tp.Transparency = 1",
          "\t\t\t\tp.CastShadow = false",
          "\t\t\telseif key == \"Skin\" and p:IsA(\"MeshPart\") then",
          "\t\t\t\tp.Color = Color3.new(1, 1, 1)",
          "\t\t\t\tp.Material = Enum.Material.SmoothPlastic",
          "\t\t\t\tif TEXTURES[name] ~= \"\" then",
          "\t\t\t\t\tp.TextureID = TEXTURES[name]",
          "\t\t\t\tend",
          "\t\t\t\tlocal sk = SKIN[name]",
          "\t\t\t\tif sk then",
          "\t\t\t\t\tp.Material = sk.material",
          "\t\t\t\t\tp.Transparency = sk.transparency",
          "\t\t\t\t\tp.CastShadow = false",
          "\t\t\t\tend",
          "\t\t\telseif KEYS[key] then",
          "\t\t\t\tp.Color = Color3.fromHex(KEYS[key].color)",
          "\t\t\t\tp.Material = KEYS[key].material",
          "\t\t\t\tif KEYS[key].material == Enum.Material.Neon then",
          "\t\t\t\t\tp.CastShadow = false",
          "\t\t\t\tend",
          "\t\t\tend",
          "\t\tend",
          "\tend",
          ] + RF.luau_animator() + [
          "\tlocal folder = model:FindFirstChild(\"Animations\") or Instance.new(\"Folder\")",
          "\tfolder.Name = \"Animations\"",
          "\tfolder.Parent = model",
          "\tfor an, id in ANIMS[name] do",
          "\t\tif id ~= \"\" and not folder:FindFirstChild(an) then",
          "\t\t\tlocal a = Instance.new(\"Animation\")",
          "\t\t\ta.Name = an",
          "\t\t\ta.AnimationId = id",
          "\t\t\ta.Parent = folder",
          "\t\tend",
          "\tend",
          "\tif not model:FindFirstChild(\"Markers\") then",
          "\t\tlocal host = Instance.new(\"Part\")",
          "\t\thost.Name = \"Markers\"",
          "\t\thost.Size = Vector3.new(0.2, 0.2, 0.2)",
          "\t\thost.Transparency = 1",
          "\t\thost.Anchored, host.CanCollide, host.CanTouch, host.CanQuery, host.CastShadow = true, false, false, false, false",
          "\t\thost.CFrame = pivot",
          "\t\tfor mk, pos in MARKERS[name] do",
          "\t\t\tlocal att = Instance.new(\"Attachment\")",
          "\t\t\tatt.Name = mk",
          "\t\t\tatt.Position = pos",
          "\t\t\tatt.Parent = host",
          "\t\tend",
          "\t\thost.Parent = model",
          "\tend",
          "\tfor k, v in ATTRS[name] do",
          "\t\tmodel:SetAttribute(k, v)",
          "\tend",
          "\tlocal bones = 0",
          "\tfor _, d in model:GetDescendants() do",
          "\t\tif d:IsA(\"Bone\") then",
          "\t\t\tbones += 1",
          "\t\tend",
          "\tend",
          "\tn += 1",
          "\tprint(`[MET] {name} : {bones} os, {#folder:GetChildren()} animations, texture={TEXTURES[name] ~= \"\"}, sens : {orient}`)",
          "end",
          "print(\"[MET] compagnons finis :\", n)"]
    p = os.path.join(root, "tools", "blender", "finish_companions_studio.luau")
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")
    print("FINISH", os.path.relpath(p, root), flush=True)


def write_fiche(res, renders, blend):
    out = [f"# Fiche d'import : compagnons (lot B de l'échelle des objets de coffre), {TODAY}", "",
           "Statut : **généré, exporté, FBX relus** (exécuté localement dans Blender 5.3). **Rien n'est importé** dans Studio. "
           "L'envoi des modèles, des images et des animations sur le compte du créateur se fera **seulement après son « oui » "
           "pour ce lot** (DEC-025) ; l'agent Art n'importe rien.", "",
           "Décision : DEC-097 points 15 (étape 2a : un compagnon par rareté, une capacité de plus à chaque rareté) et 20 "
           "(capacité pour chaque objet à partir d'Épique). Script : `tools/blender/model_companions.py` ; fichier Blender : `"
           + os.path.relpath(blend, root).replace(os.sep, "/") + "` ; finition : `tools/blender/finish_companions_studio.luau`.", "",
           "Méthode : celle des animaux de décor (Art Bible §57) : lofts d'anneaux, **une MeshPart skinnée** par compagnon avec "
           "une image de couleur 512² peinte par le script, squelette simple, animations par images clés, une par FBX. "
           "Chouette et chamois reprennent la géométrie de `model_animals.py` à la taille compagnon ; marmotte et renard en "
           "reprennent les couleurs mais sont **remodelés à quatre pattes** pour marcher et courir (la marmotte de décor est "
           "dressée, le renard assis). Aucune ressource extérieure.", "",
           "**Leçons du §2 bis appliquées** : tête vers +Y Blender ; **le sens à l'arrivée est mesuré par la finition** (os de "
           "repère de la table `FRONT`), qui fait le demi-tour seulement s'il le faut (import du 2026-12-09 : les 7 compagnons "
           "sont arrivés tête vers +Z) ; une **pièce fixe "
           "`_Anchor`** (boîte invisible au sol, non skinnée) dans chaque FBX pour que le 3D Importer crée la **RootPart** du "
           "squelette même sans socle (le renard de décor, seul sans socle, était arrivé sans RootPart et couché) ; pas de "
           "`FinishImport` (mesure sur les MeshParts sans `_Anchor`).", "",
           "**Esprit de l'aurore : le loup plutôt que l'aigle.** Raisons : (1) en petit, la silhouette du loup (oreilles "
           "dressées, museau, queue en panache) se lit sous tous les angles, alors que les ailes d'un aigle, une fois "
           "translucides, deviennent deux lames fines presque invisibles ; (2) il marche au sol à côté du joueur comme les "
           "autres compagnons, dans le champ de la caméra, au lieu de voler au-dessus de l'avatar, hors du cadre ; (3) sa "
           "capacité (« emmène jusqu'à un ami ou un objectif ») se lit naturellement : il part devant et ouvre le chemin ; "
           "(4) il réutilise le squelette et les animations des quadrupèdes (Idle, Walk, Run, Joy), sans cinquième animation.", "",
           "## Synthèse (mesurée sur les FBX relus)", "",
           "| Modèle | Compagnon | Rareté | Capacité (DEC-097) | Size Studio X × Y × Z (studs, sans `_Anchor`) | Triangles / 2 500 | MeshParts / 6 | Os | Influences max |",
           "|---|---|---|---|---|---|---|---|---|"]
    for r in res:
        b, rr = r["b"], r["rr"]
        x, y, z = r["size"]
        out.append(f"| `{b['model']}` | {b['fr']} | {b['rarity']} | {b['cap']} | {fr2(x)} × {fr2(y)} × {fr2(z)} | {rr['triangles']} | "
                   f"{len(rr['parts'])} | {rr['bones']} | {rr['max_influences']} |")
    tot = sum(r["rr"]["triangles"] for r in res)
    out += ["", f"Total : {tot} triangles pour {len(res)} compagnons. Un seul compagnon suit le joueur à la fois. Y = hauteur ; "
            "Z = longueur (tête vers −Z). Taille réelle des animaux à la taille compagnon : " +
            " ; ".join(r['b']['spec']['real'] for r in res) + ".", "",
            "## Pièces de chaque compagnon", ""]
    for r in res:
        b, rr = r["b"], r["rr"]
        pl = ", ".join(f"`{n}` ({t})" for n, t in rr["parts"].items())
        mk = dict(b["spec"]["markers"])
        mk["Carry"] = b["spec"]["carry"]
        mks = ", ".join(f"`{n}` ({' ; '.join(fr2(c + 0.0) for c in rbv(p))})" for n, p in mk.items())
        out.append(f"- `{b['model']}` : {pl}. Os : {', '.join('`' + bn + '`' for bn in b['bone_names'])}. Repères (studs, "
                   f"repère du pivot) : {mks}.")
    out += ["", "`Carry` : point où le compagnon tient un objet (bout du museau ou du bec : la marmotte qui rapporte une boule "
            "de neige, par exemple). Les repères sont fixes (pose de repos) ; pour un effet qui suit le corps, le code parente "
            "l'émetteur directement à l'os indiqué par l'attribut `<Repère>Bone` (un `Bone` est un Attachment).", "",
            "## Signature de rareté et prestige (Art Bible §55, catégorie « Compagnons »)", "",
            "| Compagnon | Rareté | S/D/L/P/M/Son | Total | Palier | I | Signature visible sur l'animal |", "|---|---|---|---|---|---|---|"]
    sig = {"ptarmigan": "plumage d'hiver naturel (blanc, rectrices noires, caroncule rouge)",
           "ermine": "pelage d'hiver naturel (blanc, bout de queue noir)",
           "marmot": "**écharpe tricotée rouge** à rayures crème, nouée, 2 pans (accessoire textile)",
           "owl": "**lanterne de fer forgé à cœur ambre** pendue au cou, chaînette de fer (fer forgé + lueur chaude)",
           "fox": "**collier d'or et médaille à étoile lumineuse** (`GoldLight`) qui se balance ; scintillement `Glint` sur la médaille",
           "ember_chamois": "**pelage de charbon veiné de braise**, cornes et crinière de braise Neon #E8343F, sabots rougeoyants ; braises (code)",
           "aurora_wolf": "**corps translucide** (verre, transparence 0,35), voiles d'aurore et poussière d'étoiles peints, **crinière `Aurora`** à couleur animée, yeux lumineux"}
    pal = {"Commun": "1–3", "Rare": "4–6", "Épique": "8–10", "Légendaire": "12–14", "Mythique": "15–17", "Divine": "18–22"}
    for r in res:
        b = r["b"]
        s, d, l, p, m, so, i = PRESTIGE[b["key"]]
        out.append(f"| {b['fr']} | {b['rarity']} | {s}/{d}/{l}/{p}/{m}/{so} | {s + d + l + p + m + so} | {pal[b['rarity']]} | {i} | {sig[b['key']]} |")
    out += ["", "Ordre tenu : Commun 2 < Rare 4 < Épique 8 < Légendaire 13 < Mythique 15 < Divine 20. **M (mouvement)** ne "
            "compte pas la marche des compagnons (usage de base, comme s'asseoir sur un banc) : il note un mouvement **en plus** "
            "(médaille qui se balance, braises qui palpitent, couleur de l'aurore qui parcourt la crinière). Épique et en dessous : "
            "M = 0, aucune particule (§55.3).", "",
            "## Animations (une par fichier FBX)", "",
            "| Animation | Fichier | Durée | Images (relues) | Boucle |", "|---|---|---|---|---|"]
    for r in res:
        for a in r["anims"]:
            loop = "non (une fois)" if a["name"].endswith("_Joy") else "oui"
            out.append(f"| `{a['name']}` | `{a['file']}` | {fr2(a['seconds'])} s ({a['length']} images à 30 i/s) | {a['frames']} | {loop} |")
    out += ["", "- `Idle` : respiration, tête qui regarde à droite puis à gauche, oreilles, queue (chouette : clignement).",
            "- `Walk` : pas en séquence latérale (oiseaux : dandinement, pattes alternées) ; `Run` : galop (renard, loup, chamois) "
            "ou bonds (hermine, marmotte ; oiseaux : petits bonds ailes entrouvertes).",
            "- `Joy` : deux bonds sur place, queue qui fouette, tête levée (oiseaux : en battant des ailes). Priorité Action, une fois.",
            "- `Fly` (lagopède, chouette) : vol battu en boucle, pattes repliées ; **aucun déplacement dans l'animation** : le code "
            "porte l'oiseau en l'air (hauteur et trajectoire).",
            "- Rotations d'os seulement, plus la hauteur de `Root` (rebond, bonds) : pas d'échelle animée. Vitesse de lecture de "
            "`Walk` et `Run` à régler par le code sur la vitesse réelle du compagnon.", "",
            "## Procédure d'import (Studio Director, après le « oui » du créateur)", "",
            f"1. Envoyer les {len(res)} images `assets/textures/companions/MET_Companion_*_Color.png` (type Image) et noter les IDs dans "
            "la table `TEXTURES` de `finish_companions_studio.luau`.",
            f"2. Envoyer les {len(res)} modèles `assets/models/companions/<clé>.fbx` (type Model, un envoi chacun), insérer dans "
            "`MET_ImportStaging`. **Pas de `FinishImport`** : `ScaleTo(1 / 0,28)` si le modèle arrive à 1 m = 1 stud, contrôle de la "
            "taille sur les MeshParts **sans** `_Anchor` (tableau ci-dessus, ± 2 %). **Pas de demi-tour à la main** : la finition "
            "le fait si l'os de repère est du mauvais côté (sortie « sens : … ») ; contrôle visuel quand même, tête vers −Z. "
            "Vérifier qu'une RootPart existe ; sinon, translation seule puis rotation autour d'un point choisi (§2 bis).",
            f"3. Envoyer les {sum(len(r['anims']) for r in res)} animations `anim_<clé>_<action>.fbx` (type **Animation**, directement par "
            "Open Cloud), coller les IDs dans la table `ANIMS`, puis sélectionner les modèles et coller le script : sortie "
            "`[MET] <nom> : n os, n animations, texture=true` par modèle.",
            "4. Contrôle des animations en Édition : `KeyframeSequenceProvider:GetKeyframeSequenceAsync` (noms des Poses = noms des "
            "os), `Animator:LoadAnimation` + `Animator:StepAnimations` (`Length > 0`).",
            "5. Rangement : `ReplicatedStorage.MET_Assets.Companions.<Modèle>`. Captures en qualité haute et basse, éclairage "
            "Realistic, à côté d'un avatar (`adaptations-roblox-realisme` §5).", "",
            "## À vérifier à l'import (non vérifié ici)", "",
            "- **Plusieurs MeshParts skinnées sur un même squelette** (marmotte non concernée ; chouette : lanterne ; renard : collier "
            "et médaille ; chamois : braise ; loup : crinière) : première fois dans le projet (les animaux de décor n'avaient qu'une "
            "MeshPart skinnée). À vérifier sur le renard avant les autres. Repli : coller l'accessoire à l'os par une "
            "`RigidConstraint` (pièces rigides) dans la finition.",
            "- La RootPart créée grâce à `_Anchor` (comportement constaté avec les socles des animaux de décor, pas encore avec une "
            "boîte seule).",
            "- Le loup en `Glass` transparent sur un maillage skinné texturé : rendu en qualité basse (le verre devient opaque et "
            "plat) ; repli : `SmoothPlastic`, transparence 0,25 et crinière Neon.", "",
            "## Pour le Lead et ui-ux (rien de codé ici)", "",
            "- Suivi : un seul compagnon actif, à 4 à 6 studs derrière l'avatar, sur le côté ; les oiseaux peuvent voler (`Fly`) à "
            "hauteur d'épaule. Aucune collision (tout est sans collision), ancré et déplacé par `PivotTo`, ou désancré avec "
            "`AlignPosition` / `AlignOrientation` sur la RootPart.",
            "- Effets proposés (budget §55.3) : `Glint` sur la médaille du renard (os `Medal`) ; braises (20 particules au plus) sur "
            "le chamois (os `Spine`) ; poussière de cristal sur le loup (os `Spine`) et couleur de la pièce `_Aurora` qui parcourt "
            "les 7 clés (§47.2). La lanterne de la chouette (« éclaire la nuit ») : **aucune PointLight n'est posée par l'Art** "
            "(DEC-082) ; une lumière pour le seul compagnon du joueur est une décision du Lead (repère `LightPoint`, os `Body`).",
            "- Capacités (DEC-097 points 14, 15, 20) : hors course seulement, jamais d'effet sur l'argent, la recette, la réputation "
            "ni l'XP.", "",
            "## Planches", ""]
    for p in renders:
        out.append(f"- `{p}`")
    out += ["", "## Limites", "",
            "- Rien d'importé, aucune capture Studio ; animations vérifiées seulement dans Blender (poses clés sur "
            "`companions_poses.png`).",
            "- Pelage et plumage peints (image 512², bruit de poil) ; pas de poils en géométrie, pas de carte de normales (budget PS5).",
            "- Ailes des oiseaux : une seule pièce rigide par aile (pas de plumes séparées) ; ouvertes en vol, elles restent courtes "
            "(style réaliste stylisé). Le contact des pattes avec le sol est approché (pas de cinématique inverse).",
            "- Aucun son (à proposer par ui-ux et le son : cri bref à la joie, battements d'ailes, crépitement du chamois, carillon de "
            "l'aurore, §55.6)."]
    p = os.path.join(root, "docs", "reports", f"import-compagnons-{TODAY}.md")
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out) + "\n")
    print("FICHE", os.path.relpath(p, root), flush=True)


if __name__ == "__main__":
    res, renders, blend = main()
    if not ONLY:
        write_finish(res)
        write_fiche(res, renders, blend)
    print(f"COMPANIONS_DONE models={len(res)} ok={all(r['ok'] for r in res)} tris={sum(r['rr']['triangles'] for r in res)}", flush=True)
