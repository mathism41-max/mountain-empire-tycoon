# model_collection_lotM1.py : COLLECTION V7, LOT M1 : objets 3D Mythiques et Divins (les plus rares d'abord)
# (ids de src/shared/Config/Catalog.luau ; descriptions de docs/design/ECONOMIE_BOUTIQUE_V2.md §17.4 et COFFRES_V7 ;
# statut de depart : docs/reports/art-collection-v6-audit-2026-12-09.md, « a modeliser »).
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main, rien telecharge,
# aucune IA generative, aucune ressource exterieure, rien copie d'un autre jeu, aucune marque ni texte (DEC-050).
# Usage : blender --background --factory-startup --python tools/blender/model_collection_lotM1.py -- <racine> [--no-render]
# Produit : assets/blender/collection/collection_lotM1.blend, assets/models/collection/<id>.fbx (+ _parts.json),
#   planches assets/models/collection/collection_lotM1_sheet.png et collection_lotM1_porte.png,
#   cartes 512 x 512 a fond transparent assets/icons/collection/<Id>.png (bande d'ouverture des coffres),
#   tools/blender/finish_collection_lotM1_studio.luau, docs/reports/import-collection-lotM1-<date>.md
#
# Regles (lots 1 a 3) : modele `MET_Collection_<Id>` range dans ReplicatedStorage.MET_Assets.Collection ; une matiere par
# MeshPart (cle de palette) ; pivot au sol au centre de la boite (FinishImport) = origine du script (normalize) ; facade
# cote +Y Blender = -Z Roblox. Budget demande par le Studio Director : <= 2 000 triangles (vise < 1 500), <= 5 MeshParts
# par objet, collisions separees (Parts simples de la finition), aucune MeshPart ne collisionne.
# Signatures (Art Bible §47.3, §55.2, §55.3) : Mythique = liseré Neon rouge brillant `Ember` #E8343F, forme unique,
# reperes de braises (Part separee `Embers`, 20 particules au plus) ; Divin = UNE piece `_Aurora` (Neon) dont la couleur
# parcourt les 7 cles de l'arc-en-ciel dore (code), cristal, or, reperes de poussiere de cristal. Aucune PointLight.
#
# Les 8 objets du lot :
#  Mythique : BrazierSummit, SnowWheel, Montgolfiere, ForgeEmber (Monument), GearParaglider (Gear)
#  Divin    : AuroraSpire (Monument), GearAuroraBoard (Gear), GadgetAuroraWand (Gadget)
# RideDogSled et PalAuroraSpirit ont DEJA un modele importe (MET_Glisse_DogSled_A, AuroraWolf) : pas de nouveau maillage,
# seulement leur carte (rendu des FBX du depot, --cards-existing).
import bpy, bmesh, sys, os, math, random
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
SLUG = "collection_lotM1"

KEYS = {
    "Ember": ("E8343F", "Neon", 0.30, 0.0, False, "braise Mythique : liseré Neon rouge brillant (Art Bible §55.2)"),
    "Fire": ("FF8A3A", "Neon", 0.30, 0.0, False, "flammes et braises des braseros (Art Bible §29)"),
    "EmberRed": ("B3202A", "Fabric", 0.90, 0.0, False, "toile rouge braise : caissons de l'aile du parapente"),
    "Frost": ("CFE6F5", "Ice", 0.15, 0.0, False, "glace givree : nacelles de la grande roue des neiges"),
    "Crystal": ("BFE9FF", "Ice", 0.10, 0.0, False, "cristal de glace (reprise des lots K et 2) : Transparency 0,25"),
    "Gold": ("E2B03C", "Metal", 0.30, 1.0, False, "or (reprise des lots K et 2)"),
    "Aurora": ("59E8B5", "Neon", 0.30, 0.0, False, "piece de l'aurore (Divin) : couleur animee par le code, 7 cles §47.2"),
    "Lacquer": ("1B2A4E", "SmoothPlastic", 0.25, 0.0, False, "laque bleu nuit : dessus de la planche, manche de la baguette"),
    "LeatherDark": ("3E2C22", "Leather", 0.60, 0.0, False, "cuir sombre (reprise du lot 3) : sellette, elevateurs, sangles"),
    "Rope": ("9C8560", "Fabric", 0.95, 0.0, False, "suspentes de chanvre (reprise)"),
}
S.register_keys(KEYS)
TRANSP = {"Crystal": 0.25}
# couleur d'apercu Blender (emission) des pieces Neon
EMIT = {"Ember": ("E8343F", 1.3), "Fire": ("FF8A3A", 1.25), "Aurora": ("59E8B5", 1.4)}
# 7 cles de l'arc-en-ciel dore (Art Bible §47.2), pour la CARTE seulement (dans le jeu : une couleur a la fois)
RAINBOW = ["F0C85A", "F6C3A0", "EFB3C8", "CDB8EE", "A9D3F2", "B5E8CF", "F0C85A"]

SLOTS = {"Monument": (24, 24, 40)}


# =========================================================================================================
# Outils geometriques (studs Blender, +Y = facade)
def normalize(a):
    """Recentre la boite en X et Y et pose le bas a z = 0 : origine = pivot de FinishImport. Renvoie le decalage."""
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


def shifted(sh, cols_spec, markers):
    cols = V.Cols()
    for c in cols_spec:
        cc = Vector(c[1]) - sh
        kw = c[3] if len(c) > 3 else {}
        cols.add_c(c[0], tuple(cc), c[2], **kw)
    mk = {k: (tuple(Vector(p) - sh), look) for k, (p, look) in markers.items()}
    return cols, mk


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
    """Tube de section circulaire (seg cotes) le long d'une polyligne ; r = nombre ou fonction de t (0..1)."""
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


def strut(a, key, p0, p1, r, seg=4):
    """Barre sans bouts (seg faces) : extremites cachees dans une autre piece."""
    tube(a, key, [p0, p1], r, seg=seg, caps=False, smooth=False, twist=math.pi / seg)


def lathe(a, key, prof, seg, Mx=None, smooth=True, rot0=0.0, closed_profile=False):
    """Solide de revolution autour de Z local : prof = [(r, z)] ; r = 0 -> sommet unique. Mx : matrice 4x4 (placement)."""
    Mx = Mx or Matrix.Identity(4)
    verts, rings = [], []
    for r_, z in prof:
        if r_ < 1e-6:
            rings.append([len(verts)])
            verts.append(tuple(Mx @ Vector((0, 0, z))))
        else:
            idx = []
            for j in range(seg):
                t = rot0 + 2 * math.pi * j / seg
                idx.append(len(verts))
                verts.append(tuple(Mx @ Vector((r_ * math.cos(t), r_ * math.sin(t), z))))
            rings.append(idx)
    pairs = list(zip(rings, rings[1:]))
    if closed_profile:
        pairs.append((rings[-1], rings[0]))
    faces = []
    for A, Bq in pairs:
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
    if not closed_profile:
        if len(rings[0]) > 1:
            faces.append(tuple(reversed(rings[0])))
        if len(rings[-1]) > 1:
            faces.append(tuple(rings[-1]))
    a.faces(key, verts, faces, smooth=smooth)


def sweep(a, keyf, pts, section, closed=False, caps_key=None):
    """Balayage d'une section [(u, v)] (u le long de N, v le long de B) ; keyf(i_segment, i_arete) -> cle (ou None).
    section peut etre une fonction de l'indice du point (section variable)."""
    pts = [Vector(p) for p in pts]
    n = len(pts)
    T, N, B = _frames(pts, closed)
    rings = []
    for i, p in enumerate(pts):
        sec = section(i) if callable(section) else section
        rings.append([p + N[i] * u + B[i] * v for (u, v) in sec])
    m = len(rings[0])
    for i in range(n if closed else n - 1):
        i2 = (i + 1) % n
        for j in range(m):
            j2 = (j + 1) % m
            k = keyf(i, j)
            if k:
                a.faces(k, [tuple(rings[i][j]), tuple(rings[i][j2]), tuple(rings[i2][j2]), tuple(rings[i2][j])],
                        [(0, 1, 2, 3)])
    if caps_key and not closed:
        a.faces(caps_key, [tuple(q) for q in rings[0]], [tuple(reversed(range(m)))])
        a.faces(caps_key, [tuple(q) for q in rings[-1]], [tuple(range(m))])
    return rings


def diamond(a, key, c, sx, sy, sz, Mx=None):
    """Octaedre allonge (8 triangles) : eclat de cristal, braise, lampe."""
    c = Vector(c)
    P = [(sx, 0, 0), (-sx, 0, 0), (0, sy, 0), (0, -sy, 0), (0, 0, sz), (0, 0, -sz)]
    if Mx is not None:
        P = [tuple(Mx.to_3x3() @ Vector(p)) for p in P]
    a.hull(key, [tuple(c + Vector(p)) for p in P])


def chunk(a, key, c, s, seed):
    rnd = random.Random(seed)
    c = Vector(c)
    pts = [tuple(c + Vector((rnd.uniform(-1, 1) * s, rnd.uniform(-1, 1) * s, rnd.uniform(-0.5, 0.6) * s))) for _ in range(7)]
    a.hull(key, pts)


# =========================================================================================================
# 1. Grand brasero des cimes (BrazierSummit, Mythique, Monument) : « trepied de fer forge geant, flammes et braises qui
#    montent, crepitement » ; base de la sculpture de neige 14 x 14.
def b_brazier(a):
    tw = (0, 0, R(22.5))                                                      # octogone a face avant plate
    tiers = [(6.6, 0.0, 0.8), (5.5, 0.8, 0.7), (4.4, 1.5, 0.6)]
    for r_, z, h in tiers:
        a.cyl("Stone", r_, h, (0, 0, z), rot=tw, seg=8, smooth=False)
    Z0 = 2.1
    # liserés de braise dans les joints des gradins
    a.cyl("Ember", 5.54, 0.09, (0, 0, 1.32), rot=tw, seg=8, caps=False, smooth=False)
    a.cyl("Ember", 4.44, 0.09, (0, 0, 1.92), rot=tw, seg=8, caps=False, smooth=False)
    # trepied : 3 jambes cambrees (taille fine, epaules sous la vasque), volutes aux pieds et sous la vasque
    prof = [(3.9, Z0), (3.75, 2.9), (3.1, 4.3), (2.25, 5.9), (1.95, 6.9), (2.15, 7.9), (2.7, 8.8), (3.2, 9.5)]
    for k, phi in enumerate((R(-90), R(30), R(150))):
        d = Vector((math.cos(phi), math.sin(phi), 0))
        pts = [d * r_ + Vector((0, 0, z)) for r_, z in prof]
        tube(a, "Iron", pts, lambda t: 0.36 - 0.12 * t, seg=5)
        # veine de braise sur la face exterieure de la jambe
        vein = [p + d * (0.3 - 0.1 * i / (len(pts) - 1)) for i, p in enumerate(pts[1:-1])]
        tube(a, "Ember", vein, 0.07, seg=3, caps=True, smooth=False)
        # volute du pied (enroulee vers l'exterieur, dans le plan vertical de la jambe)
        c0 = d * 4.45 + Vector((0, 0, 2.75))
        sp = []
        for i in range(7):
            t = i / 6
            ang = math.pi + 1.15 * 2 * math.pi * t
            rr = 0.62 - 0.45 * t
            sp.append(c0 + d * (rr * math.cos(ang)) + Vector((0, 0, rr * math.sin(ang))))
        tube(a, "Iron", sp, 0.17, seg=4)
        # volute sous la levre de la vasque
        c1 = d * 3.55 + Vector((0, 0, 9.85))
        sp = []
        for i in range(5):
            t = i / 4
            ang = math.pi * 1.25 - 1.3 * math.pi * t
            rr = 0.45 - 0.25 * t
            sp.append(c1 + d * (rr * math.cos(ang)) + Vector((0, 0, rr * math.sin(ang))))
        tube(a, "Iron", sp, 0.13, seg=4)
    # anneau de ceinture a la taille
    ring = [Vector((1.98 * math.cos(2 * math.pi * i / 10), 1.98 * math.sin(2 * math.pi * i / 10), 6.9)) for i in range(10)]
    tube(a, "Iron", ring, 0.18, seg=4, closed=True)
    # vasque de fer forge (levre epaisse), liseré de braise sur la levre
    lathe(a, "Iron", [(0, 8.6), (1.5, 8.7), (2.9, 9.3), (3.8, 10.2), (4.15, 10.75), (3.95, 10.92), (3.5, 10.45), (0, 10.15)],
          12, smooth=True)
    a.cyl("Ember", 4.19, 0.13, (0, 0, 10.6), seg=12, caps=False, smooth=False)
    # lit de braises (fragments)
    for i in range(9):
        t = 2 * math.pi * i / 9
        rr = 1.0 + 1.6 * ((i * 0.37) % 1.0)
        chunk(a, "Ember", (rr * math.cos(t), rr * math.sin(t), 10.35 + 0.1 * (i % 3)), 0.55, 100 + i)
    # flammes (groupe Flame : vacillement de la Transparency par le code)
    a.group = "Flame"

    def tongue(base, d, h, r0, lean, sway, seg, phase):
        side = Vector((-d.y, d.x, 0))
        pts = []
        for i in range(6):
            t = i / 5
            pts.append(Vector(base) + d * (lean * math.sin(math.pi * 0.8 * t)) + side * (sway * math.sin(2 * math.pi * t + phase))
                       + Vector((0, 0, h * t)))
        tube(a, "Fire", pts, lambda t: r0 * (1 - t) ** 0.85 + 0.03, seg=seg, smooth=True)
    tongue((0, 0, 10.0), Vector((1, 0, 0)), 6.2, 1.45, 0.25, 0.35, 5, 0.0)      # grande flamme torsadee
    tongue((0.3, -0.4, 10.1), Vector((0, -1, 0)), 4.6, 0.95, 0.6, -0.3, 5, 1.3)
    for i in range(7):                                                           # couronne de langues penchees
        t = 2 * math.pi * i / 7 + 0.3
        d = Vector((math.cos(t), math.sin(t), 0))
        rr = 2.0 + 0.45 * (i % 2)
        tongue(tuple(d * rr + Vector((0, 0, 10.15))), d, 2.6 + 1.2 * ((i * 0.53) % 1.0), 0.62 + 0.14 * (i % 2),
               0.75, 0.25, 4, t)
    a.group = None
    # neige : congeres au pied du socle
    V.drift(a, (4.7, -4.7, 0.0), (1.6, 1.2, 0.8), key="Snow", sub=1)
    V.drift(a, (-4.9, 4.4, 0.0), (1.5, 1.3, 0.7), key="Snow", sub=1)
    fl = 1.848                                                                   # largeur entre plats / rayon
    cols = []
    for i, (r_, z, h) in enumerate(tiers):
        w = fl * r_
        cols.append((f"Tier{i + 1}", (0, 0, z + h / 2), (w, w, h)))
        cols.append((f"Tier{i + 1}_45", (0, 0, z + h / 2), (w, w, h), dict(rotz=R(45))))
    cols.append(("Bowl", (0, 0, (Z0 + 10.9) / 2), (6.0, 6.0, 10.9 - Z0)))
    markers = {"Fire": ((0, 0, 11.6), None),
               "Ember_1": ((0, 0, 13.4), None), "Ember_2": ((0.9, 0.5, 12.4), None), "Ember_3": ((-0.8, -0.6, 12.8), None)}
    for i, ang in enumerate((60, 90, 120, 270)):
        p = Vector((8.4 * math.cos(R(ang)), 8.4 * math.sin(R(ang)), 0))
        markers[f"Arrival_{i + 1}"] = (tuple(p), tuple(-p.normalized()))
    sh = normalize(a)
    cols, markers = shifted(sh, cols, markers)
    return dict(cols=cols, markers=markers, sep_hosts={"Ember": "Embers"}, groups_doc=[
        "Grand brasero de 13,2 studs de large (tient dans la base 14 × 14) : socle octogonal de pierre à 3 gradins (`Stone`, "
        "texture déjà envoyée) aux joints soulignés de **braise** (`Ember`, Neon #E8343F) ; **trépied de fer forgé géant** "
        "(`Iron`) : 3 jambes cambrées à taille fine, volutes aux pieds et sous la vasque, anneau de ceinture, vasque à lèvre "
        "épaisse ; veines et lèvre de braise, lit de braises (`Ember`).",
        "Groupe `Flame` (`Fire`, Neon #FF8A3A) : grande flamme torsadée, langue centrale et 8 flammes penchées vers "
        "l'extérieur ; mouvement proposé : vacillement de la Transparency (0 à 0,3) et léger balancement (code).",
        "Repères : `Fire` (cœur de la flamme : son de crépitement) ; `Ember_1` à `Ember_3` sous la Part séparée `Embers` "
        "(braises qui montent, 20 particules au plus, §55.3) ; `Arrival_1` à `Arrival_4` (arrivée de la téléportation "
        "« feu de rassemblement », au sol à 8,4 studs du centre, regard vers le brasero : proposition pour le Lead)."])


# =========================================================================================================
# 2. Grande roue des neiges (SnowWheel, Mythique, Monument) : « roue aux nacelles givrees, liseré braise », 6 nacelles
#    (capacite Seats 6). Emplacement Monument 24 x 24 x 40 (la roue depasse la base 14 x 14 : voir limites).
WH_R, WH_H, WH_Y = 10.0, 17.2, 2.25        # rayon des axes des nacelles, hauteur du moyeu, demi-ecart des 2 jantes
CAB_DROP = 6.3                              # du pivot de la nacelle a son fond


def cabin(a, piv):
    """Nacelle givree (cle Frost), pendue sous son pivot `piv` ; fond a piv.z - CAB_DROP."""
    px, py, pz = piv
    b = pz - CAB_DROP
    Mx = Matrix.Translation((px, py, b))
    lathe(a, "Frost", [(0, 0), (1.3, 0), (1.75, 0.4), (1.85, 1.9), (1.66, 1.9), (1.56, 0.5), (0, 0.5)], 8, Mx=Mx,
          rot0=R(22.5), smooth=True)
    a.box("Frost", (2.4, 0.9, 0.6), (px, py - 0.75, b + 0.8))                    # banquette (dos a l'arriere)
    for sx in (-1, 1):
        for sy in (-1, 1):
            strut(a, "Frost", (px + sx * 1.2, py + sy * 1.2, b + 1.85), (px + sx * 1.3, py + sy * 1.3, b + 4.65), 0.11, seg=3)
    a.cone("Frost", 2.1, 0.95, (px, py, b + 4.6), seg=8, twist=R(22.5), smooth=False)   # toit givre
    a.cone("Frost", 0.22, 0.6, (px, py, b + 5.5), seg=6, smooth=False)
    for sy in (-1, 1):                                                           # etrier jusqu'a l'axe
        strut(a, "Frost", (px, py + sy * 1.5, b + 4.75), (px, py + sy * 1.5, pz + 0.12), 0.11, seg=3)


def b_snow_wheel(a):
    H, Rr = WH_H, WH_R
    # --- fixe : chassis de fer (2 portiques en A, longrines, paliers, axe)
    for sy in (-1, 1):
        top = Vector((0, sy * 3.0, H))
        feet = [Vector((sx * 7.0, sy * 4.6, 0.5)) for sx in (-1, 1)]
        for f in feet:
            a.beam("Iron", tuple(f), tuple(top), 0.55, 0.55)
        z = 7.5
        t = (z - 0.5) / (H - 0.5)
        pl = feet[0].lerp(top, t)
        pr = feet[1].lerp(top, t)
        a.beam("Iron", tuple(pl), tuple(pr), 0.45, 0.45)
        a.box("Iron", (1.3, 0.9, 1.3), (0, sy * 3.0, H))
        a.box("Iron", (15.6, 0.6, 0.5), (0, sy * 4.6, 0.25))
    for sx in (-1, 1):
        a.box("Iron", (0.6, 9.8, 0.5), (sx * 7.0, 0, 0.25))
    a.cyl("Iron", 0.38, 7.0, (0, -3.5, H), rot=(R(-90), 0, 0), seg=8)          # axe fixe (le moyeu tourne autour)
    # quai d'embarquement (bois sombre, texture deja envoyee) et 2 marches vers l'avant
    a.box("WoodDark", (5.2, 5.6, 0.6), (0, 0, 0.3), grain=(1, 0, 0))
    a.box("WoodDark", (2.6, 0.8, 0.3), (0, 3.2, 0.15), grain=(1, 0, 0))
    # --- tournant (groupe Rotor) : 2 jantes, 24 rayons, axes des nacelles, moyeu
    a.group = "Rotor"
    for sy in (-1, 1):
        Mx = Matrix.Translation((0, sy * WH_Y, H)) @ Matrix.Rotation(R(90), 4, "X")
        lathe(a, "Iron", [(9.7, -0.17), (10.32, -0.17), (10.32, 0.17), (9.7, 0.17)], 18, Mx=Mx, smooth=True,
              closed_profile=True)
        for k in range(12):
            t = R(-90 + 30 * k)
            d = Vector((math.cos(t), 0, math.sin(t)))
            c = Vector((0, sy * WH_Y, H))
            strut(a, "Iron", tuple(c + d * 1.0), tuple(c + d * 9.75), 0.15, seg=3)
    a.cyl("Iron", 1.1, 5.2, (0, -2.6, H), rot=(R(-90), 0, 0), seg=10)            # moyeu
    pivots = []
    for k in range(6):
        t = R(-90 + 60 * k)
        p = Vector((Rr * math.cos(t), 0, H + Rr * math.sin(t)))
        pivots.append(p)
        a.cyl("Iron", 0.13, 2 * WH_Y + 0.2, (p.x, -WH_Y - 0.1, p.z), rot=(R(-90), 0, 0), seg=6, caps=False)
    # liseré de braise : bande sur le pourtour des 2 jantes, hexagramme dans chaque jante, rosace du moyeu, 12 lampes
    for sy in (-1, 1):
        a.cyl("Ember", 10.36, 0.12, (0, sy * WH_Y - 0.06, H), rot=(R(-90), 0, 0), seg=18, caps=False, smooth=True)
        c = Vector((0, sy * (WH_Y + 0.02), H))
        hexa = [c + Vector((9.6 * math.cos(R(-90 + 60 * k)), 0, 9.6 * math.sin(R(-90 + 60 * k)))) for k in range(6)]
        for k in range(6):
            strut(a, "Ember", tuple(hexa[k]), tuple(hexa[(k + 2) % 6]), 0.09, seg=3)
        a.cone("Ember", 1.5, 0.35, (0, sy * 2.6, H), rot=(R(-90 * sy), 0, 0), seg=12, star=0.42, smooth=False)
        for p in pivots:
            diamond(a, "Ember", (p.x, sy * (WH_Y + 0.25), p.z), 0.32, 0.12, 0.32)
    a.group = None
    # --- nacelle maitresse (groupe Cabin) au pivot du bas : la finition la recopie aux 5 autres pivots (meme MeshId)
    a.group = "Cabin"
    cabin(a, tuple(pivots[0]))
    a.group = None
    cols = [("Deck", (0, 0, 0.3), (5.2, 5.6, 0.6)), ("Step", (0, 3.2, 0.15), (2.6, 0.8, 0.3))]
    for sy in (-1, 1):
        cols.append((f"Sill_{'B' if sy < 0 else 'F'}", (0, sy * 4.6, 0.25), (15.6, 0.6, 0.5)))
        for sx in (-1, 1):
            f = Vector((sx * 7.0, sy * 4.6, 0.5))
            top = Vector((0, sy * 3.0, H))
            d = top - f
            m = (f + top) / 2
            cols.append((f"Leg_{'L' if sx < 0 else 'R'}{'B' if sy < 0 else 'F'}", tuple(m), (0.7, 0.7, d.length),
                         dict(roty=math.atan2(d.x, d.z))))
    markers = {"RotorPivot": ((0, 0, H), (0, 1, 0)), "Board": ((0, 3.4, 0.6), (0, -1, 0)),
               "Ember_1": ((0, 2.9, H), None), "Ember_2": ((0, -2.9, H), None)}
    for k, p in enumerate(pivots):
        markers[f"Cabin_{k + 1}"] = (tuple(p), (0, 1, 0))
        markers[f"Seat_{k + 1}"] = ((p.x, -0.75, p.z - CAB_DROP + 1.1), (0, 1, 0))
    sh = normalize(a)
    cols, markers = shifted(sh, cols, markers)
    return dict(cols=cols, markers=markers, sep_hosts={"Ember": "Embers"}, attrs={"CabinCount": "6"}, groups_doc=[
        "Grande roue de 20,6 studs de diamètre et 27,5 de haut (emplacement Monument 24 × 24 × 40) : châssis fixe de fer "
        "(`Iron` : 2 portiques en A, longrines, paliers, axe) et quai d'embarquement en bois sombre à 2 marches "
        "(`WoodDark`, texture déjà envoyée).",
        "Groupe `Rotor` (tourne autour du repère `RotorPivot`, axe = LookVector) : 2 jantes, 24 rayons, moyeu et 6 axes de "
        "nacelles (`Rotor_Iron`) ; **liseré de braise** (`Rotor_Ember`, Neon #E8343F) : bande sur le pourtour des jantes, "
        "hexagramme dans chaque jante, rosace du moyeu et 12 lampes aux axes.",
        "Groupe `Cabin` (`Cabin_Frost`, glace givrée) : **une seule nacelle** dans le FBX, au pivot du bas (`Cabin_1`) : "
        "cuve ouverte, banquette, 4 montants, toit givré à épi, étrier jusqu'à l'axe. **La finition la recopie** aux "
        "pivots `Cabin_2` à `Cabin_6` (pièces `_Cabin2_Frost` … `_Cabin6_Frost`, même MeshId : une seule image du "
        "maillage en mémoire). Animation proposée : le `Rotor` tourne (1 tour en 40 s, plus vite quand des joueurs sont "
        "assis) ; chaque nacelle suit son repère `Cabin_k` **en translation seule** (elle reste verticale).",
        "Repères : `Seat_1` à `Seat_6` (banquette de chaque nacelle, regard vers l'avant) ; `Board` (quai, arrivée des "
        "joueurs) ; `Ember_1`, `Ember_2` (rosaces du moyeu, sous la Part séparée `Embers`)."])


# =========================================================================================================
# 3. Fleche de l'aurore (AuroraSpire, Divin, Monument) : « fleche de cristal de glace d'ou se deroule une petite aurore
#    (piece _Aurora arc-en-ciel dore) ; carillon ; la nuit, visible de toute la vallee ». Base 14 x 14.
def ribbon_pts(n, turns, r0, r1, z0, z1, wob=0.25):
    out = []
    for i in range(n + 1):
        t = i / n
        ang = R(100) + turns * 2 * math.pi * t
        rr = r0 + (r1 - r0) * t + wob * math.sin(9 * math.pi * t)
        out.append(Vector((rr * math.cos(ang), rr * math.sin(ang), z0 + (z1 - z0) * t)))
    return out


def b_aurora_spire(a):
    tiers = [(6.3, 0.0, 0.8), (4.8, 0.8, 0.8), (3.2, 1.6, 0.5)]
    for r_, z, h in tiers:
        a.cyl("Stone", r_, h, (0, 0, z), seg=6, smooth=False)                    # hexagone, face avant plate
    Z0 = 2.1
    # fleche de cristal facettee (prisme hexagonal effile + pointe)
    a.cyl("Crystal", 1.45, 13.9, (0, 0, Z0), seg=6, r2=1.05, smooth=False)
    a.cone("Crystal", 1.05, 6.5, (0, 0, Z0 + 13.9), seg=6, smooth=False)
    # grappe de cristaux au pied
    rnd = random.Random(7)
    for i in range(8):
        t = 2 * math.pi * i / 8 + 0.2
        rr = 1.9 + 0.9 * (i % 2)
        h = 1.6 + 2.0 * rnd.random()
        r0 = 0.38 + 0.2 * rnd.random()
        z = Z0 if rr < 2.5 else 1.6
        tilt = R(18 + 10 * (i % 2))
        rot = (-tilt * math.sin(t), tilt * math.cos(t), t)
        a.cyl("Crystal", r0, h, (rr * math.cos(t), rr * math.sin(t), z - 0.2), rot=rot, seg=6, smooth=False)
        tip = Matrix.Translation((rr * math.cos(t), rr * math.sin(t), z - 0.2)) @ K.mat4((0, 0, 0), rot) @ Vector((0, 0, h))
        a.cone("Crystal", r0, r0 * 2.0, tuple(tip), rot=rot, seg=6, smooth=False)
    # eclats flottants autour du sommet
    for i in range(3):
        t = 2 * math.pi * i / 3 + 0.5
        diamond(a, "Crystal", (2.7 * math.cos(t), 2.7 * math.sin(t), 17.6 + 1.1 * i), 0.3, 0.3, 0.7)
    # or : bagues, collier du sommet, couronne de griffes au pied, carillon, halo a rayons
    for z, r_ in ((Z0 + 4.4, 1.36), (Z0 + 9.9, 1.17), (Z0 + 13.75, 1.08)):
        a.cyl("Gold", r_ + 0.06, 0.42, (0, 0, z - 0.21), seg=6, caps=False, smooth=False)
    for i in range(6):
        t = 2 * math.pi * i / 6 + math.pi / 6
        d = Vector((math.cos(t), math.sin(t), 0))
        p0 = d * 1.35 + Vector((0, 0, Z0))
        a.hull("Gold", [tuple(p0 + d * 0.25 + Vector((0, 0, -0.1))), tuple(p0 - d * 0.1 + Vector((0, 0, -0.1))),
                        tuple(p0 + d.cross(Vector((0, 0, 1))) * 0.3), tuple(p0 - d.cross(Vector((0, 0, 1))) * 0.3),
                        tuple(p0 + d * 0.05 + Vector((0, 0, 1.6)))])
    zc = Z0 + 9.9
    for i in range(3):                                                           # 3 clochettes du carillon
        t = 2 * math.pi * i / 3 + math.pi / 2
        d = Vector((math.cos(t), math.sin(t), 0))
        a.beam("Gold", tuple(d * 1.15 + Vector((0, 0, zc))), tuple(d * 2.3 + Vector((0, 0, zc + 0.3))), 0.12, 0.12)
        a.cone("Gold", 0.36, 0.62, tuple(d * 2.3 + Vector((0, 0, zc - 0.55))), seg=8, rtop=0.1)
        diamond(a, "Gold", tuple(d * 2.3 + Vector((0, 0, zc - 0.65))), 0.1, 0.1, 0.12)
    zh = Z0 + 15.6                                                               # halo a 12 rayons
    Mx = Matrix.Translation((0, 0, zh))
    lathe(a, "Gold", [(2.15, -0.08), (2.4, -0.08), (2.4, 0.08), (2.15, 0.08)], 16, Mx=Mx, closed_profile=True)
    for i in range(12):
        t = 2 * math.pi * i / 12
        d = Vector((math.cos(t), math.sin(t), 0))
        L = 0.9 if i % 2 == 0 else 0.55
        n_ = d.cross(Vector((0, 0, 1)))
        c = d * 2.4 + Vector((0, 0, zh))
        a.hull("Gold", [tuple(c + n_ * 0.15), tuple(c - n_ * 0.15), tuple(c + Vector((0, 0, 0.07))),
                        tuple(c - Vector((0, 0, 0.07))), tuple(c + d * L)])
    # aurore : rideau en helice autour de la fleche + coeur lumineux dans le cristal + filet dans le socle (UNE piece)
    pts = ribbon_pts(32, 1.6, 3.4, 1.7, Z0 + 1.2, Z0 + 18.6)

    def sec(i):
        t = i / 32
        w = 2.3 * (0.25 + 0.75 * math.sin(math.pi * min(1.0, t * 1.15))) * (1 - 0.45 * t)
        return [(-0.04, -w / 2), (0.04, -w / 2), (0.04, w / 2), (-0.04, w / 2)]
    # section : u le long de N (horizontal, vers l'exterieur) ; v le long de B (vertical) : rideau dresse
    pts_v = [p for p in pts]
    T, N, B = _frames(pts_v)
    rings = []
    for i, p in enumerate(pts_v):
        up = Vector((0, 0, 1))
        side = T[i].cross(up).normalized()
        rings.append([p + side * u + up * v for (u, v) in sec(i)])
    for i in range(len(rings) - 1):
        for j in range(4):
            j2 = (j + 1) % 4
            a.faces("Aurora", [tuple(rings[i][j]), tuple(rings[i][j2]), tuple(rings[i + 1][j2]), tuple(rings[i + 1][j])],
                    [(0, 1, 2, 3)])
    a.faces("Aurora", [tuple(q) for q in rings[0]], [(3, 2, 1, 0)])
    a.faces("Aurora", [tuple(q) for q in rings[-1]], [(0, 1, 2, 3)])
    a.cyl("Aurora", 0.45, 17.2, (0, 0, Z0 + 0.3), seg=6, r2=0.3, smooth=False)    # coeur dans le cristal
    a.cyl("Aurora", 4.83, 0.1, (0, 0, 1.2), seg=6, caps=False, smooth=False)     # filet dans le joint du socle
    V.drift(a, (4.3, -4.4, 0.0), (1.6, 1.2, 0.75), key="Snow", sub=1)
    V.drift(a, (-4.6, 3.6, 0.0), (1.4, 1.1, 0.7), key="Snow", sub=1)
    cols = []
    for i, (r_, z, h) in enumerate(tiers):
        w = math.sqrt(3) * r_
        for k in range(3):
            cols.append((f"Tier{i + 1}_{k}", (0, 0, z + h / 2), (r_, w, h), dict(rotz=R(60 * k))))
    cols.append(("Spire", (0, 0, Z0 + 7.0), (2.5, 2.5, 14.0)))
    markers = {"Glint": ((0, 0, Z0 + 20.2), None), "Chime": ((0, 0, zc - 0.4), None),
               "Dust_1": ((0, 0, Z0 + 1.0), None), "Dust_2": ((0, 0, Z0 + 15.0), None),
               "AuroraCenter": ((0, 0, Z0 + 10.0), None)}
    for i, ang in enumerate((60, 90, 120, 270)):
        p = Vector((7.8 * math.cos(R(ang)), 7.8 * math.sin(R(ang)), 0))
        markers[f"Arrival_{i + 1}"] = (tuple(p), tuple(-p.normalized()))
    sh = normalize(a)
    cols, markers = shifted(sh, cols, markers)
    return dict(cols=cols, markers=markers, sep_hosts={"Glint": "Glint", "Dust": "Dust"}, transp={"Crystal": 0.25},
                groups_doc=[
        "Flèche de l'aurore de 22,6 studs de haut (base 14 × 14) : socle hexagonal de pierre à 3 gradins (`Stone`, texture "
        "déjà envoyée) ; **flèche de cristal facettée** (`Crystal`, Ice, Transparency 0,25), grappe de 8 cristaux au pied, "
        "3 éclats flottants ; **or** (`Gold`) : 3 bagues, couronne de 6 griffes, **carillon de 3 clochettes**, halo à 12 "
        "rayons sous la pointe.",
        "**Une seule pièce `_Aurora`** (Neon, Art Bible §47.3) : rideau d'aurore en hélice (1,6 tour, de 3,4 à 1,7 studs du "
        "centre, largeur qui ondule et s'affine), cœur lumineux dans le cristal (visible à travers) et filet dans le joint "
        "du socle. Couleur par défaut #59E8B5 ; le script commun des Divins la fait parcourir les 7 clés de l'arc-en-ciel "
        "doré (§47.2).",
        "Repères : `Glint` (pointe, Part séparée `Glint`) ; `Dust_1`, `Dust_2` (poussière de cristal, Part séparée `Dust`, "
        "coupée en qualité basse) ; `Chime` (carillon : son à l'approche) ; `AuroraCenter` ; `Arrival_1` à `Arrival_4` "
        "(« phare de l'aurore » : arrivée de la téléportation, au sol à 7,8 studs, regard vers la flèche)."])


# =========================================================================================================
# 4. Parapente (GearParaglider, Mythique, Gear « Hold ») : aile deployee au-dessus d'un avatar debout a l'origine (regard
#    +Y) ; caissons alternes rouge braise et creme, bord d'attaque de braise, suspentes, sellette de cuir.
def b_paraglider(a):
    th_max = R(64)
    n = 16
    A, Bz, Zc = 7.4, 4.2, 9.0

    def arc(th):
        return Vector((A * math.sin(th), 0, Zc + Bz * math.cos(th)))

    def outward(th):
        d = Vector((A * math.cos(th), 0, -Bz * math.sin(th)))                    # tangente
        return Vector((-d.z, 0, d.x)).normalized() * (1 if math.cos(th) >= 0 else 1)

    ths = [-th_max + 2 * th_max * i / n for i in range(n + 1)]
    secs = []
    for th in ths:
        q = abs(th) / th_max
        c = 1.5 + 2.6 * math.sqrt(max(0.0, 1 - q ** 2.2))                        # corde
        tk = 0.13 * c
        yle = 0.42 * c + 0.25 * q                                                 # bord d'attaque vers l'avant (+Y)
        P = arc(th)
        nrm = Vector((math.sin(th) * Bz / A, 0, math.cos(th))).normalized()       # vers l'exterieur de l'arc
        up_s = [0.0, 0.08, 0.25, 0.5, 0.75, 1.0]
        upper = [(s, tk * 2.6 * math.sqrt(s) * (1 - s)) for s in up_s]
        lower = [(s, -tk * 0.3 * math.sin(math.pi * s)) for s in (0.75, 0.5, 0.25, 0.08)]
        prof = upper + lower
        secs.append([P + Vector((0, yle - s * c, 0)) + nrm * h for s, h in prof])
    m = len(secs[0])
    for i in range(n):
        key = "EmberRed" if i % 2 == 0 else "FabricCream"
        for j in range(m):
            j2 = (j + 1) % m
            a.faces(key, [tuple(secs[i][j]), tuple(secs[i][j2]), tuple(secs[i + 1][j2]), tuple(secs[i + 1][j])],
                    [(0, 1, 2, 3)])
    a.faces("EmberRed", [tuple(q) for q in secs[0]], [tuple(reversed(range(m)))])
    a.faces("EmberRed", [tuple(q) for q in secs[-1]], [tuple(range(m))])
    # bord d'attaque de braise et bouts d'aile
    le = [secs[i][0] + Vector((0, 0.05, 0)) for i in range(n + 1)]
    tube(a, "Ember", le, 0.09, seg=4, caps=True, smooth=True)
    for s_ in (0, n):
        c = secs[s_]
        mid = (c[0] + c[5]) / 2
        out = Vector((1 if s_ == n else -1, 0, 0))
        a.hull("Ember", [tuple(c[0] + out * 0.06), tuple(c[5] + out * 0.06), tuple(mid + out * 0.06 + Vector((0, 0, -0.9))),
                         tuple(c[0] + out * 0.12), tuple(c[5] + out * 0.12)])
    # chevron de braise sur l'extrados (forme de cime, aucun logo)
    top = secs[n // 2]
    c0 = (top[2] + top[3]) / 2 + Vector((0, 0, 0.03))
    for sx in (-1, 1):
        a.beam("Ember", tuple(c0 + Vector((0, 0.3, 0.02))), tuple(c0 + Vector((sx * 1.6, -0.6, -0.25))), 0.16, 0.05)
    # sellette, elevateurs, sangles (cuir) autour d'un avatar R15 debout (torse z 2..4, dos a y = -0.5)
    a.box("LeatherDark", (1.7, 0.4, 2.3), (0, -0.75, 3.05), bevel=0.06)          # dossier
    a.box("LeatherDark", (1.7, 1.1, 0.28), (0, -0.25, 1.85), bevel=0.05)         # assise
    for sx in (-1, 1):
        a.beam("LeatherDark", (sx * 0.62, -0.55, 4.1), (sx * 0.62, 0.55, 4.1), 0.3, 0.08)
        a.beam("LeatherDark", (sx * 0.62, 0.55, 4.1), (sx * 0.62, 0.55, 2.6), 0.3, 0.08)
        a.beam("LeatherDark", (sx * 0.95, -0.45, 3.9), (sx * 0.95, -0.4, 5.3), 0.22, 0.06)   # elevateur
        a.box("LeatherDark", (0.12, 0.12, 0.42), (sx * 1.05, -0.2, 4.4))                    # poignee de frein
    a.beam("LeatherDark", (-0.62, 0.56, 3.3), (0.62, 0.56, 3.3), 0.22, 0.06)            # ventrale
    # suspentes (4 attaches par demi-aile, rangs A et C) jusqu'au haut des elevateurs
    for i in (1, 3, 5, 7, 9, 11, 13, 15):
        sx = -1 if i < n // 2 else 1
        rt = Vector((sx * 0.95, -0.4, 5.3))
        for j in (6, 8):                                                         # points de l'intrados (s = 0,75 et 0,25)
            p = (secs[i][j] + secs[i + 1][j]) / 2
            strut(a, "Rope", tuple(rt), tuple(p), 0.035, seg=3)
    markers = {"BodyBackAttachment": ((0, -0.5, 3.0), (0, 1, 0)),
               "WingCenter": (tuple(arc(0) + Vector((0, 0.2, 0))), (0, 1, 0)),
               "Ember_L": (tuple(secs[0][0]), None), "Ember_R": (tuple(secs[-1][0]), None)}
    sh = normalize(a)
    _, markers = shifted(sh, [], markers)
    return dict(cols=V.Cols(), markers=markers, sep_hosts={"Ember": "Embers"}, avatar_at=tuple(-sh),
                attrs={"BodyAttach": '"BodyBackAttachment"'}, groups_doc=[
        "Parapente déployé : aile en arc de 15 studs d'envergure (corde 4,1 au centre, 1,5 aux bouts), **caissons alternés** "
        "rouge braise (`EmberRed`) et crème (`FabricCream`), bouts d'aile fermés ; **bord d'attaque de braise** et "
        "stabilos (`Ember`, Neon #E8343F), chevron en forme de cime sur l'extrados (aucun logo).",
        "16 suspentes de chanvre (`Rope`, rangs A et C) jusqu'aux élévateurs ; sellette de cuir (`LeatherDark`) : "
        "dossier, assise, bretelles, ventrale, élévateurs et poignées de frein, taillée pour le torse R15 (2 × 2 × 1).",
        "Repères : `BodyBackAttachment` (milieu du dos du torse R15, regard vers l'avant) : un `Accessory` (Handle = "
        "dossier `_LeatherDark`) se pose seul ; `WingCenter` ; `Ember_L`, `Ember_R` (bouts d'aile : traînée de braises, "
        "Part séparée `Embers`). Mouvement proposé : l'aile se balance de ± 4° en roulis selon le virage (code)."])


# =========================================================================================================
# 5. Planche volante de l'aurore (GearAuroraBoard, Divin, Gear « Hold », vrai vol) : planche de laque nuit a carres d'or,
#    semelle de cristal, fixations d'or et de cuir, quille, ailerons et traines de l'aurore. Sens de la glisse = +Y Blender
#    (-Z Roblox), avatar de profil (regard +X Roblox) comme la planche de pin (fiche glisse).
def b_aurora_board(a):
    n = 16
    y0, y1 = -3.05, 3.05
    ys = [y0 + (y1 - y0) * i / n for i in range(n + 1)]

    def zoff(y):
        return 0.5 * max(0.0, abs(y) - 1.9) ** 2

    def half_w(y):
        e = max(0.0, abs(y) - 1.9) / 1.2
        return 0.85 * math.sqrt(max(0.04, 1 - e ** 2)) * (1 - 0.05 * math.cos(math.pi * y / 3.8))

    Z = 0.45
    sec_pts = []
    for y in ys:
        w = half_w(y)
        z = Z + zoff(y)
        prof = [(-w + 0.1, 0.18), (0, 0.2), (w - 0.1, 0.18), (w, 0.12), (w, 0.05), (w - 0.1, 0.0), (0, -0.02),
                (-w + 0.1, 0.0), (-w, 0.05), (-w, 0.12)]
        sec_pts.append([Vector((x, y, z + h)) for x, h in prof])
    keys = ["Lacquer", "Lacquer", "Gold", "Gold", "Gold", "Crystal", "Crystal", "Gold", "Gold", "Gold"]
    for i in range(n):
        for j in range(10):
            j2 = (j + 1) % 10
            a.faces(keys[j], [tuple(sec_pts[i][j]), tuple(sec_pts[i][j2]), tuple(sec_pts[i + 1][j2]),
                              tuple(sec_pts[i + 1][j])], [(0, 1, 2, 3)])
    a.faces("Gold", [tuple(q) for q in sec_pts[0]], [tuple(reversed(range(10)))])
    a.faces("Gold", [tuple(q) for q in sec_pts[-1]], [tuple(range(10))])
    top = Z + 0.2
    # fixations (pieds en travers de la planche, legere ouverture en canard)
    for yb, ang in ((0.95, R(12)), (-0.95, R(-12))):
        Mr = Matrix.Rotation(ang, 4, "Z")
        c = Vector((0, yb, top))
        a.box("Gold", (1.25, 0.5, 0.07), tuple(c + Vector((0, 0, 0.035))), rot=(0, 0, ang))
        hb = c + Mr.to_3x3() @ Vector((-0.6, 0, 0))                             # dossier cote talons (-X)
        a.box("Gold", (0.07, 0.46, 0.5), tuple(hb + Vector((0, 0, 0.3))), rot=(0, R(-12), ang))
        for dx in (-0.32, 0.22):
            p = c + Mr.to_3x3() @ Vector((dx, 0.0, 0.0))
            a.box("LeatherDark", (0.18, 0.62, 0.22), tuple(p + Vector((0, 0, 0.16))), rot=(0, 0, ang), bevel=0.03)
    # filigrane d'or : 2 volutes (spatule et talon) et etoile a 8 branches entre les pieds
    for sgn in (1, -1):
        c = Vector((0, sgn * 2.15, Z + zoff(sgn * 2.15) + 0.215))
        sp = []
        for i in range(9):
            t = i / 8
            ang = 2.2 * math.pi * t
            rr = 0.48 - 0.36 * t
            sp.append(c + Vector((rr * math.cos(ang), sgn * 0.6 * rr * math.sin(ang), 0.0)))
        tube(a, "Gold", sp, 0.035, seg=3, caps=False, smooth=False)
    star = []
    for i in range(16):
        r_ = 0.34 if i % 2 == 0 else 0.13
        t = 2 * math.pi * i / 16
        star.append((r_ * math.cos(t), r_ * math.sin(t)))
    a.faces("Gold", [(x, y, top + 0.005) for x, y in star] + [(x, y, top + 0.035) for x, y in star],
            [tuple(reversed(range(16))), tuple(range(16, 32))] + [(i, (i + 1) % 16, 16 + (i + 1) % 16, 16 + i) for i in range(16)])
    # ailerons de cristal sous le talon
    for sx in (-1, 1):
        b0 = Vector((sx * 0.45, -2.1, Z + zoff(-2.1)))
        a.hull("Crystal", [tuple(b0 + Vector((0, 0.5, 0.02))), tuple(b0 + Vector((0, -0.45, 0.02))),
                           tuple(b0 + Vector((sx * 0.35, -0.75, -0.42))), tuple(b0 + Vector((sx * 0.05, 0.4, 0.02)))])
    # aurore (UNE piece) : quille lumineuse sous la semelle, 2 ailes de 3 plumes, 2 traines ondulantes derriere le talon
    keel = [Vector((0, y, Z + zoff(y) - 0.02)) for y in (-2.6, -1.7, -0.6, 0.6, 1.7, 2.6)]
    sweep(a, lambda i, j: "Aurora", keel, [(-0.05, 0.0), (0.05, 0.0), (0.05, 0.25), (-0.05, 0.25)], caps_key="Aurora")
    for sx in (-1, 1):
        for k in range(3):
            base = Vector((sx * (half_w(-0.3 - 0.45 * k) - 0.05), -0.3 - 0.45 * k, Z + 0.06))
            tip = base + Vector((sx * (1.15 - 0.2 * k), -0.9 - 0.25 * k, -0.18 + 0.12 * k))
            a.hull("Aurora", [tuple(base + Vector((0, 0.22, 0))), tuple(base + Vector((0, -0.22, 0))),
                              tuple(base + Vector((0, 0, 0.05))), tuple(tip), tuple(tip + Vector((0, 0.08, 0.02)))])
        pts = []
        for i in range(11):
            t = i / 10
            pts.append(Vector((sx * (0.35 + 0.25 * t), -2.95 - 3.4 * t, Z + 0.55 + 0.25 * math.sin(2.6 * math.pi * t))))

        def sec(i):
            w = 0.34 * (1 - (i / 10) * 0.85)
            return [(-0.03, -w / 2), (0.03, -w / 2), (0.03, w / 2), (-0.03, w / 2)]
        sweep(a, lambda i, j: "Aurora", pts, sec, caps_key="Aurora")
    look = (1, 0, 0)
    markers = {"Seat": ((0, 0, top), look), "Foot_Front": ((0, 0.95, top), look), "Foot_Back": ((0, -0.95, top), look),
               "Nose": ((0, 3.05, Z + zoff(3.05) + 0.1), (0, 1, 0)),
               "Trail_L": ((-0.6, -6.3, Z + 0.55), None), "Trail_R": ((0.6, -6.3, Z + 0.55), None),
               "Glint": ((0, 0, top + 0.05), None)}
    sh = normalize(a)
    _, markers = shifted(sh, [], markers)
    return dict(cols=V.Cols(), markers=markers, sep_hosts={"Glint": "Glint", "Trail": "Trails"}, avatar_at=tuple(-sh),
                transp={"Crystal": 0.25}, attrs={"RidePose": '"Board"'}, groups_doc=[
        "Planche de 6,1 studs (1,7 de large) à spatule et talon relevés : dessus de **laque bleu nuit** (`Lacquer`), "
        "**carres et bouts d'or** (`Gold`), **semelle de cristal** (`Crystal`, Transparency 0,25) ; fixations d'or à "
        "sangles de cuir (`LeatherDark`), en travers, ouverture en canard ± 12° ; filigrane d'or (2 volutes, étoile à 8 "
        "branches) ; 2 ailerons de cristal sous le talon.",
        "**Une seule pièce `_Aurora`** : quille lumineuse sous la semelle, 2 ailes de 3 plumes et **2 traînes ondulantes** "
        "de 3,4 studs derrière le talon (couleur animée par le code, 7 clés §47.2).",
        "Repères (convention de la planche de pin, fiche glisse) : `Seat` (centre du dessus ; l'avatar se tient de profil, "
        "regard vers +X Roblox), `Foot_Front`, `Foot_Back`, `Nose` (sens du vol = −Z Roblox), `Trail_L`, `Trail_R` "
        "(bouts des traînes : poussière de cristal, Part séparée `Trails`), `Glint` (Part séparée `Glint`). Attribut "
        "`RidePose` = \"Board\". Aucune collision (objet porté)."])


# =========================================================================================================
# 6. Baguette d'aurore (GadgetAuroraWand, Divin, Gadget « Instant », pont de lumiere) : manche de laque, viroles et
#    spirale d'or, etoile de cristal dans un soleil d'or, anneau d'aurore en orbite. Pointe vers +Y Blender (-Z Roblox).
def b_aurora_wand(a):
    rx = Matrix.Rotation(R(-90), 4, "X")                                         # Z local -> +Y
    lathe(a, "Lacquer", [(0, -1.6), (0.13, -1.6), (0.17, -1.45), (0.14, -1.2), (0.18, -0.6), (0.15, -0.1), (0, -0.1)],
          8, Mx=rx)
    a.uvsphere("Gold", 0.21, (0, -1.72, 0), seg=8, rings=5)                      # pommeau
    for y in (-1.25, -0.16):
        a.cyl("Gold", 0.19, 0.13, (0, y, 0), rot=(R(-90), 0, 0), seg=8, caps=False)
    a.cyl("Gold", 0.1, 1.2, (0, -0.12, 0), rot=(R(-90), 0, 0), seg=8, r2=0.07)
    sp = [Vector((0.12 * math.cos(2.6 * 2 * math.pi * t), -0.1 + 1.1 * t, 0.12 * math.sin(2.6 * 2 * math.pi * t)))
          for t in [i / 13 for i in range(14)]]
    tube(a, "Gold", sp, 0.035, seg=3, caps=False, smooth=True)
    C = Vector((0, 1.45, 0))
    ring = [C + Vector((0.5 * math.cos(2 * math.pi * i / 12), 0, 0.5 * math.sin(2 * math.pi * i / 12))) for i in range(12)]
    tube(a, "Gold", ring, 0.045, seg=4, closed=True)
    a.beam("Gold", (0, 1.0, 0), tuple(C + Vector((0, 0, -0.5))), 0.06, 0.06)
    for i in range(8):                                                           # soleil a 8 rayons autour de l'etoile
        t = 2 * math.pi * i / 8 + math.pi / 8
        d = Vector((math.cos(t), 0, math.sin(t)))
        L = 0.32 if i % 2 == 0 else 0.2
        p = C + d * 0.52
        n_ = Vector((-d.z, 0, d.x))
        a.hull("Gold", [tuple(p + n_ * 0.06), tuple(p - n_ * 0.06), tuple(p + Vector((0, 0.03, 0))),
                        tuple(p - Vector((0, 0.03, 0))), tuple(p + d * L)])
    # etoile de cristal (5 losanges croises) et coeur d'aurore
    diamond(a, "Crystal", tuple(C), 0.42, 0.14, 0.14)
    diamond(a, "Crystal", tuple(C), 0.14, 0.14, 0.42)
    diamond(a, "Crystal", tuple(C), 0.1, 0.3, 0.1)
    for ang in (45, -45):
        diamond(a, "Crystal", tuple(C), 0.26, 0.09, 0.09, Mx=Matrix.Rotation(R(ang), 4, "Y"))
    a.ico("Aurora", 0.11, tuple(C), sub=1, smooth=True)
    # anneau d'aurore en orbite (incline), meme piece
    tilt = Matrix.Rotation(R(28), 4, "Z") @ Matrix.Rotation(R(62), 4, "X")
    orb = [C + tilt.to_3x3() @ Vector((0.72 * math.cos(2 * math.pi * i / 18), 0.72 * math.sin(2 * math.pi * i / 18), 0))
           for i in range(18)]
    sweep(a, lambda i, j: "Aurora", orb, [(-0.02, -0.05), (0.02, -0.05), (0.02, 0.05), (-0.02, 0.05)], closed=True)
    markers = {"Grip": ((0, -0.85, 0), (0, 1, 0)), "Tip": (tuple(C), (0, 1, 0)), "Glint": (tuple(C), None)}
    sh = normalize(a)
    _, markers = shifted(sh, [], markers)
    return dict(cols=V.Cols(), markers=markers, sep_hosts={"Glint": "Glint"}, avatar_at=None, transp={"Crystal": 0.25},
                attrs={"HoldAttach": '"RightGripAttachment"'}, groups_doc=[
        "Baguette de 3,6 studs : manche galbé de **laque bleu nuit** (`Lacquer`), pommeau, 2 viroles, tige et **spirale "
        "d'or** (`Gold`) ; à la pointe, **étoile de cristal** à 10 branches (`Crystal`, Transparency 0,25) dans un **soleil "
        "d'or** (anneau et 8 rayons).",
        "**Une seule pièce `_Aurora`** : cœur de l'étoile (visible à travers le cristal) et **anneau en orbite** incliné "
        "(couleur animée par le code ; rotation proposée de l'anneau : 1 tour en 3 s, script commun).",
        "Repères : `Grip` (milieu du manche, regard vers la pointe) = main droite (`RightGripAttachment`, comme le "
        "lance-boules du lot 3) ; `Tip` (départ du pont de lumière) ; `Glint` (Part séparée `Glint`)."])


# =========================================================================================================
# 7. Montgolfiere captive (Montgolfiere, Mythique, Monument) : « ballon rouge et creme amarre au sol (36 studs) qui monte
#    et descend doucement ; le bruleur rugit et crache des braises » ; on monte a bord a 4 ; base 14 x 14, rien ne depasse.
def lathe_keys(a, keyf, prof, seg, rot0=0.0):
    """Revolution autour de Z, une cle par fuseau (keyf(j)) : les fuseaux alternes d'une enveloppe."""
    rings = []
    for r_, z in prof:
        if r_ < 1e-6:
            rings.append([Vector((0, 0, z))])
        else:
            rings.append([Vector((r_ * math.cos(rot0 + 2 * math.pi * j / seg), r_ * math.sin(rot0 + 2 * math.pi * j / seg), z))
                          for j in range(seg)])
    for A, Bq in zip(rings, rings[1:]):
        for j in range(seg):
            j2 = (j + 1) % seg
            k = keyf(j)
            if len(A) == 1:
                a.faces(k, [tuple(A[0]), tuple(Bq[j2]), tuple(Bq[j])], [(0, 1, 2)], smooth=True)
            elif len(Bq) == 1:
                a.faces(k, [tuple(A[j]), tuple(A[j2]), tuple(Bq[0])], [(0, 1, 2)], smooth=True)
            else:
                a.faces(k, [tuple(A[j]), tuple(A[j2]), tuple(Bq[j2]), tuple(Bq[j])], [(0, 1, 2, 3)], smooth=True)
    return rings


def b_montgolfiere(a):
    seg = 16
    prof = [(1.55, 8.9), (1.95, 10.4), (3.6, 13.4), (5.35, 17.3), (6.45, 21.3), (6.85, 24.9), (6.55, 28.6), (5.4, 32.0),
            (3.3, 34.7), (1.25, 35.85), (0, 36.0)]
    # enveloppe : 16 fuseaux alternes rouge braise et creme ; la toile est vue des deux cotes (bouche ouverte en bas)
    lathe_keys(a, lambda j: "EmberRed" if j % 2 == 0 else "FabricCream", prof, seg)
    # liseré de braise : ceinture a l'equateur, couronne au sommet, collerette de la bouche
    a.cyl("Ember", 6.88, 0.32, (0, 0, 24.75), seg=seg, caps=False, smooth=True)
    a.cyl("Ember", 1.3, 0.25, (0, 0, 35.62), seg=seg // 2, caps=False, smooth=True)
    a.cyl("Ember", 1.6, 0.22, (0, 0, 8.86), seg=seg // 2, caps=False, smooth=True)
    for k in range(8):                                                           # 8 gouttes de braise sous la ceinture
        t = 2 * math.pi * (k + 0.5) / 8
        diamond(a, "Ember", (6.62 * math.cos(t), 6.62 * math.sin(t), 23.9), 0.22, 0.22, 0.45,
                Mx=Matrix.Rotation(t, 4, "Z"))
    # nacelle d'osier (bois clair, texture deja envoyee) : fond, 4 parois, bourrelet, 6 sacs de lest
    H_ = 2.5
    a.box("WoodLight", (5.0, 5.0, 0.3), (0, 0, 0.15), grain=(1, 0, 0))
    for sx, sy, sz in ((1, 0, (0.3, 5.0, H_)), (-1, 0, (0.3, 5.0, H_)), (0, 1, (4.4, 0.3, H_)), (0, -1, (4.4, 0.3, H_))):
        a.box("WoodLight", sz, (sx * 2.35, sy * 2.35, H_ / 2), grain=(0, 0, 1))
    for sx, sy, sz in ((1, 0, (0.5, 5.3, 0.32)), (-1, 0, (0.5, 5.3, 0.32)), (0, 1, (4.3, 0.5, 0.32)), (0, -1, (4.3, 0.5, 0.32))):
        a.box("WoodLight", sz, (sx * 2.4, sy * 2.4, H_ + 0.12), bevel=0.08, grain=(1, 0, 0) if sx == 0 else (0, 1, 0))
    for k, (x, y) in enumerate(((2.7, -1.2), (2.7, 1.2), (-2.7, -1.2), (-2.7, 1.2), (-1.0, -2.7), (1.0, -2.7))):
        a.ico("FabricCream", 0.36, (x, y, 1.55), scale=(1.0, 1.0, 1.3), sub=1)
    # bruleur et cadre de fer : 4 montants depuis les coins, cadre carre, serpentin, 2 bouteilles, 16 cables jusqu'a la bouche
    zf = 5.4
    for sx in (-1, 1):
        for sy in (-1, 1):
            strut(a, "Iron", (sx * 2.3, sy * 2.3, H_), (sx * 1.05, sy * 1.05, zf), 0.1)
    for sx in (-1, 1):
        a.beam("Iron", (sx * 1.05, -1.05, zf), (sx * 1.05, 1.05, zf), 0.16, 0.16)
        a.beam("Iron", (-1.05, sx * 1.05, zf), (1.05, sx * 1.05, zf), 0.16, 0.16)
    coil = [Vector((0.55 * math.cos(2 * math.pi * i / 10), 0.55 * math.sin(2 * math.pi * i / 10), zf + 0.25)) for i in range(10)]
    tube(a, "Iron", coil, 0.13, seg=4, closed=True)
    for sx in (-1, 1):
        a.cyl("Iron", 0.32, 0.9, (sx * 0.3, 0, zf + 0.1), seg=8)
    for k in range(16):
        t = 2 * math.pi * k / 16
        top = Vector((1.55 * math.cos(t), 1.55 * math.sin(t), 8.9))
        q = (k // 4)
        sx, sy = ((1, 1), (-1, 1), (-1, -1), (1, -1))[q]
        strut(a, "Iron", (sx * 1.05, sy * 1.05, zf), tuple(top), 0.04, seg=3)
    a.cone("Ember", 0.32, 0.55, (0, 0, zf + 0.55), seg=6, smooth=False)        # veilleuse du bruleur
    cols = [("Floor", (0, 0, 0.15), (5.0, 5.0, 0.3))]
    for sx, sy, sz in ((1, 0, (0.3, 5.0, H_)), (-1, 0, (0.3, 5.0, H_)), (0, 1, (4.4, 0.3, H_)), (0, -1, (4.4, 0.3, H_))):
        cols.append((f"Wall_{'XYxy'[(0 if sx > 0 else 2) if sx else (1 if sy > 0 else 3)]}", (sx * 2.35, sy * 2.35, H_ / 2), sz))
    markers = {"Burner": ((0, 0, zf + 0.8), (0, 0, 1)), "Ember_1": ((0, 0, zf + 1.6), None),
               "Ember_2": ((0, 0, 9.5), None), "Board": ((0, 3.4, 0), (0, -1, 0)), "BalloonPivot": ((0, 0, 0), (0, 1, 0))}
    for k, (x, y) in enumerate(((-1.2, 1.2), (1.2, 1.2), (-1.2, -1.2), (1.2, -1.2))):
        markers[f"Seat_{k + 1}"] = ((x, y, 0.3), (0, 1, 0))
    for k, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        markers[f"TetherTop_{k + 1}"] = ((sx * 2.55, sy * 2.55, 2.3), None)
        markers[f"Tether_{k + 1}"] = ((sx * 6.6, sy * 6.6, 0.0), None)
    sh = normalize(a)
    cols, markers = shifted(sh, cols, markers)
    return dict(cols=cols, markers=markers, sep_hosts={"Ember": "Embers"}, groups_doc=[
        "Montgolfière de 36 studs (13,7 de large : tient dans la base 14 × 14) : **enveloppe à 16 fuseaux alternés** rouge "
        "braise (`EmberRed`) et crème (`FabricCream`), bouche ouverte ; **liseré de braise** (`Ember`, Neon #E8343F) : "
        "ceinture à l'équateur et 8 gouttes, couronne au sommet, collerette de la bouche, veilleuse du brûleur.",
        "Nacelle d'osier de 5 × 5 studs (`WoodLight`, texture déjà envoyée) à bourrelet, 6 sacs de lest (`FabricCream`) ; "
        "brûleur de fer (`Iron`) : 4 montants, cadre, serpentin, 2 bouteilles, **16 câbles** jusqu'à la bouche.",
        "**Tout le modèle monte et descend** (capacité « on monte à bord », 60 studs ; mouvement proposé : ± 0,6 stud au "
        "repos, 4 s) : aucune pièce fixe, le code déplace le Model par son pivot (`BalloonPivot`). Amarres : **pas de "
        "maillage** (elles s'allongeraient) : 4 `Beam` ou `RopeConstraint` du code entre `Tether_k` (au sol, à 6,6 studs "
        "en diagonale, dans l'emplacement 24 × 24) et `TetherTop_k` (coins de la nacelle).",
        "Repères : `Burner` (flamme du brûleur, regard vers le haut : `Fire` ou particules du code quand il rugit), "
        "`Ember_1`, `Ember_2` (braises, Part séparée `Embers`), `Seat_1` à `Seat_4` (4 places debout dans la nacelle), "
        "`Board` (marchepied, devant). Collisions : fond et 4 parois de la nacelle (on se tient dedans)."])


# =========================================================================================================
# 8. Forge de braise (ForgeEmber, Mythique, Monument) : « enclume, soufflet et foyer rougeoyant ; le marteau frappe et fait
#    jaillir des etincelles quand on approche ». Base 14 x 14.
def b_forge(a):
    # dalle de pierre
    a.box("Stone", (13.4, 11.6, 0.5), (0, 0, 0.25), bevel=0.1)
    Z = 0.5
    # foyer de pierre (au fond a gauche) : massif, bord, lit de braises, gueule rougeoyante
    hx, hy = -2.6, -2.4
    a.box("Stone", (5.4, 3.8, 2.4), (hx, hy, Z + 1.2), bevel=0.12)
    for sx in (-1, 1):
        a.box("Stone", (0.5, 3.9, 0.5), (hx + sx * 2.55, hy, Z + 2.65))
    for sy in (-1, 1):
        a.box("Stone", (5.5, 0.5, 0.5), (hx, hy + sy * 1.7, Z + 2.65))
    for i in range(10):                                                          # braises du foyer
        t = 2 * math.pi * i / 10
        rr = 0.5 + 1.1 * ((i * 0.41) % 1.0)
        chunk(a, "Ember", (hx + rr * math.cos(t) * 1.4, hy + rr * math.sin(t) * 0.9, Z + 2.45), 0.42, 300 + i)
    a.box("Ember", (1.8, 0.08, 0.9), (hx, hy + 1.92, Z + 1.0))                  # gueule de la tuyere, cote avant
    a.box("Stone", (2.3, 0.3, 0.3), (hx, hy + 2.0, Z + 1.6))
    # hotte de fer et cheminee de pierre a couronne de braise
    for sx in (-1, 1):
        a.beam("Iron", (hx + sx * 2.5, hy + 1.6, Z + 2.9), (hx + sx * 2.3, hy + 1.4, Z + 5.1), 0.22, 0.22)
    a.cone("Iron", 3.6, 2.2, (hx, hy, Z + 5.0), seg=4, twist=R(45), rtop=1.0, scale=(1.05, 0.78, 1.0), smooth=False)
    corners = []                                                                 # liseré de braise sur les aretes de la hotte
    for k in range(4):
        t = R(45 + 90 * k)
        lo = Vector((hx + 3.62 * math.cos(t) * 1.05, hy + 3.62 * math.sin(t) * 0.78, Z + 5.0))
        hi = Vector((hx + 1.02 * math.cos(t) * 1.05, hy + 1.02 * math.sin(t) * 0.78, Z + 7.2))
        strut(a, "Ember", tuple(lo), tuple(hi), 0.07, seg=3)
        corners.append(lo)
    for k in range(4):
        strut(a, "Ember", tuple(corners[k]), tuple(corners[(k + 1) % 4]), 0.07, seg=3)
    a.box("Stone", (1.6, 1.4, 6.0), (hx, hy - 0.2, Z + 9.9), bevel=0.08)
    a.box("Stone", (2.0, 1.8, 0.35), (hx, hy - 0.2, Z + 12.9))
    a.cyl("Ember", 0.72, 0.1, (hx, hy - 0.2, Z + 13.07), seg=4, rot=(0, 0, R(45)), caps=False, smooth=False)
    # soufflet de cuir (devant le foyer, a gauche, dans la longueur Y) sur un cadre de fer, buse dans la face avant du foyer
    bx_, by_ = hx - 1.5, hy + 3.55
    prof = [(-1.36, 0.0), (-1.0, 0.47), (0.0, 0.72), (1.0, 0.47), (1.36, 0.0), (1.0, -0.47), (0.0, -0.72), (-1.0, -0.47)]
    rz = (R(90), 0, R(90))
    hinge = (bx_, by_ - 1.36, Z + 1.6)                                          # charniere cote buse : le soufflet est ouvert
    for f, sc_, th in ((0.0, 1.0, 0.12), (0.25, 0.93, 0.2), (0.5, 0.78, 0.2), (0.75, 0.93, 0.2), (1.0, 1.0, 0.12)):
        v = a.prism("LeatherDark", [(x * sc_, y * sc_) for x, y in prof], th, (bx_, by_, Z + 1.56 + 0.62 * f), rot=rz)
        S.xform(v, S.about(hinge, rx=R(16) * f))
    v = a.beam("LeatherDark", (bx_, by_ + 1.3, Z + 2.25), (bx_, by_ + 1.85, Z + 2.65), 0.16, 0.16)   # poignee
    S.xform(v, S.about(hinge, rx=R(16)))
    for sy in (-1, 1):
        for sx in (-1, 1):
            a.beam("Iron", (bx_ + sx * 0.45, by_ + sy * 0.85, Z), (bx_ + sx * 0.45, by_ + sy * 0.85, Z + 1.5), 0.15, 0.15)
    tube(a, "Iron", [(bx_, by_ - 1.3, Z + 1.93), (bx_, hy + 2.1, Z + 1.8), (bx_, hy + 1.6, Z + 1.75)], 0.15, seg=6)
    # enclume sur son billot de pierre (devant a droite) : pied, taille, table, bigorne, talon
    ax, ay = 2.6, 1.6
    a.cyl("Stone", 1.1, 1.75, (ax, ay, Z), seg=8, smooth=False)
    az = Z + 1.75
    a.cone("Iron", 0.95, 0.55, (ax, ay, az), seg=4, twist=R(45), rtop=0.55, scale=(1.3, 0.8, 1.0), smooth=False)
    a.box("Iron", (1.0, 0.6, 0.45), (ax, ay, az + 0.75))
    a.box("Iron", (2.4, 0.9, 0.45), (ax, ay, az + 1.18), bevel=0.05)
    a.cone("Iron", 0.36, 1.45, (ax + 1.2, ay, az + 1.2), rot=(0, R(90), 0), seg=8, smooth=True, scale=(1.0, 1.25, 1.0))
    a.box("Iron", (0.4, 0.7, 0.3), (ax - 1.35, ay, az + 1.25))
    a.box("Ember", (1.25, 0.16, 0.12), (ax - 0.15, ay + 0.05, az + 1.46), rot=(0, 0, R(14)))   # fer porte au rouge
    # pinces et outils sur le bord du foyer
    for dx in (-0.25, 0.25):
        a.beam("Iron", (hx + 1.8 + dx, hy + 1.6, Z + 2.92), (hx + 2.4 + dx * 2, hy + 2.6, Z + 0.05), 0.07, 0.07)
    # grand marteau (groupe Hammer : il frappe autour du repere HammerPivot)
    a.group = "Hammer"
    piv = Vector((ax - 2.3, ay + 0.1, az + 1.85))                                # bout du manche (le marteau leve)
    head = Vector((ax - 0.25, ay + 0.1, az + 3.25))
    dd = head - piv
    strut(a, "Iron", tuple(piv), tuple(head + dd.normalized() * 0.3), 0.1, seg=6)
    a.box("Iron", (0.75, 0.72, 1.2), tuple(head + dd.normalized() * 0.1), rot=(0, math.atan2(-dd.z, dd.x), 0), bevel=0.06)
    a.group = None
    cols = [("Slab", (0, 0, 0.25), (13.4, 11.6, 0.5)), ("Hearth", (hx, hy, Z + 1.45), (5.5, 3.9, 2.9)),
            ("Chimney", (hx, hy - 0.2, Z + 9.9), (1.6, 1.4, 6.0)), ("AnvilBlock", (ax, ay, Z + 1.4), (2.2, 2.2, 2.8)),
            ("Bellows", (bx_, by_, Z + 1.4), (1.6, 3.0, 2.8))]
    markers = {"HammerPivot": (tuple(piv), (0, 1, 0)), "Strike": ((ax - 0.15, ay + 0.05, az + 1.5), (0, 0, 1)),
               "Fire": ((hx, hy, Z + 3.0), (0, 0, 1)), "Ember_1": ((ax - 0.15, ay, az + 1.6), None),
               "Ember_2": ((hx, hy, Z + 3.2), None), "Ember_3": ((hx, hy - 0.2, Z + 13.3), None),
               "SharpenCenter": ((0, 2.5, Z), (0, 1, 0))}
    sh = normalize(a)
    cols, markers = shifted(sh, cols, markers)
    return dict(cols=cols, markers=markers, sep_hosts={"Ember": "Embers"}, groups_doc=[
        "Forge de 13,4 × 11,6 studs (base 14 × 14), cheminée à 13,6 : dalle, foyer massif, billot et cheminée de pierre "
        "(`Stone`, texture déjà envoyée) ; **hotte de fer**, enclume (pied, taille, table, bigorne, talon), buse, cadre du "
        "soufflet et pinces (`Iron`) ; **soufflet de cuir** (`LeatherDark`).",
        "**Braise** (`Ember`, Neon #E8343F) : lit de braises du foyer, gueule de la tuyère, **fer porté au rouge** sur "
        "l'enclume, **liseré sur les arêtes et le bord de la hotte**, couronne de la cheminée.",
        "Groupe `Hammer` (`Hammer_Iron`, grand marteau de fer) : il **frappe** en tournant autour du repère `HammerPivot` "
        "(axe = LookVector, ± 35°, 0,5 s par coup, à l'approche) ; à chaque coup, gerbe d'étincelles au repère `Strike`.",
        "Repères : `Fire` (foyer : crépitement, souffle du soufflet), `Ember_1` à `Ember_3` (étincelles de l'enclume, "
        "braises du foyer et de la cheminée, Part séparée `Embers`), `SharpenCenter` (centre de la zone d'affûtage de "
        "20 studs, devant la forge). Collisions : dalle, foyer, cheminée, billot, soufflet."])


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


add("BrazierSummit", b_brazier, 2000, "Mythic", "Monument", "Monument", "grand brasero des cimes", "4/3/3/3/2/1 = 16")
add("SnowWheel", b_snow_wheel, 2000, "Mythic", "Monument", "Monument", "grande roue des neiges (6 nacelles)",
    "4/3/3/3/2/1 = 16")
add("Montgolfiere", b_montgolfiere, 2000, "Mythic", "Monument", "Monument", "montgolfière captive", "4/3/3/3/2/1 = 16")
add("ForgeEmber", b_forge, 2000, "Mythic", "Monument", "Monument", "forge de braise", "3/4/3/3/2/1 = 16")
add("GearParaglider", b_paraglider, 2000, "Mythic", "Gear", "Hold", "parapente (aile déployée)", "4/3/3/3/2/1 = 16")
add("AuroraSpire", b_aurora_spire, 2000, "Divine", "Monument", "Monument", "flèche de l'aurore", "4/4/4/3/3/2 = 20")
add("GearAuroraBoard", b_aurora_board, 2000, "Divine", "Gear", "Hold", "planche volante de l'aurore", "4/4/4/3/3/2 = 20")
add("GadgetAuroraWand", b_aurora_wand, 1200, "Divine", "Gadget", "Instant", "baguette d'aurore", "3/4/4/3/3/2 = 19")


# =========================================================================================================
# Rendus : planche de controle (avatar 5 studs), planche « porte », cartes 512 x 512 a fond transparent
def emit_mat(k):
    hx, st = EMIT[k]
    return V.simple_mat(f"M_{k}_emit", hx, 0.3, emit=st)


def rainbow_mat(name="M_Aurora_card"):
    """Carte seulement : les 7 cles de l'arc-en-ciel dore reparties le long de la piece (instantane de l'animation)."""
    m = bpy.data.materials.new(name)
    nt = m.node_tree
    for nd in list(nt.nodes):
        if nd.type != "OUTPUT_MATERIAL":
            nt.nodes.remove(nd)
    out = next(nd for nd in nt.nodes if nd.type == "OUTPUT_MATERIAL")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    mth = nt.nodes.new("ShaderNodeMath")
    mth.operation = "MULTIPLY_ADD"
    mth.inputs[1].default_value = 0.9
    mth.inputs[2].default_value = 0.0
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
    add_ = nt.nodes.new("ShaderNodeMath")
    add_.operation = "ADD"
    L(sep.outputs[2], add_.inputs[0])
    L(sep.outputs[0], add_.inputs[1])
    L(add_.outputs[0], mth.inputs[0])
    L(mth.outputs[0], frc.inputs[0])
    L(frc.outputs[0], ramp.inputs[0])
    L(ramp.outputs["Color"], em.inputs["Color"])
    L(em.outputs[0], out.inputs["Surface"])
    return m


def preview(built):
    for b in built:
        S.preview_materials(root, b["objs"])
        for o in b["objs"]:
            k = o.name.rsplit("_", 1)[-1]
            if k in EMIT:
                o.data.materials[0] = emit_mat(k)
            elif k == "Crystal":
                o.data.materials[0] = V.simple_mat("M_Crystal_prev", "BFE9FF", 0.05, alpha=0.7)
            elif k == "Frost":
                o.data.materials[0] = V.simple_mat("M_Frost_prev", "CFE6F5", 0.2)
            elif k == "Gold":
                o.data.materials[0] = V.simple_mat("M_Gold_prev", "E2B03C", 0.3)
                bsdf = next(nd for nd in o.data.materials[0].node_tree.nodes if nd.type == "BSDF_PRINCIPLED")
                bsdf.inputs["Metallic"].default_value = 0.85


def cabin_ghosts(by, coll):
    """Rendu seulement : les 5 copies de la nacelle que pose la finition (meme maillage, translation)."""
    out = []
    objs = by["MET_Collection_SnowWheel"]
    cab = [o for o in objs if "_Cabin_" in o.name]
    mk = INFO["MET_Collection_SnowWheel"]["markers"]
    p1 = Vector(mk["Cabin_1"][0])
    for k in range(2, 7):
        d = (Vector(mk[f"Cabin_{k}"][0]) - p1) * U
        for o in cab:
            c = o.copy()
            coll.objects.link(c)
            c.matrix_world = Matrix.Translation(d) @ o.matrix_world
            c.name = o.name.replace("_Cabin_", f"_Cabin{k}_") + "_ghost"
            out.append(c)
    return out


INFO = {}


def render(sc, built, mdir):
    for b in built:
        INFO[b["spec"]["name"]] = b["info"]
    preview(built)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    by = {b["spec"]["name"]: b["objs"] for b in built}
    ghosts = cabin_ghosts(by, prev)
    wheel = next(b for b in built if b["spec"]["name"] == "MET_Collection_SnowWheel")
    wheel["objs"] = wheel["objs"] + ghosts                                        # la planche montre les 6 nacelles
    ref = V.person(prev, 0.0, 0.0)
    tiles = S.render_tiles(sc, built, mdir, "colM1_tmp", ref, res=(620, 480), samples=32)
    W_, H_ = S.save_grid(tiles, 4, os.path.join(mdir, f"{SLUG}_sheet.png"))
    print(f"SHEET {SLUG}_sheet.png {W_}x{H_}", flush=True)
    # planche « porte » : parapente et planche avec l'avatar au repere ; baguette a cote de la main ; monuments + avatar
    for o in ref:
        o.hide_render = True
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    out_tiles = []

    def show(objs, on=True):
        for o in objs:
            o.hide_render = (not on) or o.name.split(".")[0].endswith("_Anchor")
    for nm, lab, direction in (("MET_Collection_GearParaglider", "GearParaglider : avatar au repère BodyBackAttachment",
                                (0.9, 1.3, 0.35)),
                               ("MET_Collection_GearAuroraBoard", "GearAuroraBoard : avatar debout sur Seat",
                                (1.0, 0.7, 0.45))):
        info = INFO[nm]
        if nm.endswith("AuroraBoard"):
            av = Vector(info["markers"]["Seat"][0])
            ppl = V.person(prev, 0.0, 0.0)                                       # de profil : regard vers +X
            for o in ppl:
                o.rotation_euler.z = R(90)
                o.location = av * U
        else:
            av = Vector(info["avatar_at"])
            ppl = V.person(prev, av.x, av.y)                                     # pieds au sol, modele releve
            for o in by[nm]:
                o.location.z = -av.z * U
            av = Vector((av.x, av.y, 0.0))
            bpy.context.view_layer.update()
        show(by[nm])
        mn, mx = V.bbox_studs([o for o in by[nm] if not o.name.endswith("_Anchor")])
        mn.z = min(mn.z, av.z)
        mx.z = max(mx.z, av.z + 5.0)
        out_tiles.append(_shot(sc, mn, mx, os.path.join(mdir, f"colM1_porte_{nm[15:].lower()}.png"), lab, direction))
        show(by[nm], False)
        for o in by[nm]:
            o.location.z = 0.0
        for o in ppl:
            o.hide_render = True
    # monuments cote a cote avec un avatar (meme echelle)
    junk = []
    x = 0.0
    for nm, w in (("MET_Collection_BrazierSummit", 15), ("MET_Collection_ForgeEmber", 17), ("MET_Collection_Montgolfiere", 18),
                  ("MET_Collection_SnowWheel", 18), ("MET_Collection_AuroraSpire", 0)):
        junk += S.place_copy(by[nm], prev, (x, 0, 0), 0.0)
        if nm.endswith("SnowWheel"):
            junk += S.place_copy(ghosts, prev, (x, 0, 0), 0.0)
        x += w
    ppl = V.person(prev, 7.5, 8.0)
    out_tiles.append(_shot(sc, Vector((-8, -8, 0)), Vector((x + 7, 8, 36)), os.path.join(mdir, "colM1_porte_monuments.png"),
                           "Flèche · Grande roue · Montgolfière · Forge · Brasero (avatar 5 studs)", (-0.12, 1.0, 0.2), lens=40))
    for o in junk + ppl:
        o.hide_render = True
    # baguette tenue : avatar et baguette au repere Grip, pres de la main droite
    nm = "MET_Collection_GadgetAuroraWand"
    grip = Vector(INFO[nm]["markers"]["Grip"][0])
    hand = Vector((1.5, 0.6, 2.4))                                               # main droite d'un avatar bloc tendue
    junk = S.place_copy(by[nm], prev, tuple(hand - grip), 0.0)
    ppl = V.person(prev, 0.0, 0.0)
    out_tiles.append(_shot(sc, Vector((-1.5, -1, 0)), Vector((3, 4, 5.5)), os.path.join(mdir, "colM1_porte_wand.png"),
                           "GadgetAuroraWand : repère Grip dans la main droite", (1.2, 1.0, 0.45)))
    for o in junk + ppl:
        o.hide_render = True
    S.save_grid(out_tiles, 2, os.path.join(mdir, f"{SLUG}_porte.png"))
    print(f"SHEET {SLUG}_porte.png", flush=True)
    for o in ghosts:
        o.hide_render = True
    cards(sc, built)
    for o in ghosts:
        o.hide_render = True
    return [f"assets/models/{CAT}/{SLUG}_sheet.png", f"assets/models/{CAT}/{SLUG}_porte.png"] + \
        [f"assets/icons/collection/{b['spec']['cid']}.png" for b in built]


def _shot(sc, mn, mx, path, lab, direction, lens=45, res=(760, 600)):
    for ob in [o for o in sc.objects if o.type == "CAMERA" or o.name.startswith("Label")]:
        bpy.data.objects.remove(ob)
    S._scene_ready(sc, res, 32)
    cam = K.frame_camera(sc, Vector(mn) * U, Vector(mx) * U, direction=direction, lens=lens, margin=1.0,
                         aspect=res[0] / res[1])
    S.label(sc, lab, res[0] / res[1])
    K.render_to(sc, path)
    return path


def card_scene(sc):
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.resolution_x = sc.render.resolution_y = 512
    try:
        sc.eevee.taa_render_samples = 64
    except Exception:
        pass
    for o in sc.objects:
        if o.name == "Ground" or o.name.startswith("RefPerson") or o.name.startswith("Label"):
            o.hide_render = True


def fit_camera(sc, objs, direction, lens=50, fill=0.86):
    """Camera perspective qui cadre exactement les sommets visibles (carre), regard selon `direction`, centree sur la
    silhouette projetee : l'objet occupe `fill` de la plus grande dimension de l'image."""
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
        # recentrer (decalage lateral dans le plan de la camera, a la profondeur du centre) puis ajuster la distance
        depth = (Rinv @ (c - cam)).z * -1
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
    return cam


def card_shot(sc, objs, path, direction=(0.95, 1.3, 0.62)):
    for o in [o for o in sc.objects if o.type == "MESH"]:
        o.hide_render = True
    for o in objs:
        o.hide_render = o.name.split(".")[0].endswith("_Anchor")
    for ob in [o for o in sc.objects if o.type == "CAMERA" or o.name.startswith("Label")]:
        bpy.data.objects.remove(ob)
    vis = [o for o in objs if not o.hide_render]
    fit_camera(sc, vis, direction)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    K.render_to(sc, path)
    print(f"CARD {os.path.relpath(path, root)}", flush=True)


CARD_DIR = {"GearParaglider": (0.9, 1.5, 0.75), "GearAuroraBoard": (1.2, 0.75, 0.85), "GadgetAuroraWand": (1.25, 0.8, 0.7),
            "SnowWheel": (0.7, 1.4, 0.45)}


def cards(sc, built):
    card_scene(sc)
    rb_m = rainbow_mat()
    for b in built:
        cid = b["spec"]["cid"]
        objs = b["objs"]
        for o in objs:
            if o.name.split(".")[0].endswith("_Aurora"):
                o.data.materials[0] = rb_m
        card_shot(sc, objs, os.path.join(root, "assets", "icons", "collection", f"{cid}.png"),
                  direction=CARD_DIR.get(cid, (0.95, 1.3, 0.62)))
    sc.render.film_transparent = False


# =========================================================================================================
def fit(size, slot):
    lim = SLOTS.get(slot)
    x, y, z = size
    if lim is None:
        return "objet porté ou tenu", True
    L, P, H = lim
    ok = ((x <= L + 1e-6 and z <= P + 1e-6) or (x <= P + 1e-6 and z <= L + 1e-6)) and y <= H + 1e-6
    base14 = x <= 14.05 and z <= 14.05
    return ("emplacement 24 × 24 × 40" + ("" if base14 else " (dépasse la base 14 × 14 de la sculpture)"), ok)


INTRO = ["Commande : Studio Director, 2026-12-10 (agent Art permanent, DEC-088, demande du créateur) : **les plus rares "
         "d'abord** : parmi les 15 Mythiques et 8 Divins, les objets qui sont des **objets 3D** (pas les auras, effets, "
         "titres, cadres ni impacts). Travail préparatoire : **rien n'entre dans la version jouée ce soir**.",
         "",
         "**8 objets, 8 FBX** : `BrazierSummit`, `SnowWheel`, `Montgolfiere`, `ForgeEmber` (monuments), `GearParaglider` "
         "(Mythiques), `AuroraSpire`, `GearAuroraBoard`, `GadgetAuroraWand` (Divins). Choix : `RideDogSled` (`MET_Glisse_DogSled_A`) et "
         "`PalAuroraSpirit` (`AuroraWolf`, compagnons) ont **déjà un modèle importé** (audit du 2026-12-09) : pas de "
         "nouveau maillage, seulement leur **carte** (rendu des FBX du dépôt).",
         "",
         "Budget demandé : **≤ 2 000 triangles (visé < 1 500) et ≤ 5 MeshParts par objet**, une matière par MeshPart, "
         "collisions séparées (Parts simples de la finition). Signatures (Art Bible §55.2, §55.3) : **Mythique** = forme "
         "unique, liseré Neon rouge brillant `Ember` #E8343F, repères de braises (Part séparée `Embers`) ; **Divin** = "
         "**une seule pièce `_Aurora`** (Neon, couleur animée par le code sur les 7 clés de l'arc-en-ciel doré, §47.2), "
         "cristal et or, repères `Glint` et poussière de cristal. Aucune PointLight (DEC-082), aucun texte ni logo "
         "(DEC-050), aucune image nouvelle (pierre et bois sombre reprennent les textures déjà envoyées).",
         "",
         "**Cartes 512 × 512** (fond transparent, cadrage 3/4) : `assets/icons/collection/<Id>.png`, pour la future bande "
         "d'ouverture des coffres. Sur les cartes des Divins, la pièce `_Aurora` montre les 7 clés de l'arc-en-ciel doré "
         "réparties le long de la pièce (instantané de l'animation) ; dans le jeu, la pièce a une couleur à la fois.",
         "",
         "Cartes des 3 Mythiques et Divins **déjà modélisés** (même cadrage, même éclairage, FBX du dépôt relus, rien de "
         "remodelé) : `PalChamoisEmber`, `RideDogSled` (traîneau et 4 chiens `MET_Animal_SledDog_Standing` aux repères "
         "`Dog_*`), `PalAuroraSpirit` (loup translucide) : `tools/blender/render_collection_cards.py` (réutilisable pour "
         "les cartes de tous les objets qui ont déjà un modèle)."]


def sections(models):
    rows = ["| Modèle | Id | Rareté | Emplacement | Size Studio X × Y × Z (studs) | Limite | Tient | Triangles / budget | "
            "MeshParts | Prestige proposé (S/D/L/P/M/Son) |", "|---|---|---|---|---|---|---|---|---|---|"]
    for m in models:
        r = ROLE[m["name"]]
        x, y, z = m["rr"]["size_studio"]
        txt, ok = fit((x, y, z), r["slot"])
        print(f"FIT {m['name']} slot={r['slot']} size=({x}, {y}, {z}) ok={ok}", flush=True)
        rows.append(f"| `{m['name']}` | `{r['cid']}` | {r['rarity']} | `{r['slot']}` | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | "
                    f"{txt} | {'oui' if ok else '**NON**'} | {m['rr']['triangles']} / {m['budget']} | "
                    f"{len(m['rr']['parts'])} | {r['prestige']} |")
    tot = sum(m["rr"]["triangles"] for m in models)
    wheel = next(m for m in models if m["name"].endswith("SnowWheel"))
    cab = sum(v for k, v in wheel["rr"]["parts"].items() if "_Cabin_" in k)
    rows += ["", f"Total : **{tot} triangles** pour {len(models)} modèles, "
             f"{sum(len(m['rr']['parts']) for m in models)} MeshParts. Grande roue **après la finition** (5 nacelles "
             f"recopiées, même MeshId) : {wheel['rr']['triangles'] + 5 * cab} triangles affichés, "
             f"{len(wheel['rr']['parts']) + 5} MeshParts, **5 maillages uniques**.",
             "", "Paliers (§55.2) : Mythique 15 à 17 (S ≥ 3, L ≥ 3, P ≥ 3, M ≥ 2, son ≥ 1), Divin 18 à 22 (L = 4, P ≥ 3, "
             "M ≥ 3, son 2). Notes proposées par l'Art, à revoir avec la planche ; P, M et Son supposent les "
             "particules, mouvements et sons proposés (code et son : rien n'est fait)."]
    keys = ["Clés du lot (couleur et matière posées par la finition, table `EXTRA`) :", "",
            "| Clé | Couleur | Matière | Usage |", "|---|---|---|---|"]
    for k, (hx, mat, *_r, use) in KEYS.items():
        keys.append(f"| `{k}` | #{hx} | {mat} | {use} |")
    keys += ["", "La finition pose **Transparency 0,25** sur `Crystal`. Textures reprises (SurfaceAppearance déjà "
             "envoyées) : `Stone` (socles), `WoodDark` (quai de la grande roue)."]
    anim = ["Groupes et pièces animables (script client commun, §55.3 ; rien n'est codé) :", "",
            "| Modèle | Pièce ou groupe | Mouvement proposé | Repère |", "|---|---|---|---|",
            "| `BrazierSummit` | `Flame` | vacillement (Transparency 0 à 0,3, 8 Hz au plus) | `Fire` |",
            "| `BrazierSummit` | — | braises qui montent (20 particules au plus, à moins de 80 studs) | `Ember_1` à `_3` |",
            "| `Montgolfiere` | Model | monte et descend (± 0,6 stud, 4 s) ; à bord : monte à 60 studs (capacité) | `BalloonPivot` |",
            "| `Montgolfiere` | — | le brûleur rugit et crache des braises à l'approche (flamme et particules du code) | `Burner`, `Ember_1`, `Ember_2` |",
            "| `ForgeEmber` | `Hammer` | le marteau frappe (± 35° autour de l'axe, 0,5 s) à l'approche ; étincelles | `HammerPivot`, `Strike` |",
            "| `SnowWheel` | `Rotor` | rotation autour de l'axe (1 tour en 40 s ; plus vite avec des passagers) | `RotorPivot` |",
            "| `SnowWheel` | `Cabin`, `Cabin2` … `Cabin6` | translation avec leur repère `Cabin_k` (restent verticales) | `Cabin_1` à `_6` |",
            "| `GearParaglider` | Model | roulis ± 4° selon le virage ; braises aux bouts d'aile en vol | `Ember_L`, `Ember_R` |",
            "| `AuroraSpire` | `_Aurora` | couleur sur les 7 clés (4 s par tour) ; s'intensifie à l'approche (I 2) | `AuroraCenter` |",
            "| `AuroraSpire` | — | poussière de cristal, carillon à l'approche | `Dust_1`, `Dust_2`, `Chime` |",
            "| `GearAuroraBoard` | `_Aurora` | couleur sur les 7 clés ; poussière de cristal aux traînes en vol | `Trail_L`, `Trail_R` |",
            "| `GadgetAuroraWand` | `_Aurora` | couleur sur les 7 clés ; l'anneau tourne (1 tour en 3 s) | `Tip` |"]
    clone = ["La finition de ce lot contient un bloc en plus (après la finition commune) : pour `MET_Collection_SnowWheel`, "
             "elle recopie les MeshParts du groupe `Cabin` aux repères `Cabin_2` à `Cabin_6` (translation seule, noms "
             "`…_Cabin<k>_Frost`), sans rien refaire si les copies existent. Sortie attendue : `[MET] MET_Collection_SnowWheel "
             ": 5 nacelles recopiées (5 MeshParts)`.",
             "", "`FinishImport` mesure le modèle **avant** ce bloc (une nacelle) : valeurs de la checklist ci-dessous."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Clés et matières", keys), ("Mouvements", anim),
            ("Nacelles de la grande roue (finition)", clone)]


LIMITS = ["Rien n'est importé ; aucune capture Studio (qualité haute et basse, éclairage Realistic, à faire à l'import, "
          "DEC-025). Statut : **exécuté localement** (généré, exporté, FBX relus, planches et cartes rendues dans Blender). "
          "Aucun envoi Open Cloud.",
          "**Grande roue** : elle ne tient pas dans la base 14 × 14 de la sculpture de neige (20,6 studs de large), mais "
          "tient dans l'emplacement Monument **24 × 24 × 40** (MODELES_STATION annexe A) ; en tournant, une nacelle va "
          "jusqu'à 11,9 studs du centre (< 12). Si le créateur veut 14 × 14 pour tous les monuments, la roue doit passer à "
          "4 nacelles et 6 studs de rayon (trop petite pour s'y asseoir) : à trancher.",
          "**Grande roue, budget** : 5 MeshParts dans le FBX, mais **10 MeshParts après la finition** (5 nacelles recopiées, "
          "même MeshId, nécessaire pour qu'elles restent verticales quand la roue tourne). Variante possible : roue fixe, "
          "6 nacelles dans une seule MeshPart (5 MeshParts au total, plus d'animation).",
          "**Bloc de recopie des nacelles non exécuté dans Studio** (comme tous les scripts de finition de ce lot) : à "
          "contrôler à l'import (6 nacelles visibles, verticales, au bout des 6 axes).",
          "**Montgolfière** : tout le modèle bouge (aucune pièce fixe) ; les amarres ne sont pas modélisées (elles "
          "s'allongeraient quand le ballon monte) : 4 `Beam` ou `RopeConstraint` du code entre les repères `Tether_k` et "
          "`TetherTop_k`. Enveloppe en toile simple (vue des deux côtés seulement si le moteur rend les faces arrière : "
          "la bouche est ouverte vers le bas, l'intérieur peut paraître vide en qualité basse).",
          "**Forge** : le marteau est en fer (manche compris) pour tenir en 5 MeshParts ; le soufflet ne bouge pas "
          "(proposition : il peut s'écraser en Size par le code).",
          "**Parapente** : aile stylisée de 15 studs d'envergure (un vrai parapente ferait ~ 40 studs) ; sellette taillée "
          "pour le torse R15 bloc ; sur un avatar Rthro, la sellette flotte ou entre dans le torse (accessoire rigide, "
          "comme les sacs du lot 3). Pas d'état « plié » : dans le sac, seule la carte le montre.",
          "**Planche volante** : posture « de profil » reprise de la planche de pin (`RidePose` = \"Board\") ; à confirmer "
          "avec l'animation de vol (Lead).",
          "**Pièce `_Aurora`** : la couleur par défaut (#59E8B5, comme le loup et le coffre de l'aurore) reste fixe tant que "
          "le script commun des Divins n'existe pas. Les cartes montrent l'arc-en-ciel doré (rendu Blender).",
          "**Cartes** : rendus Blender (Eevee, fond transparent, 512 × 512), pas des captures Studio : le Neon de Roblox "
          "brille un peu différemment. Aucune image n'est envoyée.",
          "Particules, sons, mouvements et capacités (téléportations, places assises, vol) : seulement des **repères** et "
          "des propositions ; rien n'est codé."]


models = V.run_pipeline(root, "model_collection_lotM1.py", SLUG, "Collection v7, lot M1 (Mythiques et Divins)",
                        SPECS, render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                        finish_title="collection v7, lot M1", category=CAT, fiche_prefix="import", finish_prefix="finish")
print(f"COLM1_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)

# Finition : recopie des nacelles de la grande roue (bloc ajoute au script genere)
fin = os.path.join(root, "tools", "blender", f"finish_{SLUG}_studio.luau")
with open(fin, encoding="utf-8") as f:
    src = f.read()
anchor = "if recording then\n"
assert src.count(anchor) == 1, "point d'insertion de la finition introuvable"
block = '''-- Lot M1 : nacelles de la grande roue. Le FBX n'en contient qu'une (groupe `Cabin`, au repère `Cabin_1`) ; on la recopie
-- aux repères `Cabin_2` à `Cabin_6` (translation seule : la nacelle reste verticale ; même MeshId, une seule image du
-- maillage en mémoire). Ne refait rien si les copies existent déjà.
for _, root in Selection:Get() do
\tif not (root:IsA("Model") and root.Name == "MET_Collection_SnowWheel") then
\t\tcontinue
\tend
\tlocal markers = root:FindFirstChild("Markers")
\tlocal a1 = markers and markers:FindFirstChild("Cabin_1")
\tif not (a1 and a1:IsA("Attachment")) then
\t\twarn("[MET] MET_Collection_SnowWheel : repère Cabin_1 introuvable, nacelles non recopiées")
\t\tcontinue
\tend
\tlocal master: { MeshPart } = {}
\tfor _, d in root:GetDescendants() do
\t\tif d:IsA("MeshPart") and string.find(d.Name, "_Cabin_", 1, true) then
\t\t\ttable.insert(master, d)
\t\tend
\tend
\tlocal made = 0
\tfor k = 2, 6 do
\t\tlocal ak = (markers :: Instance):FindFirstChild("Cabin_" .. k)
\t\tif not (ak and ak:IsA("Attachment")) then
\t\t\twarn(`[MET] MET_Collection_SnowWheel : repère Cabin_{k} introuvable`)
\t\t\tcontinue
\t\tend
\t\tlocal delta = ak.WorldPosition - (a1 :: Attachment).WorldPosition
\t\tfor _, m in master do
\t\t\tlocal newName = (string.gsub(m.Name, "_Cabin_", `_Cabin{k}_`))
\t\t\tif root:FindFirstChild(newName, true) then
\t\t\t\tcontinue
\t\t\tend
\t\t\tlocal c = m:Clone()
\t\t\tc.Name = newName
\t\t\tc.CFrame = m.CFrame + delta
\t\t\tc.Parent = m.Parent
\t\t\tmade += 1
\t\tend
\tend
\tprint(`[MET] MET_Collection_SnowWheel : {made} MeshParts de nacelle recopiées ({#master} par nacelle)`)
end
'''
src = src.replace(anchor, block + anchor, 1)
with open(fin, "w", encoding="utf-8", newline="\n") as f:
    f.write(src)
print("FINISH_PATCHED cabins", flush=True)

d = dict(title="Collection v7, lot M1 : 8 objets 3D Mythiques et Divins",
         script="model_collection_lotM1.py", blend=f"assets/blender/{CAT}/{SLUG}.blend", models=models,
         renders=([f"assets/models/{CAT}/{SLUG}_sheet.png", f"assets/models/{CAT}/{SLUG}_porte.png"]
                  + [f"assets/icons/collection/{s['cid']}.png" for s in SPECS]) if DO_RENDER else [],
         finish=f"finish_{SLUG}_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-collection-lotM1-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
