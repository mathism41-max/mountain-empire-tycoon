# model_collection_lotM2.py : COLLECTION V7, LOT M2 : GadgetCompass, LauncherEmber, LauncherAurora, SnowmobileAurora
# (ids de src/shared/Config/Catalog.luau ; statut de depart : docs/reports/art-collection-v6-audit-2026-12-09.md ;
# commande du Studio Director du 2026-12-10, meme methode et memes controles que le lot M1).
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main, rien telecharge,
# aucune IA generative, aucune ressource exterieure, rien copie d'un autre jeu, aucune marque ni texte (DEC-050).
# Usage : blender --background --factory-startup --python tools/blender/model_collection_lotM2.py -- <racine> [--no-render]
# Produit : assets/blender/collection/collection_lotM2.blend, assets/models/collection/<fichier>.fbx (+ _parts.json),
#   planches assets/models/collection/collection_lotM2_sheet.png et collection_lotM2_porte.png,
#   cartes 512 x 512 a fond transparent assets/icons/collection/<Id>.png (4 objets),
#   tools/blender/finish_collection_lotM2_studio.luau, docs/reports/import-collection-lotM2-<date>.md
#
# METHODE DES KITS (DEC-084) : 3 FBX pour 4 objets.
#  - MET_Collection_LauncherMythKit (kit d'ORNEMENTS) : groupes `Ember` (couronne de flammes, crete, lisere) et `Aurora`
#    (ailes de cristal, aureole et soleil d'or, ruban d'aurore). La finition clone le kit du lot 3
#    (MET_Collection_LauncherKit, memes MeshId : aucun nouvel envoi du corps), retire `Noel` et `_Anchor`, recolore
#    (LauncherEmber : corps d'obsidienne, fer forge en braise Neon ; LauncherAurora : nacre, or, cristal) et ajoute le
#    groupe d'ornements de la variante (meme pivot : boite `_Anchor` symetrique autour du pivot du kit du lot 3).
#  - MET_Collection_GadgetCompass : objet complet (boussole de braise, aiguille separee pour le code).
#  - MET_Collection_SnowmobileAurora : HABILLAGE de MET_Vehicle_Snowmobile (meme pivot : meme boite `_Anchor`, attribut
#    OverlayOf) : ruban d'aurore sur les flancs, ailes de cristal, arete, soleil et spatules d'or. Le corps de la motoneige
#    est recolore par le code (Config/Snowmobile.Skins.SnowmobileAurora : couleurs proposees dans la fiche).
import bpy, sys, os, math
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
SLUG = "collection_lotM2"

KEYS = {
    "Ember": ("E8343F", "Neon", 0.30, 0.0, False, "braise Mythique : lisere Neon rouge brillant (Art Bible §55.2)"),
    "Fire": ("FF8A3A", "Neon", 0.30, 0.0, False, "coeur de braise (reprise du lot M1) : pierres du lance-boules de braise"),
    "LacquerRed": ("A3161F", "SmoothPlastic", 0.20, 0.0, False, "laque rouge brillante (Mythique) : flammes, boitier de la boussole"),
    "Obsidian": ("1A1617", "SmoothPlastic", 0.20, 0.0, False, "obsidienne brillante : corps du lance-boules de braise, cadran"),
    "Pearl": ("F4EEDD", "SmoothPlastic", 0.25, 0.0, False, "nacre creme lumineuse (Divin, §47.3) : corps du lance-boules de l'aurore"),
    "Gold": ("E2B03C", "Metal", 0.30, 1.0, False, "or (reprise des lots K, 2, 3 et M1)"),
    "GoldDark": ("B8862B", "Metal", 0.35, 1.0, False, "or sombre (reprise du lot 3) : mecanique du lance-boules de l'aurore"),
    "Crystal": ("BFE9FF", "Ice", 0.10, 0.0, False, "cristal de glace (reprise) : Transparency 0,25"),
    "Aurora": ("59E8B5", "Neon", 0.30, 0.0, False, "piece de l'aurore (Divin) : couleur animee par le code, 7 cles §47.2"),
}
S.register_keys(KEYS)
TRANSP = {"Crystal": 0.25}
EMIT = {"Ember": ("E8343F", 1.3), "Fire": ("FF8A3A", 1.25), "Aurora": ("59E8B5", 1.4), "Light": ("FFB65C", 1.3),
        "GemViolet": ("9650C8", 1.3), "GoldLight": ("FFD27A", 1.3), "AuroraLight": ("B5E8CF", 1.3)}
RAINBOW = ["F0C85A", "F6C3A0", "EFB3C8", "CDB8EE", "A9D3F2", "B5E8CF", "F0C85A"]
# couleurs d'apercu des cles des FBX relus (lot 3, vehicules) absentes de KEYS
BASE_COL = {"Pine": ("C99A5B", "Wood"), "Iron": ("2A2D33", "Metal"), "Forged": ("2A2D33", "Metal"),
            "GemViolet": ("9650C8", "Neon"), "Red": ("C8282E", "SmoothPlastic"), "Steel": ("8A9098", "Metal"),
            "Rubber": ("1E1E22", "SmoothPlastic"), "Glass": ("9FB8C8", "Glass"), "Light": ("FFB65C", "Neon"),
            "AuroraLight": ("B5E8CF", "Neon"), "Lacquer": ("1B2A4E", "SmoothPlastic")}

LAUNCHER_FBX = "assets/models/collection/launcherkit.fbx"     # lot 3 (kit du lance-boules, NON modifie)
SNOWMOBILE_FBX = "assets/models/vehicles/snowmobile.fbx"       # MET_Vehicle_Snowmobile (importe, v370)
ZB = 1.05                       # axe du canon du kit du lot 3 (studs, repere du script du lot 3)
KIT_C = Vector((0, 0.165, 0))   # decalage applique par finalize() du lot 3 (centre de la boite d'origine)
GRIP_KIT = Vector((0, -0.205, 0.40)) - KIT_C


def kit_box(rel, part):
    """Boite (studs Blender) d'une piece d'un FBX du depot : sert a caler les ornements et les habillages."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(root, rel), axis_forward="-Z", axis_up="Y")
    new = [o for o in bpy.data.objects if o not in before]
    bpy.context.view_layer.update()
    out = {}
    for o in new:
        if o.type == "MESH":
            pts = [o.matrix_world @ v.co / U for v in o.data.vertices]
            out[o.name.split(".")[0].rsplit("_", 1)[-1]] = (Vector([min(p[i] for p in pts) for i in range(3)]),
                                                            Vector([max(p[i] for p in pts) for i in range(3)]))
    for o in new:
        bpy.data.objects.remove(o, do_unlink=True)
    return out[part]


# Boites de reference relues AVANT la construction (la scene est videe ensuite par run_pipeline)
K.reset_scene()
LK_BOX = kit_box(LAUNCHER_FBX, "Anchor")
SM_BOX = kit_box(SNOWMOBILE_FBX, "Anchor")
SM_LIGHT = kit_box(SNOWMOBILE_FBX, "Light")
assert (SM_LIGHT[0] - Vector((-0.73, 4.35, 1.72))).length < 0.02, f"motoneige : phares deplaces {SM_LIGHT}"
print(f"REF launcherkit anchor={tuple(round(c, 3) for c in LK_BOX[0])}..{tuple(round(c, 3) for c in LK_BOX[1])} "
      f"snowmobile anchor={tuple(round(c, 3) for c in SM_BOX[0])}..{tuple(round(c, 3) for c in SM_BOX[1])}", flush=True)


# =========================================================================================================
# Outils geometriques (studs Blender, +Y = avant = -Z Roblox) : repris du lot M1
def normalize(a):
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for b in a.bms.values():
        for v in b.verts:
            for i in range(3):
                lo[i], hi[i] = min(lo[i], v.co[i]), max(hi[i], v.co[i])
    sh = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
    for b in a.bms.values():
        for v in b.verts:
            v.co -= sh
    return sh


def sym_anchor(a, box, shift=Vector()):
    """Decale tout de -shift puis pose `_Anchor` : boite symetrique autour de l'origine en X et Y (de 0 en Z), au moins
    aussi grande que `box` (boite du modele de base) : le pivot de FinishImport tombe sur celui du modele de base."""
    hx = max(abs(box[0].x), abs(box[1].x))
    hy = max(abs(box[0].y), abs(box[1].y))
    hz = box[1].z
    for b in a.bms.values():
        for v in b.verts:
            v.co -= shift
            hx, hy, hz = max(hx, abs(v.co.x)), max(hy, abs(v.co.y)), max(hz, v.co.z)
            assert v.co.z > -1e-4, "ornement sous le pivot"
    a.group = None
    V.anchor(a, (-hx, -hy, 0.0), (hx, hy, hz))
    return hx, hy, hz


def _frames(pts, closed=False):
    n = len(pts)
    T = []
    for i in range(n):
        if closed:
            t = pts[(i + 1) % n] - pts[i - 1]
        elif i == 0:
            t = pts[1] - pts[0]
        elif i == n - 1:
            t = pts[-1] - pts[-2]
        else:
            t = pts[i + 1] - pts[i - 1]
        T.append(t.normalized())
    ref = Vector((0, 0, 1)) if abs(T[0].z) < 0.9 else Vector((1, 0, 0))
    N = [T[0].cross(ref).normalized()]
    for i in range(1, n):
        m = N[-1] - T[i] * N[-1].dot(T[i])
        if m.length < 1e-6:
            m = T[i].orthogonal()
        N.append(m.normalized())
    B = [T[i].cross(N[i]) for i in range(n)]
    return T, N, B


def tube(a, key, pts, r, seg=6, caps=True, closed=False, smooth=True, twist=0.0):
    pts = [Vector(p) for p in pts]
    n = len(pts)
    T, N, B = _frames(pts, closed)
    verts, faces = [], []
    for i, p in enumerate(pts):
        rr = r(i / max(1, n - 1)) if callable(r) else r
        for j in range(seg):
            t = twist + 2 * math.pi * j / seg
            verts.append(tuple(p + (N[i] * math.cos(t) + B[i] * math.sin(t)) * rr))
    for i in range(n if closed else n - 1):
        i2 = (i + 1) % n
        for j in range(seg):
            j2 = (j + 1) % seg
            faces.append((i * seg + j, i * seg + j2, i2 * seg + j2, i2 * seg + j))
    if caps and not closed:
        faces.append(tuple(reversed(range(seg))))
        faces.append(tuple(range((n - 1) * seg, n * seg)))
    a.faces(key, verts, faces, smooth=smooth)


def ring(a, key, c, axis_m, R_, r, n=12, seg=4):
    """Tore (n points, section seg) de rayon R_ dans le plan XY local de axis_m (matrice 3x3), centre c."""
    c = Vector(c)
    pts = [c + axis_m @ Vector((R_ * math.cos(2 * math.pi * i / n), R_ * math.sin(2 * math.pi * i / n), 0)) for i in range(n)]
    tube(a, key, pts, r, seg=seg, closed=True)


def lathe(a, key, prof, seg, Mx=None, smooth=True):
    Mx = Mx or Matrix.Identity(4)
    verts, rings = [], []
    for r_, z in prof:
        if r_ < 1e-6:
            rings.append([len(verts)])
            verts.append(tuple(Mx @ Vector((0, 0, z))))
        else:
            idx = []
            for j in range(seg):
                t = 2 * math.pi * j / seg
                idx.append(len(verts))
                verts.append(tuple(Mx @ Vector((r_ * math.cos(t), r_ * math.sin(t), z))))
            rings.append(idx)
    faces = []
    for A, Bq in zip(rings, rings[1:]):
        if len(A) == 1 and len(Bq) == 1:
            continue
        for j in range(seg):
            j2 = (j + 1) % seg
            if len(A) == 1:
                faces.append((A[0], Bq[j2], Bq[j]))
            elif len(Bq) == 1:
                faces.append((A[j], A[j2], Bq[0]))
            else:
                faces.append((A[j], A[j2], Bq[j2], Bq[j]))
    if len(rings[0]) > 1:
        faces.append(tuple(reversed(rings[0])))
    if len(rings[-1]) > 1:
        faces.append(tuple(rings[-1]))
    a.faces(key, verts, faces, smooth=smooth)


def diamond(a, key, c, sx, sy, sz, Mx=None):
    c = Vector(c)
    P = [(sx, 0, 0), (-sx, 0, 0), (0, sy, 0), (0, -sy, 0), (0, 0, sz), (0, 0, -sz)]
    if Mx is not None:
        P = [tuple(Mx.to_3x3() @ Vector(p)) for p in P]
    a.hull(key, [tuple(c + Vector(p)) for p in P])


def feather(a, key, root_, d, L, w, t, side):
    """Plume plate (losange epais, 8 triangles) : de root_ selon d (unitaire), largeur w dans le plan de l'aile."""
    root_, d, side = Vector(root_), Vector(d).normalized(), Vector(side).normalized()
    n = d.cross(side).normalized()
    m = root_ + d * L * 0.42
    a.hull(key, [tuple(root_), tuple(root_ + d * L), tuple(m + side * w), tuple(m - side * w), tuple(m + n * t),
                 tuple(m - n * t)])


def flame_fin(a, key, y0, z0, s, t=0.045):
    """Aileron en langue de flamme (convexe) dans le plan YZ, couche vers l'arriere ; s = echelle."""
    prof = [(0.0, 0.0), (0.42, 0.0), (0.2, 0.22), (-0.06, 0.42), (-0.16, 0.5)]
    pts = []
    for (y, z) in prof:
        th = t * (1 - 0.7 * z / 0.5)
        for x in (-th, th):
            pts.append((x, y0 + y * s, z0 + z * s))
    a.hull(key, pts)


def sun(a, key, c, Mx, R_, n_rays=8, r_tube=0.035, ray=(0.22, 0.14), w=0.05):
    """Soleil d'or (cadre a rayons des Divins, Art Bible §47.3) : anneau + rayons alternes, dans le plan XY de Mx."""
    c = Vector(c)
    ring(a, key, c, Mx, R_, r_tube, n=12, seg=4)
    for i in range(n_rays):
        t = 2 * math.pi * i / n_rays + math.pi / n_rays
        d = Mx @ Vector((math.cos(t), math.sin(t), 0))
        nrm = Mx @ Vector((-math.sin(t), math.cos(t), 0))
        z = Mx @ Vector((0, 0, 1))
        L = ray[0] if i % 2 == 0 else ray[1]
        p = c + d * (R_ + r_tube)
        a.hull(key, [tuple(p + nrm * w), tuple(p - nrm * w), tuple(p + z * 0.025), tuple(p - z * 0.025), tuple(p + d * L)])


# =========================================================================================================
# 1. KIT D'ORNEMENTS DU LANCE-BOULES (LauncherMythKit) : repere du script du lot 3 (canon selon +Y a z = ZB, bouche a
#    y = 1,80), decale de KIT_C a la fin (meme decalage que finalize() du lot 3), puis boite `_Anchor` symetrique.
def b_launcher_myth(a):
    ax = Vector((0, 0, ZB))
    # ---- groupe Ember (LauncherEmber, Mythique) : couronne de flammes a la bouche, crete de flammes, lisere de braise
    a.group = "Ember"
    for k in range(6):                                                      # 6 langues de laque rouge (exterieur)
        th = 2 * math.pi * k / 6 + math.pi / 6
        pts = []
        for i in range(6):
            t = i / 5
            r_ = 0.40 + 0.20 * math.sin(math.pi * 0.85 * t) - 0.06 * t
            tt = th + 0.45 * t                                              # torsion : la flamme tourbillonne
            pts.append(ax + Vector((r_ * math.cos(tt), 1.74 + 0.48 * t, r_ * math.sin(tt) + 0.10 * t * t)))
        tube(a, "LacquerRed", pts, lambda t: 0.075 * (1 - t) + 0.008, seg=4, caps=True)
    for k in range(6):                                                      # 6 langues de braise (interieur, Neon)
        th = 2 * math.pi * k / 6
        pts = []
        for i in range(5):
            t = i / 4
            r_ = 0.30 + 0.08 * math.sin(math.pi * t)
            tt = th + 0.5 * t
            pts.append(ax + Vector((r_ * math.cos(tt), 1.76 + 0.30 * t, r_ * math.sin(tt))))
        tube(a, "Ember", pts, lambda t: 0.05 * (1 - t) + 0.006, seg=3, caps=True)
    # crete : 3 ailerons en langue de flamme sur le canon, et un panache sur la crosse
    for (y0, s) in ((1.05, 0.75), (0.68, 0.95), (0.30, 1.1)):
        flame_fin(a, "LacquerRed", y0, ZB + 0.25, s)
    flame_fin(a, "LacquerRed", -1.28, ZB + 0.12, 0.85)
    # lisere de braise : une ligne Neon de chaque cote du canon (de la garde a la bouche)
    for sx in (-1, 1):
        tube(a, "Ember", [ax + Vector((sx * 0.283, y, -0.02)) for y in (0.30, 0.95, 1.52)], 0.022, seg=3, caps=True)
    # ---- groupe Aurora (LauncherAurora, Divin) : ailes de cristal, aureole et soleil d'or, ruban d'aurore
    a.group = "Aurora"
    for sx in (-1, 1):
        root_ = Vector((sx * 0.36, -0.30, ZB + 0.22))
        for k in range(6):
            phi = R(18 + 11 * k)
            d = Vector((sx * 0.42, -math.cos(phi), math.sin(phi)))
            L = 1.05 - 0.09 * k
            side = Vector((0, math.sin(phi), math.cos(phi)))
            feather(a, "Crystal", root_ + Vector((sx * 0.02 * k, 0, 0)), d, L, 0.10, 0.025, side)
        a.uvsphere("Gold", 0.10, tuple(root_), seg=8, rings=5)
    # aureole d'or au-dessus du boitier (horizontale) et soleil d'or autour du tromblon (plan perpendiculaire au canon)
    ring(a, "Gold", (0, -0.25, ZB + 0.80), Matrix.Identity(3), 0.30, 0.032, n=14, seg=4)
    a.cyl("Gold", 0.025, 0.40, (0, -0.25, ZB + 0.36), seg=4, caps=False)                       # tige de l'aureole
    rx = Matrix.Rotation(R(-90), 3, "X")                                                       # plan XZ : face vers +Y
    sun(a, "Gold", (0, 1.62, ZB), rx, 0.50, n_rays=8, r_tube=0.035, ray=(0.24, 0.15))
    for sx in (-1, 1):                                                                         # 2 rayons qui tiennent le soleil
        tube(a, "Gold", [(sx * 0.33, 1.62, ZB), (sx * 0.46, 1.62, ZB)], 0.03, seg=4, caps=False)
    # ruban d'aurore : spirale autour du canon (2 tours), une seule piece `_Aurora`
    pts = []
    NR = 24
    for i in range(NR + 1):
        t = i / NR
        th = 2 * math.pi * 2.0 * t + math.pi / 2
        pts.append(ax + Vector((0.325 * math.cos(th), 0.30 + 1.18 * t, 0.325 * math.sin(th))))
    T, N, B = _frames([Vector(p) for p in pts])
    verts, faces = [], []
    for i, p in enumerate(pts):
        rad = (Vector(p) - ax - Vector((0, Vector(p).y, 0))).normalized()          # normale au canon
        along = T[i]
        wdir = along.cross(rad).normalized()
        w = 0.085 * min(1.0, 4 * min(i, NR - i) / NR + 0.25)
        for (u, v) in ((-w, 0.0), (w, 0.0), (w, 0.022), (-w, 0.022)):
            verts.append(tuple(Vector(p) + wdir * u + rad * v))
    for i in range(NR):
        for j in range(4):
            j2 = (j + 1) % 4
            faces.append((i * 4 + j, i * 4 + j2, (i + 1) * 4 + j2, (i + 1) * 4 + j))
    faces += [(3, 2, 1, 0), (NR * 4, NR * 4 + 1, NR * 4 + 2, NR * 4 + 3)]
    a.faces("Aurora", verts, faces, smooth=True)
    hx, hy, hz = sym_anchor(a, LK_BOX, KIT_C)
    s = lambda p: tuple(Vector(p) - KIT_C)
    hosts = {"ember": {"Ember_1": (s((0, 2.05, ZB)), None), "Ember_2": (s((0, 0.75, ZB + 0.65)), None)},
             "aurora": {"Glint": (s((0, -0.25, ZB + 0.80)), None), "Glint_2": (s((0, 1.62, ZB)), None),
                        "Dust_L": (s((-1.0, -1.0, ZB + 0.75)), None), "Dust_R": (s((1.0, -1.0, ZB + 0.75)), None)}}
    INFO_KIT["hosts"] = hosts
    INFO_KIT["anchor"] = (hx, hy, hz)
    return dict(cols=V.Cols(), markers={}, transp=dict(TRANSP), attrs={"CollectionKit": "true"}, groups_doc=[
        "**Kit d'ornements, pas un objet de la collection** (attribut `CollectionKit`) : la finition en tire "
        "`LauncherEmber` et `LauncherAurora` en clonant `MET_Collection_LauncherKit` (lot 3, **mêmes MeshId**, aucun "
        "nouvel envoi du corps), puis en y ajoutant le groupe d'ornements de la variante (mêmes MeshId que ce kit).",
        "Même pivot que le kit du lot 3 : boîte `_Anchor` symétrique autour du pivot (X ± "
        f"{V.fr(round(hx, 2))}, Y ± {V.fr(round(hy, 2))}, Z 0 à {V.fr(round(hz, 2))} studs Blender), ornements posés dans "
        "le repère du script du lot 3 (canon selon +Y, axe à 1,05 stud).",
        "Groupe `Ember` (LauncherEmber, Mythique) : **couronne de 6 flammes** de laque rouge (`LacquerRed`) torsadées à "
        "la bouche, 6 langues intérieures de braise (`Ember`, Neon), **crête de 3 ailerons en flamme** sur le canon et un "
        "panache sur la crosse (`LacquerRed`), **liseré de braise** de chaque côté du canon (`Ember`).",
        "Groupe `Aurora` (LauncherAurora, Divin) : **ailes de cristal** (2 × 6 plumes, `Crystal`, Transparency 0,25) "
        "nées des médaillons, **auréole d'or** au-dessus du boîtier, **soleil d'or** à 8 rayons autour du tromblon "
        "(`Gold`) ; **une seule pièce `_Aurora`** : ruban en spirale (2 tours) autour du canon.",
        "Repères des variantes (Parts séparées posées par la finition) : `Embers` (`Ember_1` bouche, `Ember_2` crête) ; "
        "`Glint` (`Glint` auréole, `Glint_2` soleil) et `Dust` (`Dust_L`, `Dust_R` bouts d'ailes)."])


INFO_KIT = {}


# =========================================================================================================
# 2. BOUSSOLE DE BRAISE (GadgetCompass, Mythique, Gadget) : boitier de savonnette en laque rouge, couvercle ouvert a 105°
#    (embleme de flamme en braise a l'interieur), lunette, charniere, belière et rose des vents d'or, cadran
#    d'obsidienne, aiguille de braise SEPAREE (groupe `Needle`, pivot `NeedlePivot` : le code la tourne vers la cible).
def b_compass(a):
    H = 0.24                                                                 # dessus du boitier
    lathe(a, "LacquerRed", [(0, 0), (0.44, 0), (0.53, 0.045), (0.565, 0.12), (0.545, 0.2), (0.5, H), (0.47, H)], 16)
    a.cyl("Obsidian", 0.47, 0.012, (0, 0, H - 0.005), seg=16)                # cadran
    ring(a, "Gold", (0, 0, H + 0.005), Matrix.Identity(3), 0.5, 0.035, n=16, seg=4)          # lunette
    ring(a, "Ember", (0, 0, 0.125), Matrix.Identity(3), 0.566, 0.022, n=18, seg=3)          # lisere de braise du flanc
    # rose des vents d'or (etoile a 8 branches, plate, au-dessus du cadran)
    zr = H + 0.012
    vs = [(0, 0, zr)]
    for i in range(16):
        t = 2 * math.pi * i / 16 + math.pi / 2
        rr = (0.38 if i % 4 == 0 else 0.24) if i % 2 == 0 else 0.07
        vs.append((rr * math.cos(t), rr * math.sin(t), zr))
    a.faces("Gold", vs, [(0, 1 + i, 1 + (i + 1) % 16) for i in range(16)])
    a.cyl("Gold", 0.045, 0.09, (0, 0, zr), seg=6)                            # pivot de l'aiguille
    # charniere (arriere, -Y) et beliere (avant, +Y)
    a.cyl("Gold", 0.055, 0.32, (-0.16, -0.575, 0.2), rot=(0, R(90), 0), seg=6)
    a.cyl("Gold", 0.05, 0.11, (0, 0.55, 0.12), rot=(R(-90), 0, 0), seg=6)
    ring(a, "Gold", (0, 0.76, 0.12), Matrix.Rotation(R(90), 3, "Y"), 0.11, 0.028, n=10, seg=4)
    # couvercle ouvert a 105° autour de la charniere : dome de laque, rebord d'or, embleme de flamme en braise
    hinge = Vector((0, -0.575, 0.2))
    Mo = (Matrix.Translation(hinge) @ Matrix.Rotation(R(105), 4, "X") @ Matrix.Translation(-hinge)
          @ Matrix.Translation((0, 0, 0.26)))
    lathe(a, "LacquerRed", [(0, 0), (0.47, 0), (0.545, 0.02), (0.56, 0.07), (0.5, 0.13), (0.3, 0.17), (0, 0.18)], 16, Mx=Mo)
    ring(a, "Gold", tuple(Mo @ Vector((0, 0, 0.0))), Mo.to_3x3(), 0.47, 0.025, n=16, seg=3)
    flame = [(0, -0.26), (0.15, -0.12), (0.14, 0.06), (0.05, 0.2), (0, 0.32), (-0.07, 0.16), (-0.14, 0.02), (-0.12, -0.14)]
    pts = []
    for (x, y) in flame:
        for z in (-0.004, -0.02):
            pts.append(tuple(Mo @ Vector((x, y, z))))
    a.hull("Ember", pts)
    # aiguille (groupe Needle) : losange plat, pointe nord vers +Y
    a.group = "Needle"
    zn = zr + 0.07
    a.hull("Ember", [(0, 0.36, zn), (0, -0.26, zn), (0.065, 0.0, zn), (-0.065, 0.0, zn), (0, 0.0, zn + 0.025),
                     (0, 0.0, zn - 0.018)])
    a.group = None
    markers = {"Grip": ((0, 0.0, 0.0), (0, 1, 0)), "NeedlePivot": ((0, 0, zn), (0, 1, 0)),
               "Ember_1": ((0, 0.1, 0.55), None), "Ember_2": (tuple(Mo @ Vector((0, 0.05, -0.05))), None)}
    sh = normalize(a)
    markers = {k: (tuple(Vector(p) - sh), look) for k, (p, look) in markers.items()}
    return dict(cols=V.Cols(), markers=markers, sep_hosts={"Ember": "Embers"}, avatar_at=None,
                attrs={"HoldAttach": '"RightGripAttachment"'}, groups_doc=[
        "Boussole de savonnette de 1,1 stud : **boîtier et couvercle de laque rouge brillante** (`LacquerRed`), "
        "couvercle **ouvert à 105°** (intérieur tourné vers l'avant), **lunette, charnière, bélière et rose des vents "
        "à 8 branches d'or** (`Gold`), cadran d'**obsidienne** (`Obsidian`).",
        "Signature Mythique : **liseré de braise** autour du flanc et **flamme de braise** incrustée dans le couvercle "
        "(`Ember`, Neon) ; braises aux repères `Ember_1` et `Ember_2` (Part séparée `Embers`).",
        "Groupe `Needle` : **aiguille de braise** (`Ember`, Neon), pièce séparée ; le code la tourne autour de l'axe "
        "vertical du repère `NeedlePivot` vers la cible (capacité `Compass`, 3 cibles).",
        "Repères : `Grip` (dessous du boîtier, regard vers la bélière) = main droite (`RightGripAttachment`, comme la "
        "baguette du lot M1) ; `NeedlePivot`."])


# =========================================================================================================
# 3. HABILLAGE DE LA MOTONEIGE DE L'AURORE (SnowmobileAurora, Divin, Ride) : repere du FBX de MET_Vehicle_Snowmobile
#    (avant +Y, sol a z = 0, meme boite `_Anchor`). Capot : sections (y, demi-largeur, haut) du script
#    model_vehicles_station.py (1,3 / 1,55 / 2,8 ; 2,6 / 1,6 / 2,85 ; 4,2 / 1,35 / 2,3 ; 4,9 / 0,7 / 1,6).
def lerp_tab(tab, y):
    tab = sorted(tab)
    if y <= tab[0][0]:
        return tab[0][1]
    for (y0, v0), (y1, v1) in zip(tab, tab[1:]):
        if y <= y1:
            return v0 + (v1 - v0) * (y - y0) / (y1 - y0)
    return tab[-1][1]


HOOD_TOP = [(1.3, 2.8), (2.6, 2.85), (4.2, 2.3), (4.9, 1.6)]
FLANK_X = [(0.6, 1.66), (1.3, 1.66), (2.6, 1.61), (3.6, 1.51), (4.2, 1.36), (4.55, 1.04)]   # capot / jupe, le plus large


def b_snowmobile_aurora(a):
    # ruban d'aurore sur chaque flanc (une seule piece `_Aurora`) : bande qui ondule de la calandre au repose-pied, et
    # se releve en virgule a l'arriere
    verts, faces = [], []
    for sx in (-1, 1):
        n = 16
        base = len(verts)
        for i in range(n):
            t = i / (n - 1)
            y = 4.55 - 3.75 * t
            x = sx * (lerp_tab(FLANK_X, y) + 0.06)
            z = (lerp_tab([(0.8, 1.98), (2.0, 1.98), (3.6, 1.72), (4.55, 1.42)], y) + 0.07 * math.sin(2 * math.pi * 1.5 * t)
                 + (0.45 * ((t - 0.85) / 0.15) ** 2 if t > 0.85 else 0.0))
            w = 0.32 * min(1.0, t / 0.18 + 0.15) * (1 - 0.45 * max(0.0, (t - 0.8) / 0.2))
            for (dz, dx) in ((-w / 2, 0.0), (w / 2, 0.0), (w / 2, sx * 0.035), (-w / 2, sx * 0.035)):
                verts.append((x + dx, y, z + dz))
        for i in range(n - 1):
            for j in range(4):
                j2 = (j + 1) % 4
                f = (base + i * 4 + j, base + i * 4 + j2, base + (i + 1) * 4 + j2, base + (i + 1) * 4 + j)
                faces.append(f if sx > 0 else tuple(reversed(f)))
        faces.append((base + 3, base + 2, base + 1, base) if sx > 0 else (base, base + 1, base + 2, base + 3))
        e = base + (n - 1) * 4
        faces.append((e, e + 1, e + 2, e + 3) if sx > 0 else (e + 3, e + 2, e + 1, e))
    a.faces("Aurora", verts, faces, smooth=True)
    # ailes de cristal : 2 x 5 plumes nees du haut des bandes laterales, vers l'arriere et le haut (hors des mains)
    for sx in (-1, 1):
        root_ = Vector((sx * 1.70, 2.45, 2.30))
        for k in range(5):
            phi = R(14 + 13 * k)
            d = Vector((sx * 0.35, -math.cos(phi), math.sin(phi)))
            feather(a, "Crystal", root_, d, 1.7 - 0.12 * k, 0.17, 0.035, Vector((0, math.sin(phi), math.cos(phi))))
        a.uvsphere("Gold", 0.12, tuple(root_), seg=8, rings=5)
    # arete d'or sur le capot (du nez au pare-brise) et soleil d'or a coeur de cristal sur la calandre
    spine = [Vector((0, y, lerp_tab(HOOD_TOP, y) + 0.035)) for y in (4.86, 4.55, 4.2, 3.6, 3.1, 2.7)]
    tube(a, "Gold", spine, 0.055, seg=4, caps=True)
    rx = Matrix.Rotation(R(-90), 3, "X")
    C = Vector((0, 4.95, 1.33))
    sun(a, "Gold", C, rx, 0.17, n_rays=8, r_tube=0.03, ray=(0.14, 0.09), w=0.04)
    diamond(a, "Crystal", tuple(C + Vector((0, 0.04, 0))), 0.11, 0.06, 0.11)
    # spatules d'or au bout des skis (embout sur la spatule relevee) et embouts de guidon
    for sx in (-1, 1):
        a.hull("Gold", [(sx * 1.75 + dx, y, z) for dx in (-0.25, 0.25) for (y, z) in
                        ((5.28, 0.56), (5.56, 0.72), (5.47, 0.48), (5.62, 0.62))])
        a.cyl("Gold", 0.11, 0.08, (sx * 1.35, 1.3, 3.2), rot=(0, R(90 * sx), 0), seg=6)
    hx, hy, hz = sym_anchor(a, SM_BOX)
    markers = {"Glint": (tuple(C + Vector((0, 0.1, 0))), None),
               "Dust_L": ((-2.2, 1.0, 2.8), None), "Dust_R": ((2.2, 1.0, 2.8), None),
               "Trail_L": ((-0.6, -5.9, 0.6), None), "Trail_R": ((0.6, -5.9, 0.6), None)}
    INFO_KIT["sm_anchor"] = (hx, hy, hz)
    return dict(cols=V.Cols(), markers=markers, sep_hosts={"Glint": "Glint", "Dust": "Dust", "Trail": "Trails"},
                transp=dict(TRANSP), attrs={"OverlayOf": '"MET_Vehicle_Snowmobile"'}, groups_doc=[
        "**Habillage** de `MET_Vehicle_Snowmobile` (attribut `OverlayOf`) : même boîte `_Anchor` que la motoneige (X ± "
        f"{V.fr(round(hx, 2))}, Y ± {V.fr(round(hy, 2))}, Z 0 à {V.fr(round(hz, 2))} studs Blender) donc **même pivot** ; "
        "le code soude ses pièces sur la motoneige (même CFrame de pivot) et recolore le corps (couleurs proposées "
        "dans la section « Recoloration du corps »).",
        "**Une seule pièce `_Aurora`** : 2 rubans qui ondulent le long des flancs, de la calandre au repose-pied, et se "
        "relèvent en virgule à l'arrière. **Ailes de cristal** (2 × 5 plumes, `Crystal`, Transparency 0,25) nées du "
        "haut des bandes latérales, vers l'arrière, hors des mains du pilote.",
        "**Or** (`Gold`) : arête du capot, **soleil à 8 rayons** sur la calandre (cœur de cristal), embouts des spatules "
        "et du guidon, rotules des ailes. Aucun texte ni logo.",
        "Repères (Parts séparées) : `Glint` (soleil de la calandre) ; `Dust` (`Dust_L`, `Dust_R` bouts d'ailes) ; "
        "`Trails` (`Trail_L`, `Trail_R` : poussière de cristal derrière la chenille en roulant)."])


# =========================================================================================================
SPECS, ROLE = [], {}


def add(cid, fn, budget, rarity, cat, slot, role, prestige, file=None):
    name = f"MET_Collection_{cid}"

    def wrapped(a, *args):
        info = fn(a, *args) or {}
        attrs = dict(info.get("attrs", {}))
        attrs.update({"CollectionId": f'"{cid}"', "Rarity": f'"{rarity}"', "SlotType": f'"{slot}"'})
        info["attrs"] = attrs
        return info
    SPECS.append(dict(name=name, builder=wrapped, folder="Collection", budget=budget, file=file or cid.lower(), short=name,
                      cid=cid))
    ROLE[name] = dict(cid=cid, rarity=rarity, cat=cat, slot=slot, role=role, prestige=prestige)


SPECS.append(dict(name="MET_Collection_LauncherMythKit", builder=b_launcher_myth, folder="Collection", budget=1600,
                  file="launchermythkit", short="MET_Collection_LauncherMythKit", cid=None))
ROLE["MET_Collection_LauncherMythKit"] = dict(cid="(kit)", rarity="—", cat="Gadget", slot="Hold",
                                              role="kit d'ornements des lance-boules", prestige="—")
add("GadgetCompass", b_compass, 1200, "Mythic", "Gadget", "Instant", "boussole de braise", "3/3/3/3/2/1 = 15")
add("SnowmobileAurora", b_snowmobile_aurora, 900, "Divine", "Ride", "Ride", "habillage de la motoneige de l'aurore",
    "4/4/4/3/3/2 = 20")

# Variantes du lance-boules : clone du kit du lot 3 + groupe d'ornements. keys : cle du kit -> cle de la variante.
LAUNCHER_ATTRS = {"HoldAttach": '"RightGripAttachment"', "HoldPose": '"TwoHands"'}
LVARIANTS = [
    dict(cid="LauncherEmber", rarity="Mythic", slot="Hold", group="Ember", host_tag="ember",
         keys={"Pine": "Obsidian", "Forged": "Ember", "GemViolet": "Fire"}, hosts={"Embers": "ember"}, budget=2000,
         prestige="3/4/3/3/2/1 = 16",
         role="lance-boules de braise : corps d'**obsidienne** brillante, fer forgé devenu **liseré de braise** (`Ember`, "
              "Neon : lèvre, bagues, médaillons, volutes), pierres de feu (`Fire`), couronne et crête de **flammes de "
              "laque rouge**"),
    dict(cid="LauncherAurora", rarity="Divine", slot="Hold", group="Aurora", host_tag="aurora",
         keys={"Pine": "Pearl", "Forged": "Gold", "Iron": "GoldDark", "GemViolet": "Crystal"},
         hosts={"Glint": "aurora", "Dust": "aurora"}, budget=2000, prestige="3/4/4/3/3/2 = 19",
         role="lance-boules de l'aurore : corps de **nacre**, fer forgé d'**or**, mécanique d'or sombre, pierres de "
              "**cristal**, **ailes de cristal**, auréole et soleil d'or, **ruban d'aurore** en spirale (`_Aurora`)"),
]
# Recoloration du corps de la motoneige (PROPOSITION pour Config/Snowmobile.Skins.SnowmobileAurora, fichier du Lead)
SNOW_PAINT = {"Red": ("Pearl", "F4EEDD", "SmoothPlastic"), "Steel": ("Gold", "E2B03C", "Metal"),
              "Iron": ("Lacquer", "1B2A4E", "SmoothPlastic"), "Light": ("AuroraLight", "B5E8CF", "Neon")}


# =========================================================================================================
# Rendus : planche de controle (avatar 5 studs), planche « porte » (objets composes), cartes 512 x 512
def col_of(k):
    if k in KEYS:
        return KEYS[k][0], KEYS[k][1]
    if k in BASE_COL:
        return BASE_COL[k]
    if k in K.PALETTE:
        return K.PALETTE[k][0], K.PALETTE[k][1]
    return "C8C8C8", "SmoothPlastic"


_MATS = {}


def mat(k, card=False):
    tag = (k, card)
    if tag in _MATS:
        return _MATS[tag]
    hx, mt = col_of(k)
    if k == "Aurora" and card:
        m = rainbow_mat()
    elif mt == "Neon":
        m = V.simple_mat(f"M_{k}_emit", EMIT.get(k, (hx, 1.3))[0], 0.3, emit=EMIT.get(k, (hx, 1.3))[1])
    elif mt in ("Ice", "Glass"):
        m = V.simple_mat(f"M_{k}_ice", hx, 0.05, alpha=0.7 if k == "Crystal" else 0.55)
    else:
        m = V.simple_mat(f"M_{k}", hx, 0.3 if mt in ("Metal", "SmoothPlastic") else 0.7)
        if mt == "Metal":
            next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Metallic"].default_value = 0.85
    _MATS[tag] = m
    return m


def rainbow_mat():
    m = bpy.data.materials.new("M_Aurora_card")
    nt = m.node_tree
    for nd in list(nt.nodes):
        if nd.type != "OUTPUT_MATERIAL":
            nt.nodes.remove(nd)
    out = next(nd for nd in nt.nodes if nd.type == "OUTPUT_MATERIAL")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    add_ = nt.nodes.new("ShaderNodeMath")
    add_.operation = "ADD"
    mul = nt.nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = 0.9
    frc = nt.nodes.new("ShaderNodeMath")
    frc.operation = "FRACT"
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    els = ramp.color_ramp.elements
    for i, hx in enumerate(RAINBOW):
        e = els[i] if i < 2 else els.new(i / 6)
        e.position = i / 6
        e.color = (*K.hex_rgb(hx), 1.0)
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = 1.05
    L = nt.links.new
    L(tc.outputs["Generated"], sep.inputs[0])
    L(sep.outputs[1], add_.inputs[0])
    L(sep.outputs[0], add_.inputs[1])
    L(add_.outputs[0], mul.inputs[0])
    L(mul.outputs[0], frc.inputs[0])
    L(frc.outputs[0], ramp.inputs[0])
    L(ramp.outputs["Color"], em.inputs["Color"])
    L(em.outputs[0], out.inputs["Surface"])
    return m


def key_of(o):
    return o.name.split(".")[0].rsplit("_", 1)[-1]


def paint(objs, remap=None, card=False):
    for o in objs:
        k = key_of(o)
        k2 = (remap or {}).get(k, k)
        o.data.materials.clear()
        o.data.materials.append(mat(k2, card))


def import_fbx(rel, coll):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(root, rel), axis_forward="-Z", axis_up="Y")
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        for c in list(o.users_collection):
            c.objects.unlink(o)
        coll.objects.link(o)
        o.hide_render = True                    # seules les pieces retenues par composite() sont montrees
    return [o for o in new if o.type == "MESH"]


def composite(by, coll, cid, card=False):
    """Objet tel que la finition le compose (rendu seulement). Renvoie la liste des objets visibles."""
    out = _composite(by, coll, cid, card)
    for o in out:
        o.hide_render = False
    return out


def _composite(by, coll, cid, card=False):
    if cid in ("LauncherEmber", "LauncherAurora"):
        v = next(x for x in LVARIANTS if x["cid"] == cid)
        base = [o for o in import_fbx(LAUNCHER_FBX, coll) if "_Noel_" not in o.name and key_of(o) != "Anchor"]
        paint(base, v["keys"], card)
        orn = [o.copy() for o in by["MET_Collection_LauncherMythKit"] if f"_{v['group']}_" in o.name]
        for o in orn:
            coll.objects.link(o)
        paint(orn, None, card)
        return base + orn
    if cid == "SnowmobileAurora":
        base = [o for o in import_fbx(SNOWMOBILE_FBX, coll) if key_of(o) != "Anchor"]
        paint(base, {k: v[0] for k, v in SNOW_PAINT.items()}, card)
        ov = [o.copy() for o in by["MET_Collection_SnowmobileAurora"] if key_of(o) != "Anchor"]
        for o in ov:
            coll.objects.link(o)
        paint(ov, None, card)
        return base + ov
    objs = [o.copy() for o in by[f"MET_Collection_{cid}"] if key_of(o) != "Anchor"]
    for o in objs:
        coll.objects.link(o)
    paint(objs, None, card)
    return objs


def _shot(sc, mn, mx, path, lab, direction, lens=45, res=(760, 600)):
    for ob in [o for o in sc.objects if o.type == "CAMERA" or o.name.startswith("Label")]:
        bpy.data.objects.remove(ob)
    S._scene_ready(sc, res, 32)
    K.frame_camera(sc, Vector(mn) * U, Vector(mx) * U, direction=direction, lens=lens, margin=1.0, aspect=res[0] / res[1])
    S.label(sc, lab, res[0] / res[1])
    K.render_to(sc, path)
    return path


def fit_camera(sc, objs, direction, lens=50, fill=0.86):
    pts = [o.matrix_world @ v.co for o in objs for v in o.data.vertices]
    mn = Vector([min(p[i] for p in pts) for i in range(3)])
    mx = Vector([max(p[i] for p in pts) for i in range(3)])
    d = Vector(direction).normalized()
    rot = (-d).to_track_quat("-Z", "Y")
    Rinv = rot.to_matrix().inverted()
    tanh = math.tan(math.atan(18 / lens)) * fill
    c = (mn + mx) / 2
    D = (mx - mn).length * 2
    for _ in range(4):
        cam = c + d * D
        q = [Rinv @ (p - cam) for p in pts]
        xs = [v.x / -v.z for v in q]
        ys = [v.y / -v.z for v in q]
        ox, oy = (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2
        half = max(max(xs) - min(xs), max(ys) - min(ys)) / 2
        depth = -(Rinv @ (c - cam)).z
        c = c + rot.to_matrix() @ Vector((ox * depth, oy * depth, 0))
        D = D * half / tanh
    for ob in [o for o in sc.objects if o.type == "CAMERA"]:
        bpy.data.objects.remove(ob)
    cam_d = bpy.data.cameras.new("Cam")
    cam_d.lens = lens
    cam_d.clip_start = 0.01
    cam_d.clip_end = D * 10 + 100
    cam = bpy.data.objects.new("Cam", cam_d)
    cam.location = c + d * D
    cam.rotation_euler = rot.to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam


CARD_DIR = {"LauncherEmber": (1.25, 0.75, 0.55), "LauncherAurora": (1.25, 0.75, 0.6), "GadgetCompass": (0.75, 1.3, 1.05),
            "SnowmobileAurora": (1.1, 1.25, 0.55)}
CARDS = ["LauncherEmber", "LauncherAurora", "GadgetCompass", "SnowmobileAurora"]


def render(sc, built, mdir):
    by = {b["spec"]["name"]: b["objs"] for b in built}
    for b in built:
        paint(b["objs"])
        for o in b["objs"]:
            if key_of(o) == "Anchor":
                o.hide_render = True
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    tiles = S.render_tiles(sc, built, mdir, "colM2_tmp", ref, res=(620, 480), samples=32)
    W_, H_ = S.save_grid(tiles, 3, os.path.join(mdir, f"{SLUG}_sheet.png"))
    print(f"SHEET {SLUG}_sheet.png {W_}x{H_}", flush=True)
    for o in ref:
        o.hide_render = True
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    # planche « porte » : objets composes (tels que la finition les assemble) avec un avatar de 5 studs
    out_tiles = []
    hand = Vector((1.5, 0.6, 2.4))                                           # main droite d'un avatar bloc tendue
    for cid, lab, direction, grip in (
            ("LauncherEmber", "LauncherEmber (kit du lot 3 recoloré + groupe Ember) : Grip dans la main droite",
             (1.25, 0.9, 0.45), GRIP_KIT),
            ("LauncherAurora", "LauncherAurora (kit du lot 3 recoloré + groupe Aurora) : Grip dans la main droite",
             (1.25, 0.9, 0.45), GRIP_KIT),
            ("GadgetCompass", "GadgetCompass : Grip dans la main droite", (1.2, 1.0, 0.6), None)):
        coll = bpy.data.collections.new(f"P_{cid}")
        sc.collection.children.link(coll)
        objs = composite(by, coll, cid)
        if grip is None:
            info = next(b for b in built if b["spec"]["name"] == f"MET_Collection_{cid}")["info"]
            grip = Vector(info["markers"]["Grip"][0])
        for o in objs:
            o.matrix_world = Matrix.Translation((hand - grip) * U) @ o.matrix_world
        ppl = V.person(coll, 0.0, 0.0)
        out_tiles.append(_shot(sc, Vector((-1.5, -1.5, 0)), Vector((3.2, 4.5, 5.5)),
                               os.path.join(mdir, f"colM2_porte_{cid.lower()}.png"), lab, direction))
        for o in objs + ppl:
            o.hide_render = True
    coll = bpy.data.collections.new("P_Snowmobile")
    sc.collection.children.link(coll)
    objs = composite(by, coll, "SnowmobileAurora")
    ppl = V.person(coll, 4.0, 1.0)
    out_tiles.append(_shot(sc, Vector((-2.2, -6.3, 0)), Vector((5.2, 6.3, 5.2)), os.path.join(mdir, "colM2_porte_snowmobile.png"),
                           "SnowmobileAurora : motoneige recolorée + habillage (avatar 5 studs)", (1.1, 0.9, 0.5)))
    for o in objs + ppl:
        o.hide_render = True
    S.save_grid(out_tiles, 2, os.path.join(mdir, f"{SLUG}_porte.png"))
    print(f"SHEET {SLUG}_porte.png", flush=True)
    # cartes 512 x 512, fond transparent
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.resolution_x = sc.render.resolution_y = 512
    try:
        sc.eevee.taa_render_samples = 64
    except Exception:
        pass
    for o in sc.objects:
        if o.name == "Ground" or o.name.startswith("Label"):
            o.hide_render = True
    out = []
    for cid in CARDS:
        for o in [o for o in sc.objects if o.type == "MESH"]:
            o.hide_render = True
        coll = bpy.data.collections.new(f"C_{cid}")
        sc.collection.children.link(coll)
        objs = composite(by, coll, cid, card=True)
        for o in objs:
            o.hide_render = False
        for ob in [o for o in sc.objects if o.type == "CAMERA" or o.name.startswith("Label")]:
            bpy.data.objects.remove(ob)
        bpy.context.view_layer.update()
        fit_camera(sc, objs, CARD_DIR[cid])
        p = os.path.join(root, "assets", "icons", "collection", f"{cid}.png")
        os.makedirs(os.path.dirname(p), exist_ok=True)
        K.render_to(sc, p)
        print(f"CARD {os.path.relpath(p, root)} parts={len(objs)}", flush=True)
        out.append(f"assets/icons/collection/{cid}.png")
        for o in objs:
            o.hide_render = True
    sc.render.film_transparent = False
    return [f"assets/models/{CAT}/{SLUG}_sheet.png", f"assets/models/{CAT}/{SLUG}_porte.png"] + out


# =========================================================================================================
# Finition : variantes du lance-boules (bloc ajoute au script genere)
def luau_block():
    host = INFO_KIT["hosts"]
    L = ["-- Lot M2 : LauncherEmber et LauncherAurora. Chaque variante = clone de MET_Collection_LauncherKit (lot 3, mêmes",
         "-- MeshId : aucun nouvel envoi du corps) sans le groupe `Noel` ni `_Anchor`, clés recolorées (pièces renommées),",
         "-- + le groupe d'ornements de la variante, recopié depuis MET_Collection_LauncherMythKit (mêmes MeshId) au même",
         "-- pivot ; repères sur des Parts séparées ; attributs. Le lot 3 doit être importé et fini AVANT (même dossier).",
         "-- Ne remplace jamais un modèle existant.",
         "type MythKey = { key: string, color: string, material: Enum.Material, transp: number? }",
         "type MythVariant = { name: string, group: string, keys: { [string]: MythKey }, attrs: { [string]: any },",
         "\thosts: { [string]: { [string]: CFrame } } }",
         "local MYTH_VARIANTS: { MythVariant } = {"]
    for v in LVARIANTS:
        L.append("\t{")
        L.append(f"\t\tname = \"MET_Collection_{v['cid']}\",")
        L.append(f"\t\tgroup = \"{v['group']}\",")
        L.append("\t\tkeys = {")
        for k0, k1 in v["keys"].items():
            hx, mt = KEYS[k1][0], KEYS[k1][1]
            extra = f", transp = {TRANSP[k1]}" if k1 in TRANSP else ""
            L.append(f"\t\t\t{k0} = {{ key = \"{k1}\", color = \"{hx}\", material = Enum.Material.{mt}{extra} }},")
        L.append("\t\t},")
        attrs = dict(LAUNCHER_ATTRS)
        attrs.update({"CollectionId": f"\"{v['cid']}\"", "Rarity": f"\"{v['rarity']}\"", "SlotType": f"\"{v['slot']}\""})
        L.append("\t\tattrs = { " + ", ".join(f"{k} = {val}" for k, val in attrs.items()) + " },")
        L.append("\t\thosts = {")
        for hname, tag in v["hosts"].items():
            L.append(f"\t\t\t{hname} = {{")
            for nm, (p, _) in host[tag].items():
                if not nm.startswith({"Embers": "Ember", "Glint": "Glint", "Dust": "Dust"}[hname]):
                    continue
                q = V.rb(p)
                L.append(f"\t\t\t\t{nm} = CFrame.new({V.num(q[0])}, {V.num(q[1])}, {V.num(q[2])}),")
            L.append("\t\t\t},")
        L.append("\t\t},")
        L.append("\t},")
    L += ["}",
          "for _, root in Selection:Get() do",
          "\tif not (root:IsA(\"Model\") and root.Name == \"MET_Collection_LauncherMythKit\") then",
          "\t\tcontinue",
          "\tend",
          "\tlocal orn = root :: Model",
          "\tlocal dest = orn.Parent",
          "\tlocal base = dest and dest:FindFirstChild(\"MET_Collection_LauncherKit\")",
          "\tif not (dest and base and base:IsA(\"Model\")) then",
          "\t\twarn(\"[MET] MET_Collection_LauncherKit (lot 3) introuvable à côté du kit M2 : importer et finir le lot 3 d'abord\")",
          "\t\tcontinue",
          "\tend",
          "\tlocal kit = base :: Model",
          "\tlocal basePivot = kit:GetPivot()",
          "\tlocal ornPivot = orn:GetPivot()",
          "\tfor _, v in MYTH_VARIANTS do",
          "\t\tif dest:FindFirstChild(v.name) then",
          "\t\t\twarn(`[MET] {v.name} existe déjà : non remplacé`)",
          "\t\t\tcontinue",
          "\t\tend",
          "\t\tlocal m = kit:Clone()",
          "\t\tm.Name = v.name",
          "\t\tfor k in m:GetAttributes() do",
          "\t\t\tm:SetAttribute(k, nil)",
          "\t\tend",
          "\t\tlocal kept, dropped, added = 0, 0, 0",
          "\t\tfor _, d in m:GetDescendants() do",
          "\t\t\tif not d:IsA(\"MeshPart\") then",
          "\t\t\t\tcontinue",
          "\t\t\tend",
          "\t\t\tlocal part = d :: MeshPart",
          "\t\t\tlocal rest = string.sub(part.Name, #kit.Name + 2)",
          "\t\t\tlocal key = string.match(rest, \"(%a+)$\") or \"\"",
          "\t\t\t-- corps commun seulement : `_Anchor` et les groupes du lot 3 (`Noel_…`) sont retirés",
          "\t\t\tif key == \"Anchor\" or string.find(rest, \"_\", 1, true) ~= nil then",
          "\t\t\t\tpart:Destroy()",
          "\t\t\t\tdropped += 1",
          "\t\t\t\tcontinue",
          "\t\t\tend",
          "\t\t\tlocal km = v.keys[key]",
          "\t\t\tif km then",
          "\t\t\t\trest = km.key",
          "\t\t\t\tpart.Color = Color3.fromHex(km.color)",
          "\t\t\t\tpart.Material = km.material",
          "\t\t\t\tpart.Transparency = km.transp or 0",
          "\t\t\t\tpart.Reflectance = 0",
          "\t\t\t\tpart.CastShadow = not (km.transp ~= nil or km.material == Enum.Material.Neon)",
          "\t\t\t\tlocal sa = part:FindFirstChildOfClass(\"SurfaceAppearance\")",
          "\t\t\t\tif sa then",
          "\t\t\t\t\tsa:Destroy()",
          "\t\t\t\tend",
          "\t\t\tend",
          "\t\t\tpart.Name = v.name .. \"_\" .. rest",
          "\t\t\tkept += 1",
          "\t\tend",
          "\t\tm.WorldPivot = basePivot",
          "\t\t-- ornements du groupe de la variante, au même endroit par rapport au pivot",
          "\t\tfor _, d in orn:GetDescendants() do",
          "\t\t\tif not d:IsA(\"MeshPart\") then",
          "\t\t\t\tcontinue",
          "\t\t\tend",
          "\t\t\tlocal rest = string.sub(d.Name, #orn.Name + 2)",
          "\t\t\tif string.sub(rest, 1, #v.group + 1) ~= v.group .. \"_\" then",
          "\t\t\t\tcontinue",
          "\t\t\tend",
          "\t\t\tlocal c = d:Clone()",
          "\t\t\tc.Name = v.name .. \"_\" .. rest",
          "\t\t\tc.CFrame = basePivot * ornPivot:ToObjectSpace((d :: MeshPart).CFrame)",
          "\t\t\tc.Parent = m",
          "\t\t\tadded += 1",
          "\t\tend",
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
          "\t\t\thost.CFrame = basePivot",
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
          "\t\tprint(`[MET] {v.name} : {kept} MeshParts du kit du lot 3 gardées, {dropped} retirées, {added} ornements ajoutés`)",
          "\tend",
          "end",
          ""]
    return "\n".join(L)


# =========================================================================================================
# Fiche
INTRO = ["Commande : Studio Director, 2026-12-10 (agent Art permanent, DEC-088, demande du créateur) : lot M2 = "
         "`GadgetCompass`, `LauncherEmber`, `LauncherAurora`, `SnowmobileAurora`, même méthode et mêmes contrôles que le "
         "lot M1. Travail préparatoire : **aucun envoi Open Cloud, aucune insertion Studio**.",
         "",
         "**Méthode des kits (DEC-084) : 3 FBX pour 4 objets.**",
         "- `MET_Collection_LauncherMythKit` : **kit d'ornements**. Les 2 lance-boules sont des **variantes du kit du lot 3** "
         "(`MET_Collection_LauncherKit`, même corps, mêmes MeshId : la note du lot 3 le prévoyait) ; la finition clone le kit "
         "du lot 3, le recolore et y ajoute le groupe d'ornements `Ember` ou `Aurora` de ce kit. **Le lot 3 doit être "
         "importé et fini avant** (le kit M2 est rangé dans le même dossier `MET_Assets.Collection`).",
         "- `MET_Collection_GadgetCompass` : objet complet (nouveau maillage).",
         "- `MET_Collection_SnowmobileAurora` : **habillage** de `MET_Vehicle_Snowmobile` (déjà importé, v370 ; attribut "
         "`OverlayOf`, même pivot). Le corps de la motoneige garde son maillage : sa recoloration est une **proposition** "
         "pour `Config/Snowmobile.Skins.SnowmobileAurora` (fichier du Lead).",
         "",
         "Budgets : ≤ 2 000 triangles par objet affiché (variantes : corps du lot 3 + ornements), une matière par "
         "MeshPart. Signatures (Art Bible §55.2, §55.3, §47.3) : **Mythique** = laque rouge brillante et liseré Neon "
         "`Ember` #E8343F, repères de braises ; **Divin** = **une seule pièce `_Aurora`** (couleur animée par le code sur "
         "les 7 clés de l'arc-en-ciel doré), nacre crème, or et cristal, repères `Glint` et poussière de cristal. Aucune "
         "PointLight, aucun texte ni logo, aucune image nouvelle.",
         "",
         "**Cartes 512 × 512** (fond transparent, cadrage 3/4) : `assets/icons/collection/<Id>.png` pour les 4 objets, "
         "rendues **composées** comme la finition les assemble (lance-boules : corps du lot 3 recoloré + ornements ; "
         "motoneige : corps recoloré selon la proposition + habillage)."]


def sections(models):
    by = {m["name"]: m for m in models}
    kit = by["MET_Collection_LauncherMythKit"]
    lk = {"Pine": 304, "Iron": 292, "Forged": 552, "GemViolet": 128}            # relus dans launcherkit.fbx (lot 3)
    sm_body = 1276 - 8                                                             # snowmobile.fbx sans `_Anchor`
    rows = ["| Objet | Id | Rareté | Emplacement | FBX | Size Studio X × Y × Z (studs) | Triangles affichés / budget | "
            "MeshParts affichées | Prestige proposé (S/D/L/P/M/Son) |", "|---|---|---|---|---|---|---|---|---|"]
    kbox = " × ".join(V.fr(c) for c in kit["rr"]["size_studio"])
    for v in LVARIANTS:
        g = {k: t for k, t in kit["rr"]["parts"].items() if f"_{v['group']}_" in k}
        tris = sum(lk.values()) + sum(g.values())
        print(f"VARIANT {v['cid']} tris={tris} parts={len(lk) + len(g)} ok={tris <= v['budget']}", flush=True)
        rows.append(f"| `MET_Collection_{v['cid']}` | `{v['cid']}` | {v['rarity']} | `{v['slot']}` | launcherkit (lot 3) + "
                    f"launchermythkit | dans la boîte du kit d'ornements ({kbox}) | {tris} / {v['budget']} ({sum(lk.values())} + "
                    f"{sum(g.values())}) | {len(lk) + len(g)} ({len(lk)} + {len(g)}) | {v['prestige']} |")
    for nm in ("MET_Collection_GadgetCompass", "MET_Collection_SnowmobileAurora"):
        m = by[nm]
        r = ROLE[nm]
        x, y, z = m["rr"]["size_studio"]
        n = len([p for p in m["rr"]["parts"] if not p.endswith("_Anchor")])
        tri = m["rr"]["triangles"] - sum(t for p, t in m["rr"]["parts"].items() if p.endswith("_Anchor"))
        if nm.endswith("SnowmobileAurora"):
            print(f"VARIANT SnowmobileAurora tris={sm_body + tri} overlay={tri} ok={tri <= m['budget']}", flush=True)
            rows.append(f"| `{nm}` | `{r['cid']}` | {r['rarity']} | `{r['slot']}` | snowmobile (v370) + {m['fbx'].split('/')[-1]} "
                        f"| {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {sm_body + tri} ({sm_body} + {tri} ; habillage {tri} / "
                        f"{m['budget']}) | 6 + {n} | {r['prestige']} |")
        else:
            rows.append(f"| `{nm}` | `{r['cid']}` | {r['rarity']} | `{r['slot']}` | {m['fbx'].split('/')[-1]} | {V.fr(x)} × "
                        f"{V.fr(y)} × {V.fr(z)} | {tri} / {m['budget']} | {n} | {r['prestige']} |")
    rows += ["", f"Kit d'ornements `MET_Collection_LauncherMythKit` : {kit['rr']['triangles']} triangles, "
             f"{len(kit['rr']['parts'])} MeshParts (dont `_Anchor`), Size {' × '.join(V.fr(c) for c in kit['rr']['size_studio'])} "
             "studs ; il reste dans `MET_Assets.Collection` comme source (attribut `CollectionKit`, sans `CollectionId`).",
             "", "Les lance-boules ont **6 ou 7 MeshParts** affichées (corps du lot 3 en 4 pièces + 2 ou 3 ornements) : "
             "au-dessus de la limite de 5 des monuments, mais **aucun maillage unique en plus** pour le corps (mêmes MeshId que "
             "`LauncherPine`, `LauncherGold`, `LtdNoelLauncher`). Paliers (§55.2) : Mythique 15 à 17, Divin 18 à 22 ; notes "
             "proposées par l'Art (P, M et Son supposent les particules, mouvements et sons proposés : rien n'est codé)."]
    keys = ["Clés du lot (couleur et matière posées par la finition, table `EXTRA`, ou par la table des variantes) :", "",
            "| Clé | Couleur | Matière | Usage |", "|---|---|---|---|"]
    for k, (hx, mt, *_r, use) in KEYS.items():
        keys.append(f"| `{k}` | #{hx} | {mt} | {use} |")
    keys += ["", "Recolorations des variantes (clé du kit du lot 3 → clé de la variante) :", "",
             "| Variante | Pine | Forged | Iron | GemViolet |", "|---|---|---|---|---|"]
    for v in LVARIANTS:
        kk = v["keys"]
        keys.append(f"| `{v['cid']}` | " + " | ".join(f"`{kk[k]}`" if k in kk else "inchangé" for k in
                                                       ("Pine", "Forged", "Iron", "GemViolet")) + " |")
    paint_ = ["Le corps de la motoneige n'est pas remodelé : le code le recolore quand l'habillage est porté "
              "(`Config/Snowmobile.Skins.SnowmobileAurora`, fichier du **Lead** ; couleurs actuelles provisoires). "
              "Proposition de l'Art (crème lumineuse, or, nuit, comme la planche des Divins §47.3), utilisée pour la carte "
              "et la planche :", "",
              "| Pièce de `MET_Vehicle_Snowmobile` | Couleur | Matière |", "|---|---|---|"]
    for k, (_, hx, mt) in SNOW_PAINT.items():
        paint_.append(f"| `_{k}` | #{hx} | {mt} |")
    paint_ += ["", "Pièces `_Rubber` (chenille, selle) et `_Glass` (pare-brise) inchangées. Soudure proposée (Lead) : "
               "cloner les MeshParts de `MET_Collection_SnowmobileAurora` (sans `_Anchor`), "
               "`CFrame = pivotMotoneige * pivotHabillage:ToObjectSpace(part.CFrame)`, `WeldConstraint` sur la pièce "
               "principale, `Massless = true`, `CanCollide/CanQuery/CanTouch = false` (la collision reste celle de la "
               "motoneige)."]
    anim = ["Mouvements et effets proposés (script client commun, §55.3 ; rien n'est codé) :", "",
            "| Objet | Pièce ou groupe | Mouvement ou effet | Repère |", "|---|---|---|---|",
            "| `LauncherEmber` | — | braises à la bouche à chaque tir, petite fumée rouge | `Ember_1`, `Ember_2` |",
            "| `LauncherAurora` | `_Aurora` | couleur sur les 7 clés ; poussière de cristal au tir | `Glint`, `Dust_L`, `Dust_R` |",
            "| `GadgetCompass` | `Needle` | l'aiguille tourne vers la cible (amortie, 0,3 s) ; braises à l'ouverture | `NeedlePivot`, `Ember_1` |",
            "| `SnowmobileAurora` | `_Aurora` | couleur sur les 7 clés ; poussière de cristal derrière la chenille en roulant | `Trail_L`, `Trail_R` |"]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Clés et matières", keys),
            ("Recoloration du corps de la motoneige (proposition)", paint_), ("Mouvements", anim)]


LIMITS = ["Rien n'est importé ; aucune capture Studio (qualité haute et basse, éclairage Realistic, à faire à l'import, "
          "DEC-025). Statut : **exécuté localement** (généré, exporté, FBX relus, planches et cartes rendues dans Blender). "
          "Aucun envoi Open Cloud.",
          "**Dépendance au lot 3** : `LauncherEmber` et `LauncherAurora` n'existent qu'après l'import et la finition du "
          "lot 3 (`MET_Collection_LauncherKit`, pas encore importé au 2026-12-10). Sans lui, la finition M2 avertit et ne "
          "crée pas les variantes (le kit d'ornements reste importé seul).",
          "**Bloc des variantes non exécuté dans Studio** : à contrôler à l'import (2 modèles, ornements en place sur le "
          "corps, aucune pièce `Noel`).",
          "**Motoneige** : l'habillage n'est visible que si le Lead le soude sur la motoneige (code à écrire) ; les "
          "couleurs du corps sont une proposition (la table actuelle du Lead est turquoise et violette). Les ailes "
          "dépassent la largeur de la motoneige (X ± {sm} au lieu de ± 1,98 studs) : la boîte `_Anchor` de "
          "l'habillage est élargie symétriquement, le pivot ne bouge pas ; la collision reste celle de la motoneige.",
          "**Boussole** : l'aiguille est une pièce séparée (groupe `Needle`) pour que le code la tourne ; sans code, elle "
          "pointe vers l'avant.",
          "**Pièce `_Aurora`** : couleur par défaut #59E8B5 tant que le script commun des Divins n'existe pas ; les "
          "cartes montrent l'arc-en-ciel doré (rendu Blender).",
          "**Cartes** : rendus Blender (Eevee, fond transparent, 512 × 512), pas des captures Studio. Aucune image n'est "
          "envoyée."]


models = V.run_pipeline(root, "model_collection_lotM2.py", SLUG, "Collection v7, lot M2 (Mythiques et Divins)",
                        SPECS, render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                        finish_title="collection v7, lot M2", category=CAT, fiche_prefix="import", finish_prefix="finish")
print(f"COLM2_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)

fin = os.path.join(root, "tools", "blender", f"finish_{SLUG}_studio.luau")
with open(fin, encoding="utf-8") as f:
    src = f.read()
anchor = "if recording then\n"
assert src.count(anchor) == 1, "point d'insertion de la finition introuvable"
src = src.replace(anchor, luau_block() + anchor, 1)
with open(fin, "w", encoding="utf-8", newline="\n") as f:
    f.write(src)
print("FINISH_PATCHED launcher variants", flush=True)

d = dict(title="Collection v7, lot M2 : boussole, 2 lance-boules, motoneige de l'aurore",
         script="model_collection_lotM2.py", blend=f"assets/blender/{CAT}/{SLUG}.blend", models=models,
         renders=([f"assets/models/{CAT}/{SLUG}_sheet.png", f"assets/models/{CAT}/{SLUG}_porte.png"]
                  + [f"assets/icons/collection/{c}.png" for c in CARDS]) if DO_RENDER else [],
         finish=f"finish_{SLUG}_studio.luau", intro=INTRO, sections=sections(models),
         limits=[t.replace("{sm}", V.fr(round(INFO_KIT["sm_anchor"][0], 2))) for t in LIMITS])
V.write_fiche(os.path.join(root, "docs", "reports", f"import-collection-lotM2-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
