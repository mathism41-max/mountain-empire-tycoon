# model_collection_lotM3.py : COLLECTION V7, LOT M3 : GadgetTorch et GroomerGold (Mythiques), puis les Legendaires qui
# sont des objets 3D sans modele, par ordre de visibilite en jeu : SnowCannonGold (pose au depart d'une piste),
# GadgetSkyLantern (s'eleve, vue de toute la vallee), RideSledTrain (glisse), HornGold et GearGrapple (tenus).
# (ids de src/shared/Config/Catalog.luau ; descriptions : docs/design/COFFRES_V7.md, ECONOMIE_BOUTIQUE_V2.md §16.5.6 ;
# statut de depart : docs/reports/art-collection-v6-audit-2026-12-09.md ; commande du Studio Director du 2026-12-10.)
# Groomer70s et SnowmobChrome (Legendaires) sont des recolorations du code : aucun maillage.
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main, rien telecharge,
# aucune IA generative, aucune ressource exterieure, rien copie d'un autre jeu, aucune marque ni texte (DEC-050).
# Usage : blender --background --factory-startup --python tools/blender/model_collection_lotM3.py -- <racine> [--no-render]
# Produit : assets/blender/collection/collection_lotM3.blend, assets/models/collection/<id>.fbx (+ _parts.json),
#   planches assets/models/collection/collection_lotM3_sheet.png et collection_lotM3_porte.png,
#   cartes 512 x 512 a fond transparent assets/icons/collection/<Id>.png,
#   tools/blender/finish_collection_lotM3_studio.luau, docs/reports/import-collection-lotM3-<date>.md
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
from collection_geo import tube, strut, ring, lathe, diamond, flame_tongue, sun

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "collection"
SLUG = "collection_lotM3"
G.set_root(root)

KEYS = {
    "Ember": ("E8343F", "Neon", 0.30, 0.0, False, "braise Mythique : lisere Neon rouge brillant (Art Bible §55.2)"),
    "Fire": ("FF8A3A", "Neon", 0.30, 0.0, False, "flammes (reprise du lot M1)"),
    "LacquerRed": ("A3161F", "SmoothPlastic", 0.20, 0.0, False, "laque rouge brillante (reprise du lot M2)"),
    "Obsidian": ("1A1617", "SmoothPlastic", 0.20, 0.0, False, "obsidienne brillante (reprise du lot M2)"),
    "Pearl": ("F4EEDD", "SmoothPlastic", 0.25, 0.0, False, "nacre creme (reprise du lot M2) : fut du canon a neige dore"),
    "Gold": ("E2B03C", "Metal", 0.30, 1.0, False, "or (reprise)"),
    "GoldLight": ("FFD27A", "Neon", 0.30, 0.0, False, "coeur dore des Legendaires (Art Bible §55.2) : phares d'or, voyant"),
    "PaperGold": ("F5C878", "Neon", 0.30, 0.0, False, "papier dore allume de la lanterne volante"),
    "Rope": ("9C8560", "Fabric", 0.95, 0.0, False, "corde de chanvre (reprise)"),
}
S.register_keys(KEYS)
COLORS = {k: (v[0], v[1]) for k, v in K.PALETTE.items()}
COLORS.update({k: (v[0], v[1]) for k, v in KEYS.items()})
COLORS.update({"GlassDark": ("2B3A4F", "Glass"), "Primary": ("C8282E", "SmoothPlastic"),
               "Secondary": ("C8282E", "SmoothPlastic"), "Accent": ("3A3E44", "Metal"), "Rubber": ("1C1C1E", "SmoothPlastic")})
EMIT = {"Ember": ("E8343F", 1.3), "Fire": ("FF8A3A", 1.25), "GoldLight": ("FFD27A", 1.3), "Light": ("FFB65C", 1.3),
        "PaperGold": ("F5C878", 1.1)}

GROOMER_FBX = "assets/models/vehicles/groomer.fbx"        # MET_Vehicle_Groomer_A (modele de l'Art, dans MET_Assets.Vehicles)
K.reset_scene()
GR_BOX, GR_BVH, GR_KEYS = G.fbx_probe(root, GROOMER_FBX)
print(f"REF groomer box={tuple(round(c, 3) for c in GR_BOX['_all'][0])}..{tuple(round(c, 3) for c in GR_BOX['_all'][1])}",
      flush=True)
INFO = {}


def cols_of(spec, sh):
    c = V.Cols()
    for nm, mn, mx in spec:
        c.add(nm, tuple(Vector(mn) - sh), tuple(Vector(mx) - sh))
    return c


# =========================================================================================================
# 1. TORCHE DES FLAMBEAUX (GadgetTorch, Mythique, Hold) : torche de pisteur tenue (3,6 studs), d'apres la torche de
#    piste MET_KitSlope_Torch_A (panier de lattes de fer cercle, flammes Neon) : manche de laque rouge a viroles d'or,
#    spirale de braise, coupelle et panier de fer, braises et flammes. Tenue debout : `Grip` regarde vers l'avant.
def b_torch(a):
    a.uvsphere("Gold", 0.14, (0, 0, 0.1), seg=8, rings=5)                               # pommeau
    lathe(a, "LacquerRed", [(0, 0.1), (0.115, 0.12), (0.13, 0.5), (0.12, 1.2), (0.14, 1.9), (0.16, 2.04), (0, 2.04)], 8)
    for z, r_ in ((0.22, 0.15), (1.0, 0.15), (1.92, 0.175)):
        a.cyl("Gold", r_, 0.09, (0, 0, z), seg=8, caps=False)
    sp = [Vector((0.138 * math.cos(2.5 * 2 * math.pi * t), 0.138 * math.sin(2.5 * 2 * math.pi * t), 0.32 + 1.55 * t))
          for t in [i / 20 for i in range(21)]]
    tube(a, "Ember", sp, 0.022, seg=3, caps=True)                                       # spirale de braise
    lathe(a, "Iron", [(0, 2.0), (0.17, 2.0), (0.31, 2.3), (0.29, 2.36), (0, 2.33)], 8)  # coupelle
    for i in range(6):                                                                  # panier de 6 lattes
        t = 2 * math.pi * i / 6
        strut(a, "Iron", (0.27 * math.cos(t), 0.27 * math.sin(t), 2.28), (0.43 * math.cos(t), 0.43 * math.sin(t), 3.02), 0.03)
    for z, r_ in ((2.62, 0.355), (2.98, 0.425)):
        ring(a, "Iron", (0, 0, z), Matrix.Identity(3), r_, 0.03, n=12, seg=3)
    for i in range(5):                                                                  # braises dans le panier
        t = 2 * math.pi * i / 5 + 0.4
        diamond(a, "Ember", (0.14 * math.cos(t), 0.14 * math.sin(t), 2.42), 0.09, 0.09, 0.07)
    a.group = "Flame"
    flame_tongue(a, "Fire", (0, 0, 2.38), 1.15, 0.19, twist=0.9, seg=5, n=6)
    for i in range(4):
        t = 2 * math.pi * i / 4 + 0.6
        flame_tongue(a, "Fire", (0.14 * math.cos(t), 0.14 * math.sin(t), 2.4), 0.62 + 0.08 * (i % 2), 0.12, twist=0.7,
                     lean=(0.12 * math.cos(t), 0.12 * math.sin(t)), seg=4, n=5, phase=t)
    a.group = None
    markers = {"Grip": ((0, 0, 1.0), (0, 1, 0)), "Fire": ((0, 0, 3.0), None), "Ember_1": ((0, 0, 3.45), None),
               "Ember_2": ((0.2, 0, 2.9), None)}
    sh = G.normalize(a)
    return dict(cols=V.Cols(), markers=G.shift_markers(markers, sh), sep_hosts={"Ember": "Embers"}, avatar_at=None,
                attrs={"HoldAttach": '"RightGripAttachment"'}, groups_doc=[
        "Torche de pisteur tenue (3,6 studs), d'après la torche de piste `MET_KitSlope_Torch_A` (même panier de lattes "
        "cerclé) : **manche de laque rouge** (`LacquerRed`) à **pommeau et viroles d'or** (`Gold`), **spirale de braise** "
        "autour du manche (`Ember`, Neon), coupelle, 6 lattes et 2 cercles de fer (`Iron`), 5 braises (`Ember`).",
        "Groupe `Flame` : 5 langues de flamme torsadées (`Fire`, Neon) ; vacillement proposé (Transparency 0 à 0,25, "
        "8 Hz au plus, comme le brasero du lot M1).",
        "Repères : `Grip` (milieu du manche ; regard vers l'avant de l'avatar : la torche est tenue **debout**) = main "
        "droite (`RightGripAttachment`) ; `Fire` (lumière de 40 studs de la capacité `Torch`, code) ; braises `Ember_1`, "
        "`Ember_2` (Part séparée `Embers`)."])


# =========================================================================================================
# 2. DAMEUSE DOREE (GroomerGold, Mythique, Skin) : HABILLAGE de MET_Vehicle_Groomer_A (meme pivot, meme contrat que le
#    kit de la dameuse : piece:PivotTo(dameuse:GetPivot())). Places par lancer de rayons sur le FBX de la dameuse :
#    lisere de braise sur les flancs et autour du toit, 3 phares d'or sur le toit (capacite « Phares d'or »), rambarde
#    d'or autour du plateau arriere (3 passagers), soleil d'or a coeur de braise sur la lame.
def side_runs(sx, z, y0, y1, step=0.25, off=0.07, jump=0.08):
    runs, cur, prev = [], [], None
    y = y0
    while y <= y1 + 1e-6:
        loc, nrm, idx = G.hit(GR_BVH, (sx * 20, y, z), (-sx, 0, 0))
        if loc is None or GR_KEYS[idx] not in ("Primary", "Iron", "GlassDark", "Secondary"):
            if len(cur) > 1:
                runs.append(cur)
            cur, prev = [], None
        else:
            x = loc.x + sx * off
            if prev is not None and abs(x - prev) > jump:
                if len(cur) > 1:
                    runs.append(cur)
                cur = []
            cur.append(Vector((x, y, z)))
            prev = x
        y += step
    if len(cur) > 1:
        runs.append(cur)
    return runs


def top_z(x, y):
    loc, _, _ = G.hit(GR_BVH, (x, y, 40), (0, 0, -1))
    return loc.z if loc is not None else None


def b_groomer_gold(a):
    sec0, sec1 = GR_BOX["Secondary"]
    # lisere de braise : flancs de la cabine et du compartiment moteur (z = 5), contour du toit
    nrun = 0
    for sx in (-1, 1):
        for run in side_runs(sx, 5.0, -2.6, 8.9, step=0.75):
            tube(a, "Ember", run, 0.06, seg=4, caps=True)
            nrun += 1
    zr = (sec0.z + sec1.z) / 2
    m = 0.07
    rect = [(sec0.x - m, sec0.y - m), (sec1.x + m, sec0.y - m), (sec1.x + m, sec1.y + m), (sec0.x - m, sec1.y + m)]
    tube(a, "Ember", [Vector((x, y, zr)) for x, y in rect], 0.06, seg=4, closed=True, smooth=False)
    # 3 phares d'or a l'arriere du toit (lentille GoldLight vers l'avant)
    beams = {}
    for i, x in enumerate((-2.2, 0.0, 2.2)):
        yb = sec0.y + 0.75
        a.box("Gold", (0.5, 0.5, 0.1), (x, yb, sec1.z + 0.05))
        a.cyl("Gold", 0.06, 0.25, (x, yb, sec1.z + 0.1), seg=5, caps=False)
        a.cyl("Gold", 0.3, 0.55, (x, yb - 0.28, sec1.z + 0.62), rot=(R(-90), 0, 0), seg=8)
        ring(a, "Gold", (x, yb + 0.29, sec1.z + 0.62), Matrix.Rotation(R(-90), 3, "X"), 0.3, 0.04, n=8, seg=3)
        a.cyl("GoldLight", 0.25, 0.04, (x, yb + 0.27, sec1.z + 0.62), rot=(R(-90), 0, 0), seg=8)
        diamond(a, "Ember", (x, yb - 0.05, sec1.z + 1.0), 0.07, 0.07, 0.12)
        beams[f"Beam_{i + 1}"] = ((x, yb + 0.33, sec1.z + 0.62), (0, 1, 0))
    # rambarde d'or du plateau arriere (3 passagers debout)
    posts = [(sx * 4.6, y) for sx in (-1, 1) for y in (-3.0, -5.0, -7.0)] + [(-2.3, -7.0), (0.0, -7.0), (2.3, -7.0)]
    base = {p: top_z(*p) for p in posts}
    zd = max(z for z in base.values() if z is not None)
    for (x, y), z in base.items():
        strut(a, "Gold", (x, y, (z if z is not None else zd) - 0.05), (x, y, zd + 2.0), 0.07, seg=4)
    for zz in (zd + 2.0, zd + 1.05):
        tube(a, "Gold", [(-4.6, -3.0, zz), (-4.6, -7.0, zz), (4.6, -7.0, zz), (4.6, -3.0, zz)], 0.06, seg=4, caps=True,
             smooth=False)
    passengers = {f"Passenger_{i + 1}": ((x, y, top_z(x, y) or zd), (0, 1, 0))
                  for i, (x, y) in enumerate(((-2.3, -5.0), (0.0, -5.6), (2.3, -5.0)))}
    # soleil d'or a coeur de braise sur la lame (devant le moule concave)
    yb = max(G.hit(GR_BVH, (x, 40, z), (0, -1, 0))[0].y for x in (-0.9, 0, 0.9) for z in (1.2, 2.1, 3.0)) + 0.1
    C = Vector((0, yb, 2.1))
    rx = Matrix.Rotation(R(-90), 3, "X")
    sun(a, "Gold", C, rx, 0.55, n_rays=12, r_tube=0.06, ray=(0.42, 0.26), w=0.08, n=14)
    diamond(a, "Ember", tuple(C + Vector((0, 0.06, 0))), 0.3, 0.1, 0.3)
    hx, hy, hz = G.sym_anchor(a, GR_BOX["_all"])
    INFO["groomer"] = dict(anchor=(hx, hy, hz), runs=nrun, deck=zd)
    markers = dict(beams)
    markers.update(passengers)
    markers.update({"Ember_1": ((-2.2, sec0.y + 0.7, sec1.z + 1.2), None), "Ember_2": ((2.2, sec0.y + 0.7, sec1.z + 1.2), None),
                    "Ember_3": (tuple(C + Vector((0, 0.3, 0))), None)})
    return dict(cols=V.Cols(), markers=markers, sep_hosts={"Ember": "Embers"},
                attrs={"OverlayOf": '"MET_Vehicle_Groomer_A"'}, groups_doc=[
        "**Habillage** de `MET_Vehicle_Groomer_A` (attribut `OverlayOf`), **même contrat que le kit de la dameuse** : "
        "boîte `_Anchor` symétrique = boîte de la dameuse (X ± "
        f"{V.fr(round(hx, 2))}, Y ± {V.fr(round(hy, 2))}, Z 0 à {V.fr(round(hz, 2))} studs Blender), donc "
        "`piece:PivotTo(dameuse:GetPivot())` suffit. Pièces placées par **lancer de rayons sur le FBX de la dameuse** "
        "(rien ne flotte ni ne rentre dans la carrosserie).",
        f"**Liseré de braise** (`Ember`, Neon) : {nrun} filets le long des flancs (cabine et compartiment moteur, à "
        "5 studs du sol) et un cadre autour du toit.",
        "**Phares d'or** (capacité « Phares d'or », 3 passagers) : 3 projecteurs d'or à l'arrière du toit, lentilles "
        "`GoldLight` (Neon) tournées vers l'avant, braise au sommet ; repères `Beam_1` à `Beam_3` (faisceaux du code, la "
        "nuit).",
        "**Rambarde d'or** autour du plateau arrière (9 montants, 2 lisses) : les 3 passagers s'y tiennent debout "
        "(repères `Passenger_1` à `_3`, regard vers l'avant). **Soleil d'or à 12 rayons** et cœur de braise sur la lame.",
        "Recoloration du corps par le code (proposition, section « Recoloration de la dameuse ») : `_Primary` or, "
        "`_Secondary` laque rouge, `_Accent` obsidienne, `_Light` `GoldLight`."])


# =========================================================================================================
# 3. CANON A NEIGE DORE (SnowCannonGold, Legendaire, emplacement SnowCannon au depart d'une piste) : canon a ventilateur
#    sur traineau : fut de nacre, cerclages, couronne de buses et fourche d'or, turbine d'acier (groupe `Fan`, tourne),
#    voyant `GoldLight`.
def b_snow_cannon(a):
    for sx in (-1, 1):                                                                  # traineau
        x = sx * 1.7
        tube(a, "Iron", [(x, -2.3, 0.12), (x, 1.8, 0.12), (x, 2.3, 0.22), (x, 2.55, 0.5)], 0.13, seg=4, caps=True,
             smooth=False, twist=math.pi / 4)
    for y in (-1.8, 1.3):
        strut(a, "Iron", (-1.7, y, 0.2), (1.7, y, 0.2), 0.09)
    a.cyl("Iron", 0.95, 0.3, (0, 0, 0.22), seg=12)                                     # couronne d'orientation
    a.cyl("Iron", 0.28, 2.7, (0, 0, 0.5), seg=8)                                       # mat
    P = Vector((0, 0, 4.3))
    strut(a, "Gold", (-1.62, 0, 3.2), (1.62, 0, 3.2), 0.13)                            # fourche d'or
    for sx in (-1, 1):
        strut(a, "Gold", (sx * 1.62, 0, 3.08), (sx * 1.62, 0, 4.3), 0.13)
        a.uvsphere("Gold", 0.24, (sx * 1.62, 0, 4.3), seg=8, rings=5)
    a.cyl("Gold", 0.36, 0.2, (0, 0, 3.05), seg=8)
    Mb = Matrix.Translation(P) @ Matrix.Rotation(R(-65), 4, "X")                       # axe du fut : avant, +25°
    lathe(a, "Pearl", [(1.3, -1.5), (1.4, -1.3), (1.42, -0.4), (1.36, 0.6), (1.18, 1.45), (1.08, 1.7)], 16, Mx=Mb)
    M3 = Mb.to_3x3()
    for zl, r_ in ((-1.3, 1.44), (0.25, 1.43), (1.5, 1.2)):
        ring(a, "Gold", tuple(Mb @ Vector((0, 0, zl))), M3, r_, 0.07, n=16, seg=4)
    ring(a, "Gold", tuple(Mb @ Vector((0, 0, 1.74))), M3, 1.02, 0.08, n=16, seg=4)    # couronne de buses
    for i in range(12):
        t = 2 * math.pi * i / 12
        a.cyl("Gold", 0.06, 0.16, tuple(Mb @ Vector((0.88 * math.cos(t), 0.88 * math.sin(t), 1.7))),
              rot=Mb.to_euler(), seg=5)
    a.cyl("Iron", 0.98, 0.03, tuple(Mb @ Vector((0, 0, 1.69))), rot=Mb.to_euler(), seg=16)          # fond de la bouche
    for r_ in (1.22, 0.78):                                                                          # grille arriere
        ring(a, "Iron", tuple(Mb @ Vector((0, 0, -1.78))), M3, r_, 0.04, n=16, seg=3)
    for i in range(8):
        t = 2 * math.pi * i / 8
        strut(a, "Iron", tuple(Mb @ Vector((0, 0, -1.78))), tuple(Mb @ Vector((1.25 * math.cos(t), 1.25 * math.sin(t), -1.78))),
              0.035, seg=3)
    a.group = "Fan"
    a.cone("Steel", 0.28, 0.3, tuple(Mb @ Vector((0, 0, -1.62))), rot=(Mb @ Matrix.Rotation(R(180), 4, "X")).to_euler(),
           seg=8)
    for i in range(6):
        t = 2 * math.pi * i / 6
        bl = Matrix.Rotation(t, 4, "Z") @ Matrix.Translation((0.7, 0, -1.6)) @ Matrix.Rotation(R(28), 4, "X")
        a.box("Steel", (0.95, 0.34, 0.04), tuple(Mb @ bl.to_translation()), rot=(Mb @ bl).to_euler())
    a.group = None
    a.cyl("Gold", 0.12, 0.3, (-1.62, 0, 4.5), seg=6)                                   # voyant de marche
    a.uvsphere("GoldLight", 0.14, (-1.62, 0, 4.86), seg=8, rings=5)
    spray = Mb @ Vector((0, 0, 1.75))
    d = (M3 @ Vector((0, 0, 1))).normalized()
    markers = {"Spray": (tuple(spray), tuple(d)), "FanPivot": (tuple(Mb @ Vector((0, 0, -1.6))), tuple(d)),
               "Glint": (tuple(Mb @ Vector((0, 1.05, 1.74))), None), "Glint_2": ((-1.62, 0, 4.86), None)}
    cols = [("Base", (-1.85, -2.4, 0), (1.85, 2.6, 0.55)), ("Mast", (-0.35, -0.35, 0.5), (0.35, 0.35, 3.2)),
            ("Barrel", (-1.45, -1.6, 3.0), (1.45, 1.9, 5.9))]
    sh = G.normalize(a)
    return dict(cols=cols_of(cols, sh), markers=G.shift_markers(markers, sh), sep_hosts={"Glint": "Glint"},
                avatar_at=None, groups_doc=[
        "Canon à ventilateur sur traîneau, posé au départ d'une piste (emplacement `SnowCannon`, 1 par piste) : patins, "
        "traverses, couronne d'orientation et mât de fer (`Iron`) ; **fourche, rotules et cerclages d'or** (`Gold`) ; "
        "**fût de nacre** (`Pearl`) incliné de 25° vers l'avant ; **couronne de 12 buses d'or** à la bouche ; grille "
        "arrière de fer.",
        "Groupe `Fan` : **turbine d'acier** à 6 pales (`Steel`) derrière la grille : elle tourne autour du repère "
        "`FanPivot` (axe du fût ; 1 tour par seconde proposé, arrêt au-delà de 120 studs).",
        "Signature Légendaire (§55.2) : or, **voyant `GoldLight`** (Neon) au sommet de la fourche, scintillement "
        "`Glint` (Part séparée `Glint` : couronne de buses et voyant). Repère `Spray` (bouche, regard selon l'axe du "
        "fût) : jet de neige du code.",
        "Collisions : 3 boîtes (`Base`, `Mast`, `Barrel`)."])


# =========================================================================================================
# 4. LANTERNE VOLANTE (GadgetSkyLantern, Legendaire, Instant) : lanterne de papier dore allume (Neon), 5 cotes d'or,
#    anneau et fils d'or, bruleur et flamme, gland d'or. On la tient par l'anneau, puis elle s'eleve (code).
def b_sky_lantern(a):
    prof = [(0.5, 0.45), (0.62, 0.8), (0.72, 1.4), (0.7, 1.9), (0.55, 2.3), (0.3, 2.55), (0, 2.63)]
    lathe(a, "PaperGold", prof, 10)
    for i in range(5):
        t = 2 * math.pi * i / 5 + math.pi / 10
        pts = [Vector(((r_ + 0.018) * math.cos(t), (r_ + 0.018) * math.sin(t), z)) for r_, z in prof[:-1]]
        tube(a, "Gold", pts, 0.02, seg=3, caps=False)
    ring(a, "Gold", (0, 0, 0.45), Matrix.Identity(3), 0.51, 0.03, n=12, seg=4)
    for i in range(4):
        t = 2 * math.pi * i / 4
        strut(a, "Gold", (0.5 * math.cos(t), 0.5 * math.sin(t), 0.45), (0.05 * math.cos(t), 0.05 * math.sin(t), 0.3), 0.012,
              seg=3)
    a.cyl("Gold", 0.07, 0.06, (0, 0, 0.26), seg=6)
    diamond(a, "Fire", (0, 0, 0.36), 0.06, 0.06, 0.06)
    flame_tongue(a, "Fire", (0, 0, 0.36), 0.3, 0.06, seg=4, n=4)
    a.cyl("Gold", 0.02, 0.12, (0, 0, 0.14), seg=4, caps=False)                         # gland
    a.cone("Gold", 0.06, 0.16, (0, 0, 0.16), rot=(R(180), 0, 0), seg=6)
    markers = {"Grip": ((0, 0, 0.45), (0, 1, 0)), "Flame": ((0, 0, 0.45), None), "Glint": ((0, 0, 2.3), None),
               "Glint_2": ((0, 0, 0.36), None)}
    sh = G.normalize(a)
    return dict(cols=V.Cols(), markers=G.shift_markers(markers, sh), sep_hosts={"Glint": "Glint"}, avatar_at=None,
                attrs={"HoldAttach": '"RightGripAttachment"'}, groups_doc=[
        "Lanterne volante de 2,6 studs : **papier doré allumé** (`PaperGold`, Neon #F5C878 : elle éclaire de l'intérieur), "
        "5 côtes, anneau, 4 fils et gland d'or (`Gold`), brûleur et flamme (`Fire`, Neon).",
        "Usage (capacité `Beacon`) : tenue par l'anneau (`Grip`, main droite), puis **elle s'élève** et reste visible de "
        "toute la vallée 2 minutes (montée, balancement ± 6° et tour lent du code). Scintillement `Glint` (Part séparée)."])


# =========================================================================================================
# 5. TRAIN DE LUGES (RideSledTrain, Legendaire, Ride) : luge de tete doree (patins d'or a crosse enroulee, plateau de
#    bois, flancs de laque rouge, lanterne de proue), attelage d'or a l'arriere (le convoi de 3 joueurs s'y accroche).
def b_sled_train(a):
    for sx in (-1, 1):
        x = sx * 0.78
        pts = [(x, -2.75, 0.32), (x, -2.55, 0.08), (x, -2.0, 0.04), (x, 1.6, 0.04), (x, 2.35, 0.16), (x, 2.85, 0.55),
               (x, 3.0, 0.98), (x, 2.82, 1.25), (x, 2.6, 1.18)]
        tube(a, "Gold", pts, 0.085, seg=4, caps=True, smooth=False, twist=math.pi / 4)
        for y in (-2.1, -0.6, 0.9):
            strut(a, "Gold", (x, y, 0.08), (x * 0.95, y, 0.82), 0.05, seg=4)
        a.box("LacquerRed", (0.06, 4.1, 0.42), (sx * 0.86, -0.35, 1.12))               # flanc peint
        tube(a, "Gold", [(sx * 0.89, -2.4, 1.34), (sx * 0.89, 1.7, 1.34)], 0.04, seg=4, caps=True, smooth=False)
    for i in range(7):                                                                  # plateau de lattes
        y = -2.3 + i * 0.6
        a.box("WoodLight", (1.66, 0.5, 0.1), (0, y, 0.87))
    for y in (-2.1, 0.9):
        a.box("WoodLight", (1.7, 0.16, 0.14), (0, y, 0.74))
    a.box("LacquerRed", (1.66, 0.12, 0.62), (0, 1.86, 1.2), rot=(R(-22), 0, 0))        # proue
    a.box("WoodLight", (1.5, 0.12, 0.7), (0, -2.35, 1.3), rot=(R(12), 0, 0))           # dossier
    # lanterne de proue (lueur chaude) sur une hampe d'or
    strut(a, "Gold", (0, 2.0, 1.4), (0, 2.1, 2.2), 0.04, seg=4)
    a.box("Gold", (0.3, 0.3, 0.05), (0, 2.1, 2.2))
    a.box("Light", (0.22, 0.22, 0.3), (0, 2.1, 2.38))
    a.cone("Gold", 0.22, 0.16, (0, 2.1, 2.53), seg=4, twist=R(45), smooth=False)
    # attelage d'or et corde lovee a l'arriere ; corde de traction a l'avant
    strut(a, "Gold", (-0.5, -2.6, 0.55), (0.5, -2.6, 0.55), 0.06, seg=4)
    strut(a, "Gold", (0, -2.6, 0.55), (0, -2.85, 0.55), 0.06, seg=4)
    ring(a, "Gold", (0, -3.03, 0.55), Matrix.Rotation(R(90), 3, "Y"), 0.17, 0.035, n=10, seg=4)
    for i, r_ in enumerate((0.3, 0.25, 0.2)):
        ring(a, "Rope", (0.35, -1.85, 0.97 + 0.05 * i), Matrix.Identity(3), r_, 0.035, n=10, seg=4)
    for sx in (-1, 1):
        tube(a, "Rope", [(sx * 0.78, 2.7, 1.2), (sx * 0.6, 3.1, 0.7), (sx * 0.3, 3.4, 0.15), (0, 3.55, 0.05)], 0.035, seg=4)
    markers = {"Seat": ((0, -0.7, 0.92), (0, 1, 0)), "Runner_FL": ((-0.78, 1.6, 0.0), (0, 1, 0)),
               "Runner_FR": ((0.78, 1.6, 0.0), (0, 1, 0)), "Runner_BL": ((-0.78, -2.0, 0.0), (0, 1, 0)),
               "Runner_BR": ((0.78, -2.0, 0.0), (0, 1, 0)), "Rope": ((0, 3.55, 0.05), None), "Trail": ((0, -2.75, 0.05), None),
               "Hitch": ((0, -3.03, 0.55), (0, -1, 0)), "Glint": ((0, 2.1, 2.4), None)}
    cols = [("Hull", (-0.92, -2.8, 0.0), (0.92, 2.6, 1.3))]
    sh = G.normalize(a)
    return dict(cols=cols_of(cols, sh), markers=G.shift_markers(markers, sh), sep_hosts={"Glint": "Glint"},
                avatar_at=None, attrs={"RidePose": '"Sled"'}, groups_doc=[
        "Luge de tête de 6,8 studs (la luge commune `MET_Glisse_Luge_A` en fait 4,5) : **patins d'or à crosse "
        "enroulée** et montants d'or (`Gold`), plateau de 7 lattes et dossier de bois clair (`WoodLight`, texture déjà "
        "envoyée), **flancs et proue de laque rouge** (`LacquerRed`), lisses d'or.",
        "**Lanterne de proue** (`Light`, Neon chaud) sur une hampe d'or ; scintillement `Glint` (Part séparée).",
        "**Attelage d'or** à l'arrière (barre et anneau) : repère `Hitch` (regard vers l'arrière) où le convoi de "
        "3 joueurs s'accroche (capacité `Convoy`, code) ; corde lovée sur le plateau (+1 place de sac), corde de "
        "traction devant (`Rope`).",
        "Mêmes repères que la luge commune : `Seat`, `Runner_FL/FR/BL/BR`, `Rope`, `Trail` ; collision `Hull`."])


# =========================================================================================================
# 6. COR DES ALPES DORE (HornGold, Legendaire, Instant) : modele dans le repere de l'avatar qui joue (avatar a
#    l'origine, regard +Y) : embouchure d'or devant la bouche, long tube de bois qui descend vers l'avant, pavillon peint
#    (laque rouge, edelweiss d'or) pose au sol ; bagues d'or.
HORN = [Vector(p) for p in ((0, 0.6, 4.25), (0, 1.6, 3.80), (0, 3.0, 3.17), (0, 4.5, 2.5), (0, 6.0, 1.82), (0, 7.1, 1.25),
                            (0, 7.8, 0.85), (0, 8.3, 0.68), (0, 8.75, 0.72), (0, 9.1, 0.95))]
# le tube descend jusqu'a toucher la neige (le pavillon est pose au sol) ; l'embouchure reste devant la bouche
HORN = [Vector((p.x, p.y, p.z - 0.4 * min(1.0, max(0.0, (p.y - 0.6) / 6.5)))) for p in HORN]


def b_horn(a):
    rad = lambda t: 0.06 + 0.22 * t ** 1.4
    tube(a, "WoodLight", HORN, rad, seg=8, caps=True)
    d = (HORN[-1] - HORN[-2]).normalized()
    Mb = Matrix.Translation(HORN[-1]) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    lathe(a, "WoodLight", [(0.24, -0.02), (0.3, 0.2), (0.4, 0.38), (0.6, 0.52), (0.66, 0.58)], 12, Mx=Mb)
    lathe(a, "LacquerRed", [(0.0, 0.45), (0.38, 0.52), (0.63, 0.6)], 12, Mx=Mb)        # pavillon peint
    ring(a, "Gold", tuple(Mb @ Vector((0, 0, 0.6))), Mb.to_3x3(), 0.66, 0.04, n=14, seg=4)
    star = [Mb @ Vector((0, 0, 0.615))]
    for i in range(12):
        t = 2 * math.pi * i / 12
        r_ = 0.26 if i % 2 == 0 else 0.09
        star.append(Mb @ Vector((r_ * math.cos(t), r_ * math.sin(t), 0.615)))
    a.faces("Gold", [tuple(p) for p in star], [(0, 1 + i, 1 + (i + 1) % 12) for i in range(12)])
    a.uvsphere("Gold", 0.05, tuple(Mb @ Vector((0, 0, 0.625))), seg=6, rings=4)
    # embouchure et bagues d'or
    a.cyl("Gold", 0.075, 0.22, tuple(HORN[0] - (HORN[1] - HORN[0]).normalized() * 0.18),
          rot=(HORN[1] - HORN[0]).to_track_quat("Z", "Y").to_euler(), seg=8, r2=0.055)
    for t in (0.08, 0.3, 0.55, 0.8):
        i = t * (len(HORN) - 1)
        i0 = int(i)
        p = HORN[i0].lerp(HORN[i0 + 1], i - i0)
        dd = (HORN[i0 + 1] - HORN[i0]).normalized()
        a.cyl("Gold", rad(t) + 0.025, 0.12, tuple(p - dd * 0.06), rot=dd.to_track_quat("Z", "Y").to_euler(), seg=8,
              caps=False)
    grip = HORN[0].lerp(HORN[1], 0.95)
    markers = {"Grip": (tuple(grip), (0, 1, 0)), "Mouth": (tuple(HORN[0]), (0, 1, 0)),
               "Bell": (tuple(Mb @ Vector((0, 0, 0.62))), tuple(d)), "Glint": (tuple(Mb @ Vector((0, 0.66, 0.6))), None)}
    sh = G.normalize(a)
    INFO["horn_sh"] = sh
    return dict(cols=V.Cols(), markers=G.shift_markers(markers, sh), sep_hosts={"Glint": "Glint"}, avatar_at=None,
                attrs={"HoldAttach": '"RightGripAttachment"', "HoldPose": '"Horn"'}, groups_doc=[
        "Cor des Alpes de 9,7 studs (un vrai fait 3,5 m : raccourci pour rester lisible à côté d'un avatar de 5 studs) : "
        "long tube conique de **bois clair** (`WoodLight`, texture déjà envoyée) qui descend de la bouche vers le sol, "
        "pavillon relevé posé sur la neige ; **embouchure et 4 bagues d'or** (`Gold`) ; **pavillon peint** de laque "
        "rouge (`LacquerRed`) à **edelweiss d'or** et cercle d'or.",
        "Modélisé dans le repère de l'avatar qui joue : `Mouth` (embouchure, devant la bouche), `Grip` (main droite sur "
        "le tube), `Bell` (pavillon : écho et notes du code) ; pose « Horn » à animer (Lead). Scintillement `Glint`."])


# =========================================================================================================
# 7. GRAPPIN DE MONTAGNE (GearGrapple, Legendaire, Gear Hold) : lanceur a poignee de bois, canon et tambour de fer,
#    corde lovee, bagues d'or ; grappin d'or a 3 griffes (groupe `Hook` : le code le lance le long de la corde).
def b_grapple(a):
    ZB = 0.78
    a.hull("WoodDark", [(x, y, z) for x in (-0.11, 0.11) for (y, z) in ((-0.12, 0.0), (0.12, 0.0), (0.02, ZB - 0.05),
                                                                           (0.26, ZB - 0.05))])          # poignee
    a.box("Iron", (0.26, 0.95, 0.3), (0, 0.3, ZB + 0.05))                              # boitier
    a.box("WoodDark", (0.24, 0.5, 0.16), (0, -0.35, ZB - 0.02))                        # talon
    a.cyl("Iron", 0.12, 1.25, (0, 0.55, ZB + 0.08), rot=(R(-90), 0, 0), seg=8)         # canon
    for y in (0.95, 1.68):
        a.cyl("Gold", 0.15, 0.1, (0, y, ZB + 0.08), rot=(R(-90), 0, 0), seg=8, caps=False)
    tube(a, "Iron", [(0, 0.2, ZB - 0.12), (0, 0.2, ZB - 0.32), (0, 0.42, ZB - 0.36), (0, 0.5, ZB - 0.12)], 0.025, seg=4)
    a.box("Gold", (0.04, 0.05, 0.16), (0, 0.32, ZB - 0.2), rot=(R(15), 0, 0))          # detente
    a.cyl("Iron", 0.05, 0.42, (-0.21, 0.35, ZB - 0.02), rot=(0, R(90), 0), seg=6)      # axe du tambour
    a.cyl("Rope", 0.27, 0.26, (0.16, 0.35, ZB - 0.02), rot=(0, R(90), 0), seg=10)      # tambour de corde
    for k in range(3):
        ring(a, "Gold" if k != 1 else "Rope", (0.16 + 0.04 + 0.09 * k, 0.35, ZB - 0.02), Matrix.Rotation(R(90), 3, "Y"),
             0.29, 0.03, n=10, seg=4)
    tube(a, "Rope", [(0.16, 0.6, ZB + 0.1), (0.1, 1.1, ZB + 0.2), (0.04, 1.6, ZB + 0.2)], 0.025, seg=4)
    a.group = "Hook"
    a.cyl("Gold", 0.05, 0.62, (0, 1.73, ZB + 0.08), rot=(R(-90), 0, 0), seg=6)
    ring(a, "Gold", (0, 1.75, ZB + 0.08), Matrix.Rotation(R(90), 3, "Y"), 0.08, 0.025, n=8, seg=4)
    tip = Vector((0, 2.35, ZB + 0.08))
    for k in range(3):
        t = 2 * math.pi * k / 3 + math.pi / 2
        u = Vector((math.cos(t), 0, math.sin(t)))
        pts = [tip, tip + u * 0.18 + Vector((0, 0.06, 0)), tip + u * 0.33 - Vector((0, 0.08, 0)),
               tip + u * 0.33 - Vector((0, 0.26, 0)), tip + u * 0.22 - Vector((0, 0.36, 0))]
        tube(a, "Gold", pts, lambda s: 0.055 * (1 - 0.8 * s) + 0.008, seg=4, caps=True)
    a.uvsphere("Gold", 0.08, tuple(tip), seg=6, rings=4)
    a.group = None
    markers = {"Grip": ((0, 0.02, 0.4), (0, 1, 0)), "Muzzle": ((0, 1.73, ZB + 0.08), (0, 1, 0)),
               "HookPivot": ((0, 1.73, ZB + 0.08), (0, 1, 0)), "Glint": (tuple(tip), None)}
    sh = G.normalize(a)
    return dict(cols=V.Cols(), markers=G.shift_markers(markers, sh), sep_hosts={"Glint": "Glint"}, avatar_at=None,
                attrs={"HoldAttach": '"RightGripAttachment"'}, groups_doc=[
        "Lanceur de 2,8 studs : poignée et talon de **bois sombre** (`WoodDark`, texture déjà envoyée), boîtier, canon, "
        "pontet et axe de **fer** (`Iron`), **tambour de corde** (`Rope`) cerclé d'or, bagues et détente d'or.",
        "Groupe `Hook` : **grappin d'or à 3 griffes** (`Gold`) à la bouche ; le code le lance vers un rocher ou un pylône "
        "balisé (40 studs) en tirant une corde (Beam du code) depuis `Muzzle` ; `HookPivot` = départ du grappin.",
        "Repères : `Grip` (poignée, regard vers l'avant) = main droite (`RightGripAttachment`) ; scintillement `Glint`."])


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


add("GadgetTorch", b_torch, 1200, "Mythic", "Gadget", "Hold", "torche des flambeaux", "3/3/3/3/2/1 = 15")
add("GroomerGold", b_groomer_gold, 1500, "Mythic", "Skin", "SkinGroomer", "habillage de la dameuse dorée", "4/3/3/3/2/1 = 16")
add("SnowCannonGold", b_snow_cannon, 2000, "Legendary", "Equipment", "SnowCannon", "canon à neige doré", "3/4/2/2/1/1 = 13")
add("GadgetSkyLantern", b_sky_lantern, 800, "Legendary", "Gadget", "Instant", "lanterne volante", "2/4/3/2/1/0 = 12")
add("RideSledTrain", b_sled_train, 1500, "Legendary", "Ride", "Ride", "luge de tête du train de luges", "3/4/2/2/1/1 = 13")
add("HornGold", b_horn, 1500, "Legendary", "Gadget", "Instant", "cor des Alpes doré", "3/4/2/1/1/1 = 12")
add("GearGrapple", b_grapple, 1200, "Legendary", "Gear", "Hold", "grappin de montagne", "2/4/2/2/1/1 = 12")

GROOMER_PAINT = {"Primary": ("Gold", "E2B03C", "Metal"), "Secondary": ("LacquerRed", "A3161F", "SmoothPlastic"),
                 "Accent": ("Obsidian", "1A1617", "SmoothPlastic"), "Light": ("GoldLight", "FFD27A", "Neon")}


# =========================================================================================================
# Rendus
def composite(by, coll, cid, card=False):
    if cid == "GroomerGold":
        base = [o for o in G.import_fbx(root, GROOMER_FBX, coll) if G.key_of(o) != "Anchor"]
        G.paint(base, COLORS, EMIT, {k: v[0] for k, v in GROOMER_PAINT.items()}, card)
        extra = [o.copy() for o in by["MET_Collection_GroomerGold"] if G.key_of(o) != "Anchor"]
    else:
        base = []
        extra = [o.copy() for o in by[f"MET_Collection_{cid}"] if G.key_of(o) != "Anchor"]
    for o in extra:
        coll.objects.link(o)
    G.paint(extra, COLORS, EMIT, None, card)
    out = base + extra
    for o in out:
        o.hide_render = False
    return out


CARD_DIR = {"GadgetTorch": (1.0, 1.2, 0.55), "GroomerGold": (1.0, 1.25, 0.6), "SnowCannonGold": (1.1, 1.2, 0.55),
            "GadgetSkyLantern": (1.0, 1.3, 0.45), "RideSledTrain": (1.1, 1.0, 0.75), "HornGold": (1.3, 0.55, 0.5),
            "GearGrapple": (1.3, 0.8, 0.55)}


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
    tiles = S.render_tiles(sc, built, mdir, "colM3_tmp", ref, res=(620, 480), samples=32)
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
    for cid, lab, direction in (("GadgetTorch", "GadgetTorch : Grip dans la main droite (tenue debout)", (1.2, 1.0, 0.5)),
                                ("GadgetSkyLantern", "GadgetSkyLantern : tenue par l'anneau", (1.2, 1.0, 0.4)),
                                ("GearGrapple", "GearGrapple : Grip dans la main droite", (1.2, 0.9, 0.5))):
        coll = bpy.data.collections.new(f"P_{cid}")
        sc.collection.children.link(coll)
        objs = composite(by, coll, cid)
        grip = Vector(info[cid]["markers"]["Grip"][0])
        for o in objs:
            o.matrix_world = Matrix.Translation((hand - grip) * U) @ o.matrix_world
        ppl = V.person(coll, 0.0, 0.0)
        out_tiles.append(G.shot(sc, Vector((-1.5, -1.5, 0)), Vector((3.2, 4.5, 6.2)),
                                os.path.join(mdir, f"colM3_porte_{cid.lower()}.png"), lab, direction))
        for o in objs + ppl:
            o.hide_render = True
    # cor des Alpes : embouchure devant la bouche de l'avatar (repere de l'avatar)
    coll = bpy.data.collections.new("P_Horn")
    sc.collection.children.link(coll)
    objs = composite(by, coll, "HornGold")
    mouth = Vector(info["HornGold"]["markers"]["Mouth"][0])
    for o in objs:
        o.matrix_world = Matrix.Translation((Vector((0, 0.6, 4.25)) - mouth) * U) @ o.matrix_world
    ppl = V.person(coll, 0.0, 0.0)
    out_tiles.append(G.shot(sc, Vector((-1.5, -1.0, 0)), Vector((1.5, 10.5, 5.2)), os.path.join(mdir, "colM3_porte_horn.png"),
                            "HornGold : Mouth devant la bouche, pavillon au sol", (1.3, 0.25, 0.35)))
    for o in objs + ppl:
        o.hide_render = True
    # luge de tete avec un avatar a cote ; canon a neige ; dameuse doree (corps recolore + habillage)
    for cid, mn, mx, pp, lab, direction in (
            ("RideSledTrain", (-2.5, -4, 0), (3.5, 4, 5.2), (2.6, 0.0), "RideSledTrain (avatar 5 studs)", (1.1, 0.9, 0.6)),
            ("SnowCannonGold", (-3, -3.5, 0), (5, 3.5, 7.0), (3.4, 0.0), "SnowCannonGold (avatar 5 studs)", (1.1, 1.0, 0.45)),
            ("GroomerGold", (-8, -13.5, 0), (10, 13.5, 12.5), (8.6, 0.0), "GroomerGold : dameuse recolorée + habillage",
             (1.1, 1.0, 0.6))):
        coll = bpy.data.collections.new(f"P_{cid}")
        sc.collection.children.link(coll)
        objs = composite(by, coll, cid)
        ppl = V.person(coll, *pp)
        out_tiles.append(G.shot(sc, Vector(mn), Vector(mx), os.path.join(mdir, f"colM3_porte_{cid.lower()}.png"), lab,
                                direction))
        for o in objs + ppl:
            o.hide_render = True
    S.save_grid(out_tiles, 3, os.path.join(mdir, f"{SLUG}_porte.png"))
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
INTRO = ["Commande : Studio Director, 2026-12-10 (agent Art permanent, DEC-088) : lot M3 = `GadgetTorch` et "
         "`GroomerGold` (Mythiques), puis les **Légendaires qui sont des objets 3D sans modèle** (vérifiés dans "
         "`Config/Catalog` et l'audit v6), par ordre de visibilité en jeu. Mêmes règles que M1 et M2 : **aucun envoi "
         "Open Cloud, aucune insertion Studio**.",
         "",
         "Légendaires du catalogue (22) : déjà modélisés (`PalFoxGold`, `SkisGoldLeaf`, `SkisIvoryGold`, `StatueChamois`, "
         "`ClockAutomaton`, `FirGoldStar`, `Carousel`, `HatTyrol` et le bâton de `CoatLoden`, `LauncherGold`) ; sans "
         "maillage (effets, émote, titre, aura, impact : `FireGolden`, `FireGoldComet`, `EmoteGoldRain`, `TitleKeeper`, "
         "`AuraPolarStar`, `ImpactAvalanche`) ; **recolorations du code** (`Groomer70s`, `SnowmobChrome`). Restaient "
         "**5 objets 3D sans modèle**, tous faits ici, dans l'ordre de visibilité : `SnowCannonGold` (posé au départ d'une "
         "piste), `GadgetSkyLantern` (s'élève, vue de toute la vallée), `RideSledTrain` (glisse), `HornGold` et "
         "`GearGrapple` (tenus).",
         "",
         "**7 FBX** : 6 objets complets et 1 habillage (`GroomerGold`, même contrat que le kit de la dameuse : "
         "`PivotTo(dameuse:GetPivot())`). `GadgetTorch` reprend le dessin de la torche de piste `MET_KitSlope_Torch_A` "
         "(panier de lattes cerclé) en torche tenue : nouveau maillage (la torche de piste est d'un seul tenant, 7,3 studs).",
         "",
         "Budgets : ≤ 2 000 triangles par objet (dameuse : habillage seul, la dameuse fait 7 662 triangles, budget "
         "véhicule 8 000), ≤ 5 MeshParts, une matière par MeshPart, collisions séparées. Signatures (Art Bible §55.2) : "
         "**Mythique** = laque rouge et liseré Neon `Ember`, braises ; **Légendaire** = or #E2B03C, cœur `GoldLight` "
         "#FFD27A ou lueur chaude, scintillement `Glint`, un mouvement doux. Aucune PointLight, aucun texte ni logo, aucune "
         "image nouvelle (bois clair et bois sombre reprennent les textures déjà envoyées).",
         "",
         "**Cartes 512 × 512** (fond transparent, cadrage 3/4) : `assets/icons/collection/<Id>.png` pour les 7 objets "
         "(la dameuse est rendue recolorée avec son habillage)."]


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
    gr = next(m for m in models if m["name"].endswith("GroomerGold"))
    rows += ["", f"Total : **{tot} triangles** pour {len(models)} FBX. Dameuse dorée affichée : 7 662 (dameuse) + "
             f"{gr['rr']['triangles'] - 8} (habillage) = **{7662 + gr['rr']['triangles'] - 8} triangles** (budget véhicule "
             "proposé 8 000 : **dépassé**, voir les limites).",
             "", "Paliers (§55.2) : Légendaire 12 à 14, Mythique 15 à 17 ; notes proposées par l'Art (P, M et Son supposent "
             "les particules, mouvements et sons proposés : rien n'est codé)."]
    keys = ["Clés du lot (couleur et matière posées par la finition, table `EXTRA`) :", "",
            "| Clé | Couleur | Matière | Usage |", "|---|---|---|---|"]
    for k, (hx, mt, *_r, use) in KEYS.items():
        keys.append(f"| `{k}` | #{hx} | {mt} | {use} |")
    keys += ["", "Textures reprises (SurfaceAppearance déjà envoyées) : `WoodLight` (luge, cor des Alpes), `WoodDark` "
             "(grappin)."]
    paint_ = ["La dameuse garde son maillage ; quand l'habillage est porté, le code recolore ses emplacements "
              "(`BuildingModels.ApplyColors` : `_Primary`, `_Secondary`, `_Accent`) et ses feux. Proposition de l'Art "
              "(fichier du **Lead**, aucun habillage de dameuse n'est encore codé) :", "",
              "| Pièce de `MET_Vehicle_Groomer_A` | Couleur | Matière |", "|---|---|---|"]
    for k, (_, hx, mt) in GROOMER_PAINT.items():
        paint_.append(f"| `_{k}` | #{hx} | {mt} |")
    paint_ += ["", "Pose : `MET_Collection_GroomerGold:Clone()`, `PivotTo(dameuse:GetPivot())`, rangée avec les pièces du "
               "kit (`MET_GroomerKit`), sans collision ; soudée si la dameuse roule. Le kit de la dameuse "
               "(`CabPanorama`, `CabHeated`) change la cabine : à contrôler à l'import que le liseré et le cadre du toit "
               "suivent (ils sont posés sur la cabine d'origine)."]
    anim = ["Mouvements et effets proposés (script client commun, §55.3 ; rien n'est codé) :", "",
            "| Objet | Pièce ou groupe | Mouvement ou effet | Repère |", "|---|---|---|---|",
            "| `GadgetTorch` | `Flame` | vacillement ; lumière de 40 studs ; braises | `Fire`, `Ember_1`, `Ember_2` |",
            "| `GroomerGold` | — | faisceaux d'or la nuit (3) ; braises au toit | `Beam_1` à `_3`, `Ember_1` à `_3` |",
            "| `SnowCannonGold` | `Fan` | la turbine tourne (1 tour/s) ; jet de neige | `FanPivot`, `Spray` |",
            "| `GadgetSkyLantern` | Model | monte, se balance ± 6°, tourne lentement (2 min) | `Flame`, `Glint` |",
            "| `RideSledTrain` | — | traînée de neige ; la lanterne se balance ± 5° | `Trail`, `Hitch`, `Glint` |",
            "| `HornGold` | — | 3 notes, écho 1 s après, applaudissements | `Bell`, `Mouth` |",
            "| `GearGrapple` | `Hook` | le grappin part (40 studs) et tire la corde | `HookPivot`, `Muzzle` |"]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Clés et matières", keys),
            ("Recoloration de la dameuse (proposition)", paint_), ("Mouvements", anim)]


LIMITS = ["Rien n'est importé ; aucune capture Studio (qualité haute et basse, éclairage Realistic, à faire à l'import, "
          "DEC-025). Statut : **exécuté localement** (généré, exporté, FBX relus, planches et cartes rendues dans Blender). "
          "Aucun envoi Open Cloud.",
          "**Dameuse dorée** : l'habillage n'est visible que si le Lead le pose (code à écrire, même contrat que le kit) "
          "et recolore la dameuse. **Budget** : la dameuse seule fait déjà 7 662 triangles (budget proposé 8 000) ; "
          "avec l'habillage elle dépasse 8 000 (total dans la synthèse). À trancher : accepter pour un habillage Mythique "
          "rare (une dameuse par joueur), ou retirer la rambarde du plateau (environ 100 triangles) et le liseré des "
          "flancs.",
          "**Cor des Alpes** : 9,7 studs, posé au sol devant l'avatar ; il faut une pose « Horn » (Lead) pour que les "
          "mains et la bouche tombent juste. Sur un avatar Rthro (plus grand), l'embouchure est trop basse.",
          "**Torche, lanterne, grappin** : repère `Grip` regardant vers l'avant de l'avatar (même convention que la "
          "baguette et la boussole) ; à confirmer avec l'animation de tenue.",
          "**Canon à neige doré** : nouvel emplacement `SnowCannon` (COFFRES_V7 §5.5) ; la turbine (`Fan`) est une pièce "
          "séparée pour tourner.",
          "**Cartes** : rendus Blender (Eevee, fond transparent, 512 × 512), pas des captures Studio. Aucune image n'est "
          "envoyée.",
          "Particules, sons, mouvements et capacités : seulement des **repères** et des propositions ; rien n'est codé."]


models = V.run_pipeline(root, "model_collection_lotM3.py", SLUG, "Collection v7, lot M3 (Mythiques et Légendaires)",
                        SPECS, render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                        finish_title="collection v7, lot M3", category=CAT, fiche_prefix="import", finish_prefix="finish")
print(f"COLM3_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)} groomer={INFO.get('groomer')}",
      flush=True)
d = dict(title="Collection v7, lot M3 : torche, dameuse dorée et 5 Légendaires",
         script="model_collection_lotM3.py", blend=f"assets/blender/{CAT}/{SLUG}.blend", models=models,
         renders=([f"assets/models/{CAT}/{SLUG}_sheet.png", f"assets/models/{CAT}/{SLUG}_porte.png"]
                  + [f"assets/icons/collection/{s['cid']}.png" for s in SPECS]) if DO_RENDER else [],
         finish=f"finish_{SLUG}_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-collection-lotM3-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
