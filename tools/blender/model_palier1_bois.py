# model_palier1_bois.py : modeles des paliers visuels qui manquaient pour la V1 (DEC-077, planches 112, 114, 111, 31, 64b) :
#   MET_School_Carpet_A_Look1  : tapis roulant des debutants, palier 1 « blocs couleur bois » (planche 114, palier 1)
#   MET_Equip_SnowCannon_A_Look1 : canon a neige, palier 1 en blocs (planche 111, formes du palier 1, couleurs bois)
#   MET_Building_Rental_L1_Look1 : location de skis, palier 1 en blocs (planches 31 niveau 1 et 64b palier 1)
#   MET_School_Carpet_A_Look3  : tapis roulant, palier 3 « realiste et riche » (planche 114, palier 3)
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_palier1_bois.py -- <racine> [--no-render]
#         [--render=<fichier>,<fichier>]  (planches a refaire ; par defaut : toutes)
# Sorties : assets/models/kit_palier1/<objet>.fbx (+ _parts.json), assets/blender/kit_palier1/palier1_bois.blend,
#   docs/reports/img/import-palier1-bois-<objet>-<date>.png (avatar de 5 studs), tools/blender/finish_palier1_bois_studio.luau,
#   docs/reports/import-palier1-bois-<date>.md.
#
# Conventions (Art Bible §20-§23, skill import-blender-roblox) : construction en studs, export en metres (1 stud = 0,28 m),
# origine au sol au centre de l'emprise, facade +Y Blender = -Z Roblox, une matiere par MeshPart, aucune MeshPart ne
# collisionne (Colliders = Parts simples), reperes = Attachments sous `Markers`, aucun texte ni marque modelise (DEC-050).
# Palier 1 (DEC-077) : blocs lisses bruns, un peu de gris pierre et de blanc, jamais de couleur vive, une touche chaude.
#
# Contrats repris du code et des fiches (ne pas changer sans le Lead) :
#  - tapis : meme boite `_Anchor` que MET_School_Carpet_A (11 x 14 x 134 studs, pivot = repere `Carpet_1` de la butte),
#    meme profil de bande (model_v1_beginner.py : 8 studs a plat, pente de 8 %, replat), memes reperes `Belt_0..3`,
#    `RideStart`, `RideEnd`, `Exit`, `Queue_1..3`, `Lights_1..2` (SchoolController.CARPET_MARKS), memes collisions, pieces
#    `*_RailLight_*` (allumees par SchoolController) ;
#  - canon : enveloppe et reperes de MET_Tree_SnowCannon (7,26 x 9,41 x 7,49 ; `HeadPivot`, `Nozzle`, `FanAxis` ; groupes
#    `Head` et `Fan`), pour etre interchangeable dans Config/SkillVisuals ;
#  - location : emprise Config/Buildings.Rental 20 x 14 studs, enveloppe proche de MET_Building_Rental_L1_V3
#    (16,48 x 14,66 x 12,46), enseigne vierge pour `signs`, emplacements de couleur `_Primary` / `_Secondary` / `_Accent`
#    (CustomizeRules.SlotOfName).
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
# --no-render : aucune planche refaite, mais la fiche garde la liste des planches existantes
DO_RENDER = True
RENDER_ONLY = {"__aucune__"} if "--no-render" in argv else set()
for _a in argv:
    if _a.startswith("--render="):
        RENDER_ONLY = {x for x in _a.split("=", 1)[1].split(",") if x}
CAT = "kit_palier1"
SLUG = "palier1_bois"

S.register_keys(dict(S.BLOCK_KEYS))
S.register_keys({
    "BlockIron": ("2A2D33", "SmoothPlastic", 0.55, 0.0, True, "palier 1 : fer lisse gris tres fonce (poulies, ferrures)"),
    "Pane": ("CFE3F0", "Glass", 0.05, 0.0, False, "vitre claire (transparence 0,45 posee par la finition)"),
    "BlockSand": ("C4A06E", "SmoothPlastic", 0.60, 0.0, True, "palier 1 : bloc brun sable des planches d'enseigne vierges"),
})
# Emplacements de couleur de la location (CustomizeRules.SlotOfName) : bruns du palier 1 par defaut. `Accent` existe deja
# dans la palette (bleu de piste) : la valeur est remplacee pour ce lot seulement (fiche et table EXTRA de la finition).
SLOT_KEYS = {
    "Primary": ("5A3B26", "SmoothPlastic", 0.60, 0.0, True, "emplacement 1 (porte), brun du palier 1"),
    "Secondary": ("A27A52", "SmoothPlastic", 0.60, 0.0, True, "emplacement 2 (encadrements), brun clair du palier 1"),
    "Accent": ("4A3020", "SmoothPlastic", 0.60, 0.0, True, "emplacement 3 (planches de rive), brun sombre du palier 1"),
}
S.register_keys(SLOT_KEYS)
K.PALETTE.update(SLOT_KEYS)

T_, L_, D_, ST, IR = "BlockTimber", "BlockLight", "BlockDark", "BlockStone", "BlockIron"


# =========================================================================================================== tapis : contrat
# Repris de model_v1_beginner.py (MET_School_Carpet_A) : profil de la butte et position de la bande, en studs.
Y_FOOT, Y_TOP, Y_BANK, HY = 58.0, -50.0, -63.0, 75.0
SLOPE = 0.08
HTOP = SLOPE * (Y_FOOT - Y_TOP)
LIFT = 0.25
CARPET_X = 33.0
BELT_Y0, BELT_Y1 = 66.0, -54.0
CARPET_C = (CARPET_X, (BELT_Y0 + 8.0 + (BELT_Y1 - 6.0)) / 2)
ROWS = [75, 70, 64, 62, 60, 58, 56, 54, 52, 30, 10, -10, -30, -44, -46, -48, -50, -52, -54, -58, -61, -63, -65, -68,
        -72, -75]
HW = 1.6                         # demi-largeur de la bande
OX, OY = CARPET_C


def h_raw(y):
    if y >= Y_FOOT:
        return 0.0
    if y >= Y_TOP:
        return SLOPE * (Y_FOOT - y)
    if y >= Y_BANK:
        return HTOP
    if y >= -HY:
        return HTOP * (y + HY) / (Y_BANK + HY)
    return 0.0


def h(y, r=4.0, n=32):
    if y <= -66.0:
        return h_raw(y)
    return sum(h_raw(y - r + 2 * r * (i + 0.5) / n) for i in range(n)) / n


def belt_top(y):
    return h(y) + LIFT + 0.6


def sweep(a, key, x0, x1, pts):
    """Boite balayee le long d'une polyligne (y, z_bas, z_haut), section rectangulaire de x0 a x1."""
    b = a.bm(key)
    ring = []
    for y, zb, zt in pts:
        ring.append([b.verts.new(Vector(v)) for v in ((x0, y, zb), (x1, y, zb), (x1, y, zt), (x0, y, zt))])
    for i in range(len(ring) - 1):
        r0, r1 = ring[i], ring[i + 1]
        for k in range(4):
            j = (k + 1) % 4
            b.faces.new((r0[k], r0[j], r1[j], r1[k]))
    b.faces.new(ring[0])
    b.faces.new(list(reversed(ring[-1])))
    return [v for r in ring for v in r]


def carpet_rows():
    ys = [y for y in ROWS if BELT_Y1 <= y <= BELT_Y0]
    return sorted(set(ys + [BELT_Y0, BELT_Y1]), reverse=True)


def ly(y):
    """y de la butte (repere de MET_School_Ground_A) -> y local du tapis."""
    return y - OY


def carpet_contract(a, extra_cols=()):
    """Bande, reperes et collisions identiques a MET_School_Carpet_A (contrat de SchoolController et V1Service)."""
    cols, markers = V.Cols(), {}
    ys = carpet_rows()
    a.group = "Belt"
    sweep(a, "Rubber", -HW, HW, [(ly(y), h(y) + LIFT + 0.05, h(y) + LIFT + 0.6) for y in ys])
    a.group = None
    a.bx("Rubber", (-HW, ly(BELT_Y0 + 3.4), LIFT), (HW, ly(BELT_Y0 + 5.4), LIFT + 0.12))       # tapis d'embarquement
    for i, y in enumerate((BELT_Y0, Y_FOOT - 2.0, Y_TOP + 4.0, BELT_Y1)):
        markers[f"Belt_{i}"] = ((0.0, ly(y), h(y) + LIFT + 0.62), None)
    markers["RideStart"] = ((0.0, ly(BELT_Y0 - 1.0), h(BELT_Y0 - 1.0) + LIFT + 0.6), (0, -1, 0))
    markers["RideEnd"] = ((0.0, ly(BELT_Y1 + 0.5), h(BELT_Y1) + LIFT + 0.6), (0, -1, 0))
    markers["Exit"] = ((-5.0, ly(BELT_Y1 - 2.0), HTOP + LIFT), (-1, 0, 0))
    for i, y in enumerate((BELT_Y0 + 4.4, BELT_Y0 + 6.2, BELT_Y0 + 7.8), start=1):
        markers[f"Queue_{i}"] = ((0.0, ly(y), LIFT), (0, -1, 0))
    zb, zt = h(BELT_Y0) + LIFT, h(BELT_Y1) + LIFT
    markers["Lights_1"] = ((0.0, ly(BELT_Y0 + 1.6), zb + 2.6), None)
    markers["Lights_2"] = ((0.0, ly(BELT_Y1 - 1.5), zt + 2.6), None)
    V.anchor(a, (-5.5, -67.0, 0.0), (5.5, 67.0, 14.0))
    th = 0.6
    ang = math.atan(SLOPE)
    for i, (y0, y1, an) in enumerate([(BELT_Y0, Y_FOOT, 0.0), (Y_FOOT, Y_TOP, ang), (Y_TOP, BELT_Y1, 0.0)], start=1):
        h0, h1 = h_raw(y0), h_raw(y1)
        ln = math.hypot(y0 - y1, h1 - h0)
        n = Vector((0.0, math.sin(an), math.cos(an)))
        mid = Vector((0.0, (y0 + y1) / 2 - OY, (h0 + h1) / 2 + LIFT + 0.6)) - n * th / 2
        cols.add_c(f"Belt_{i}", tuple(mid), (2 * HW, ln, th), rotx=-an)
        for sx in (-1, 1):
            cols.add_c(f"Kerb{'R' if sx > 0 else 'L'}_{i}", tuple(mid + Vector((sx * (HW + 0.25), 0, 0.2))),
                       (0.5, ln, th + 0.4), rotx=-an)
    cols.add("HousingBottom", (-HW - 0.7, ly(BELT_Y0), 0), (HW + 0.7, ly(BELT_Y0 + 3.4), zb + 1.3))
    cols.add("HousingTop", (-HW - 0.7, ly(BELT_Y1 - 3.0), 0), (HW + 0.7, ly(BELT_Y1), zt + 1.3))
    cx, cy = HW + 3.2, ly(BELT_Y0 + 2.0)
    cols.add("Console", (cx - 0.55, cy - 0.45, 0), (cx + 0.55, cy + 0.45, zb + 3.25))
    for c in extra_cols:
        cols.append(c)
    return cols, markers, (zb, zt, cx, cy)


CARPET_DOC = ("Même contrat que `MET_School_Carpet_A` (palier 2, en jeu) : boîte `_Anchor` 11 × 14 × 134 studs, pivot = "
              "repère `Carpet_1` de la butte `MET_School_Ground_A`, bande `*_Belt_Rubber` au même profil (8 studs à plat, "
              "pente de 8 %, replat), repères `Belt_0..3`, `RideStart`, `RideEnd`, `Exit`, `Queue_1..3`, `Lights_1..2` aux "
              "mêmes positions (`SchoolController.CARPET_MARKS`), collisions de la bande et des carters identiques, rubans "
              "`*_RailLight_Light` (allumés par `SchoolController`). Remplacement sans toucher au code des routes.")


# =========================================================================================================== tapis palier 1
def b_carpet_look1(a):
    """Palier 1 : bande sur bordures de blocs, carters en blocs bruns, portique d'entree a socles de pierre et planche
    vierge, tunnel de cadres de blocs a dalles de toit plates en escalier (planche 114, palier 1)."""
    ys = carpet_rows()
    # bordures en blocs (brun sombre) et ruban lumineux (seule touche chaude) sur l'arete interieure
    for sx in (-1, 1):
        x0, x1 = sorted((sx * HW, sx * (HW + 0.6)))
        sweep(a, T_, x0, x1, [(ly(y), h(y) + LIFT - 0.1, h(y) + LIFT + 1.0) for y in ys])
        a.group = "RailLight"
        lx0, lx1 = sorted((sx * (HW + 0.06), sx * (HW + 0.24)))
        sweep(a, "Light", lx0, lx1, [(ly(y), h(y) + LIFT + 1.0, h(y) + LIFT + 1.06) for y in ys])
        a.group = None
    # carters d'entrainement (bas) et de renvoi (haut) : blocs bruns, couvercle clair, tambour carre
    zb, zt = h(BELT_Y0) + LIFT, h(BELT_Y1) + LIFT
    for (y0, y1, z) in ((BELT_Y0, BELT_Y0 + 3.4, zb), (BELT_Y1 - 3.0, BELT_Y1, zt)):
        a.bx(D_, (-HW - 0.7, ly(y0), z - 0.1), (HW + 0.7, ly(y1), z + 1.1))
        a.bx(L_, (-HW - 0.8, ly(y0) - 0.1, z + 1.1), (HW + 0.8, ly(y1) + 0.1, z + 1.35))
        a.bx("Snow", (-HW - 0.7, ly(y0), z + 1.35), (HW + 0.7, ly(y1), z + 1.5), bevel=0.06, smooth=True)
        yc = ly(BELT_Y0) if y0 == BELT_Y0 else ly(BELT_Y1)
        a.bx(ST, (-HW - 0.95, yc - 0.6, z + 0.0), (HW + 0.95, yc + 0.6, z + 1.0))          # tambour en bloc
    # pupitre de commande (bas) : poteau de bloc, tablette, bouton d'arret sombre (pas de couleur vive, DEC-077)
    cx, cy = HW + 3.2, ly(BELT_Y0 + 2.0)
    a.bx(T_, (cx - 0.45, cy - 0.35, zb - 0.25), (cx + 0.45, cy + 0.35, zb + 3.0))
    a.bx(L_, (cx - 0.55, cy - 0.45, zb + 3.0), (cx + 0.55, cy + 0.45, zb + 3.25))
    a.bx(IR, (cx - 0.18, cy + 0.35, zb + 2.3), (cx + 0.18, cy + 0.5, zb + 2.66))
    a.bx("Snow", (cx - 0.5, cy - 0.4, zb + 3.25), (cx + 0.5, cy + 0.4, zb + 3.45), bevel=0.06, smooth=True)
    # barre d'arret au sommet : deux poteaux de bloc et une lisse claire
    yb = ly(BELT_Y1 - 1.0)
    for sx in (-1, 1):
        a.bx(T_, (sx * (HW + 1.0) - 0.25, yb - 0.25, zt - 0.2), (sx * (HW + 1.0) + 0.25, yb + 0.25, zt + 3.2))
    a.bx(L_, (-HW - 1.3, yb - 0.3, zt + 2.7), (HW + 1.3, yb + 0.3, zt + 3.2))
    # tunnel : cadres tous les 10 studs, dalles plates en escalier (degagement de 6 studs au-dessus de la bande)
    frames = [64.0, 54.0, 44.0, 34.0, 24.0, 14.0, 4.0, -6.0]
    PX, PW = 3.4, 0.9
    under = []
    for i in range(len(frames) - 1):
        y_hi = frames[i + 1]                       # bout amont (plus haut) du module
        under.append(belt_top(y_hi) + 6.0)
    for i, y in enumerate(frames):
        adj = [under[j] for j in (i - 1, i) if 0 <= j < len(under)]
        top, low = max(adj), min(adj)
        for sx in (-1, 1):
            a.bx(T_, (sx * PX - PW / 2, ly(y) - PW / 2, h(y) + LIFT - 0.2), (sx * PX + PW / 2, ly(y) + PW / 2, top))
        a.bx(T_, (-PX - PW / 2, ly(y) - 0.4, low - 0.7), (PX + PW / 2, ly(y) + 0.4, low))         # linteau
    for i in range(len(frames) - 1):
        y0, y1 = frames[i], frames[i + 1]
        z = under[i]
        a.bx(L_, (-PX - 0.9, ly(y0) + 0.5, z), (PX + 0.9, ly(y1) - 0.5, z + 0.8))
        a.bx("Snow", (-PX - 0.8, ly(y0) + 0.4, z + 0.8), (PX + 0.8, ly(y1) - 0.4, z + 1.15), bevel=0.1, smooth=True)
        for sx in (-1, 1):                                                                       # lisses basses
            a.beam(L_, (sx * PX, ly(y0) - PW / 2, h(y0) + 2.0), (sx * PX, ly(y1) + PW / 2, h(y1) + 2.0), 0.55, 0.7)
    # portique d'entree : socles de pierre, poteaux de bloc clair, linteau sombre, planche VIERGE (texte : SurfaceGui)
    yp = ly(BELT_Y0 + 5.8)
    for sx in (-1, 1):
        x = sx * 3.45
        a.bx(ST, (x - 1.0, yp - 1.0, 0), (x + 1.0, yp + 1.0, 1.8))
        a.bx("Snow", (x - 0.95, yp - 0.95, 1.8), (x + 0.95, yp + 0.95, 1.92), bevel=0.04, smooth=True)
        a.bx(L_, (x - 0.75, yp - 0.75, 1.8), (x + 0.75, yp + 0.75, 9.6))
        a.bx(L_, (sx * 2.35 - 0.3, ly(BELT_Y0 + 3.6), 0), (sx * 2.35 + 0.3, yp - 1.0, 1.2))        # bordures du couloir
    a.bx(T_, (-4.6, yp - 0.8, 9.6), (4.6, yp + 0.8, 10.6))
    a.bx("Snow", (-4.5, yp - 0.75, 10.6), (4.5, yp + 0.75, 10.85), bevel=0.08, smooth=True)
    a.group = "Sign"
    a.bx("BlockSand", (-3.3, yp + 0.8, 9.05), (3.3, yp + 1.1, 10.85))
    a.group = None
    extra = V.Cols()
    for sx, nm in ((-1, "PortalL"), (1, "PortalR")):
        extra.add(nm, (sx * 3.45 - 1.0, yp - 1.0, 0), (sx * 3.45 + 1.0, yp + 1.0, 9.6))
    extra.add("PortalTop", (-4.6, yp - 0.8, 9.6), (4.6, yp + 0.8, 10.6))
    cols, markers, _ = carpet_contract(a, extra)
    markers["Sign"] = ((0.0, yp + 1.1, 9.95), (0, 1, 0))
    return dict(cols=cols, markers=markers, expect=(11.0, 14.0, 134.0), attrs={"Stage": 1},
                groups_doc=[CARPET_DOC,
                            "Palier 1 (DEC-077) : bordures et carters en blocs bruns, tambours en bloc gris pierre, pupitre "
                            "brun à bouton sombre, **une seule touche chaude** (les rubans `RailLight`). Aucun jaune ni rouge.",
                            "Portique d'entrée sur la file (entre `Queue_1` et `Queue_2`) : socles de pierre, poteaux de "
                            "bloc clair, linteau sombre, planche **vierge** `MET_School_Carpet_A_Look1_Sign_BlockSand` (brun sable) "
                            "(6,6 × 1,8 studs, face −Z Roblox) pour le texte « Tapis débutants » (SurfaceGui, Strings ; "
                            "DEC-050). Repère `Sign`. Passage libre de 5,4 studs entre les poteaux.",
                            "Tunnel : 8 cadres de blocs tous les 10 studs sur la moitié basse, dalles plates en escalier "
                            "(6 studs au-dessus de la bande), neige sur chaque dalle ; **sans collision** (comme les "
                            "arceaux du palier 2), seuls le portique (`PortalL`, `PortalR`, `PortalTop`) en a."])


# =========================================================================================================== tapis palier 3
def b_carpet_look3(a):
    """Palier 3 (planche 114) : portique de bois sur piliers de pierre, toit a pignon enneige et glacons, enseigne vierge,
    lanternes, guirlande lumineuse, tourniquets d'acier ; galerie vitree en berceau sur la moitie basse (arcs de bois,
    soubassement de planches, vitres claires), bordures d'aluminium, carters d'acier."""
    ys = carpet_rows()
    for sx in (-1, 1):
        x0, x1 = sorted((sx * HW, sx * (HW + 0.5)))
        sweep(a, "Steel", x0, x1, [(ly(y), h(y) + LIFT - 0.1, h(y) + LIFT + 1.0) for y in ys])
        a.group = "RailLight"
        lx0, lx1 = sorted((sx * (HW + 0.08), sx * (HW + 0.3)))
        sweep(a, "Light", lx0, lx1, [(ly(y), h(y) + LIFT + 1.0, h(y) + LIFT + 1.08) for y in ys])
        a.group = None
    zb, zt = h(BELT_Y0) + LIFT, h(BELT_Y1) + LIFT
    for (y0, y1, z, yc) in ((BELT_Y0, BELT_Y0 + 3.4, zb, BELT_Y0), (BELT_Y1 - 3.0, BELT_Y1, zt, BELT_Y1)):
        a.bx("Iron", (-HW - 0.7, ly(y0), z - 0.1), (HW + 0.7, ly(y1), z + 1.2), bevel=0.1)
        a.bx("Steel", (-HW - 0.8, ly(y0) - 0.1, z + 1.2), (HW + 0.8, ly(y1) + 0.1, z + 1.35), bevel=0.04)
        a.bx("Snow", (-HW - 0.7, ly(y0), z + 1.35), (HW + 0.7, ly(y1), z + 1.5), bevel=0.06, smooth=True)
        a.cyl("Steel", 0.7, 2 * HW + 1.4, (-HW - 0.7, ly(yc), z + 0.55), rot=(0, R(90), 0), seg=10)
    cx, cy = HW + 3.2, ly(BELT_Y0 + 2.0)
    a.bx("Iron", (cx - 0.45, cy - 0.35, zb - 0.25), (cx + 0.45, cy + 0.35, zb + 3.0), bevel=0.05)
    a.bx("Steel", (cx - 0.55, cy - 0.45, zb + 3.0), (cx + 0.55, cy + 0.45, zb + 3.25))
    a.bx("Snow", (cx - 0.5, cy - 0.4, zb + 3.25), (cx + 0.5, cy + 0.4, zb + 3.45), bevel=0.06, smooth=True)
    a.bx("Light", (cx - 0.15, cy + 0.35, zb + 2.4), (cx + 0.15, cy + 0.45, zb + 2.7))           # voyant de marche
    yb = ly(BELT_Y1 - 1.0)
    for sx in (-1, 1):
        a.cyl("Iron", 0.12, 3.4, (sx * (HW + 1.0), yb, zt - 0.2), seg=6)
    a.beam("Steel", (-HW - 1.0, yb, zt + 2.9), (HW + 1.0, yb, zt + 2.9), 0.22, 0.22)
    # galerie vitree : arcs de bois tous les 8 studs, berceau surbaisse, soubassement de planches, vitres claires
    frames = [64.0, 56.0, 48.0, 40.0, 32.0, 24.0, 16.0, 8.0, 0.0, -8.0]
    RX, RISE, SEG = 3.5, 2.5, 6
    def spring(y):
        return belt_top(y) + 3.6

    def arch_pts(y, grow=0.0):
        zs = spring(y)
        return [Vector(((RX + grow) * math.cos(math.pi * i / SEG), ly(y), zs + (RISE + grow) * math.sin(math.pi * i / SEG)))
                for i in range(SEG + 1)]
    for y in frames:
        for sx in (-1, 1):
            a.bx("WoodLight", (sx * RX - 0.35, ly(y) - 0.35, h(y) + LIFT - 0.2), (sx * RX + 0.35, ly(y) + 0.35, spring(y)))
        pts = arch_pts(y, 0.2)
        for i in range(SEG):
            a.beam("WoodLight", tuple(pts[i]), tuple(pts[i + 1]), 0.5, 0.45)
    for k in range(len(frames) - 1):
        y0, y1 = frames[k], frames[k + 1]
        p0, p1 = arch_pts(y0), arch_pts(y1)
        g0, g1 = arch_pts(y0, 0.12), arch_pts(y1, 0.12)
        for i in range(SEG):                                                             # vitres du berceau
            a.hull("Pane", [tuple(p0[i] + Vector((0, -0.3, 0))), tuple(p0[i + 1] + Vector((0, -0.3, 0))),
                            tuple(p1[i] + Vector((0, 0.3, 0))), tuple(p1[i + 1] + Vector((0, 0.3, 0))),
                            tuple(g0[i] + Vector((0, -0.3, 0))), tuple(g0[i + 1] + Vector((0, -0.3, 0))),
                            tuple(g1[i] + Vector((0, 0.3, 0))), tuple(g1[i + 1] + Vector((0, 0.3, 0)))])
        s0, s1 = arch_pts(y0, 0.5), arch_pts(y1, 0.5)                                       # neige sur le sommet
        mid = SEG // 2
        a.hull("Snow", [tuple(s0[mid - 1] + Vector((0, -0.2, 0))), tuple(s0[mid + 1] + Vector((0, -0.2, 0))),
                        tuple(s1[mid - 1] + Vector((0, 0.2, 0))), tuple(s1[mid + 1] + Vector((0, 0.2, 0))),
                        tuple(s0[mid] + Vector((0, -0.2, 0.35))), tuple(s1[mid] + Vector((0, 0.2, 0.35))),
                        tuple(g0[mid] + Vector((0, -0.2, 0))), tuple(g1[mid] + Vector((0, 0.2, 0)))])
        a.beam("WoodDark", tuple(g0[mid] + Vector((0, 0.35, 0.1))), tuple(g1[mid] + Vector((0, -0.35, 0.1))), 0.35, 0.3)
        for sx in (-1, 1):
            x = sx * RX
            zk0, zk1 = h(y0) + LIFT + 2.4, h(y1) + LIFT + 2.4
            a.beam("WoodDark", (x, ly(y0) - 0.35, (h(y0) + LIFT + zk0) / 2), (x, ly(y1) + 0.35, (h(y1) + LIFT + zk1) / 2),
                   0.25, 2.4)                                                                # soubassement de planches
            a.beam("WoodLight", (x, ly(y0) - 0.35, zk0 + 0.12), (x, ly(y1) + 0.35, zk1 + 0.12), 0.4, 0.24)   # lisse
            a.hull("Pane", [(x - 0.06, ly(y0) - 0.35, zk0 + 0.24), (x + 0.06, ly(y0) - 0.35, zk0 + 0.24),
                            (x - 0.06, ly(y0) - 0.35, spring(y0)), (x + 0.06, ly(y0) - 0.35, spring(y0)),
                            (x - 0.06, ly(y1) + 0.35, zk1 + 0.24), (x + 0.06, ly(y1) + 0.35, zk1 + 0.24),
                            (x - 0.06, ly(y1) + 0.35, spring(y1)), (x + 0.06, ly(y1) + 0.35, spring(y1))])
            if k < 3:                                                                    # guirlande des 3 premiers modules
                V.garland(a, (x * 1.03, ly(y0) - 0.4, spring(y0) - 0.15), (x * 1.03, ly(y1) + 0.4, spring(y1) - 0.15), 3,
                          sag=0.5, group=None, wire=True, bulb=0.22)
    # portique : piliers de pierre, poteaux chanfreines, jambes de force, linteau, toit a pignon enneige, glacons
    yp = ly(BELT_Y0 + 5.8)
    PXp, WT = 3.6, 9.0
    for sx in (-1, 1):
        x = sx * PXp
        a.bx("Stone", (x - 1.1, yp - 1.1, 0), (x + 1.1, yp + 1.1, 3.0), bevel=0.06)
        a.bx("Snow", (x - 1.05, yp - 1.05, 3.0), (x + 1.05, yp + 1.05, 3.15), bevel=0.05, smooth=True)
        a.bx("WoodLight", (x - 0.65, yp - 0.65, 3.0), (x + 0.65, yp + 0.65, WT - 0.6), bevel=0.14)
        a.beam("WoodLight", (x - sx * 0.5, yp + 0.3, WT - 2.4), (x - sx * 2.1, yp + 0.3, WT - 0.6), 0.4, 0.45)
        a.beam("WoodLight", (x - sx * 0.5, yp - 0.3, WT - 2.4), (x - sx * 2.1, yp - 0.3, WT - 0.6), 0.4, 0.45)
        lb = (x, yp + 1.15, 5.4)                                                          # lanternes sur potence
        a.bx("Iron", (x - 0.06, yp + 0.65, 7.05), (x + 0.06, yp + 1.2, 7.17))
        a.bx("Iron", (x - 0.05, yp + 1.1, 6.85), (x + 0.05, yp + 1.2, 7.17))
        V.lantern(a, (lb[0], lb[1], 5.4), s=0.9)
        tx = sx * 1.85                                                                   # tourniquets
        a.bx("Steel", (tx - 0.3, yp + 0.1, 0), (tx + 0.3, yp + 0.9, 2.6), bevel=0.08)
        a.bx("Iron", (tx - 0.32, yp + 0.05, 2.6), (tx + 0.32, yp + 0.95, 2.75))
        for k, ang in enumerate((0, 120, 240)):
            t = R(ang)
            d = Vector((-sx * math.cos(t) * 0.9, 0.0, math.sin(t) * 0.9))
            base = Vector((tx - sx * 0.3, yp + 0.5, 2.0))
            a.beam("Steel", tuple(base), tuple(base + Vector((d.x * 0.8, 0.0, d.z * 0.8 - 0.2))), 0.08, 0.08)
    a.bx("WoodDark", (-PXp - 1.0, yp - 0.75, WT - 0.6), (PXp + 1.0, yp + 0.75, WT))         # linteau
    ridge = K.Asset.gable_roof(a, width=9.4, depth=3.0, wall_top=WT, pitch_deg=33, overhang=0.35, thick=0.4, snow=0.35,
                               ridge_axis="Y", cx=0, cy=yp, roof_key="WoodDark", snow_key="Snow", gable_key="WoodLight")
    V.icicles(a, -4.8, 4.8, yp + 1.85, WT - 0.15, 9, hmax=1.0, seed=2)
    a.group = "Sign"
    a.bx("WoodLight", (-2.9, yp + 1.5, 9.35), (2.9, yp + 1.75, 10.65), bevel=0.04, grain=(1, 0, 0))
    a.group = None
    for sx in (-1, 1):
        a.bx("WoodDark", (sx * 3.0 - 0.12, yp + 1.45, 9.2), (sx * 3.0 + 0.12, yp + 1.8, 10.8))
    a.bx("WoodDark", (-3.12, yp + 1.45, 9.08), (3.12, yp + 1.8, 9.2))
    a.bx("WoodDark", (-3.12, yp + 1.45, 10.65), (3.12, yp + 1.8, 10.8))
    for sx in (-1, 1):                                                                    # planchette suspendue (vierge)
        a.bx("Iron", (sx * 1.7 - 0.04, yp + 0.6, 7.7), (sx * 1.7 + 0.04, yp + 0.68, WT - 0.6))
    a.bx("WoodLight", (-2.2, yp + 0.5, 6.9), (2.2, yp + 0.78, 7.7), bevel=0.03, grain=(1, 0, 0))
    V.garland(a, (-PXp - 0.6, yp + 0.95, WT - 0.4), (PXp + 0.6, yp + 0.95, WT - 0.4), 7, sag=0.9, group=None, wire=True,
              bulb=0.24)
    extra = V.Cols()
    for sx, nm in ((-1, "PortalL"), (1, "PortalR")):
        extra.add(nm, (sx * PXp - 1.1, yp - 1.1, 0), (sx * PXp + 1.1, yp + 1.1, WT - 0.6))
    extra.add("PortalTop", (-PXp - 1.0, yp - 0.75, WT - 0.6), (PXp + 1.0, yp + 0.75, WT))
    cols, markers, _ = carpet_contract(a, extra)
    markers["Sign"] = ((0.0, yp + 1.75, 10.0), (0, 1, 0))
    markers["Lantern_L"] = ((-PXp, yp + 1.15, 5.85), None)
    markers["Lantern_R"] = ((PXp, yp + 1.15, 5.85), None)
    return dict(cols=cols, markers=markers, expect=(11.0, 14.0, 134.0), attrs={"Stage": 1}, transp={"Pane": 0.45},
                groups_doc=[CARPET_DOC,
                            "Palier 3 (planche 114) : portique de bois sur piliers de pierre (textures PBR déjà envoyées "
                            "`rough_wood`, `wood_plank_wall`, `rustic_stone_wall_02` : **aucune nouvelle image**), toit à "
                            "pignon enneigé et glaçons, deux lanternes (repères `Lantern_L`, `Lantern_R`), guirlande "
                            "lumineuse sous le linteau et le long des 3 premiers modules (ampoules dans `_Light`), "
                            "tourniquets d'acier de part et d'autre du couloir (décor, sans collision, passage de 3 studs).",
                            "Enseigne **vierge** `MET_School_Carpet_A_Look3_Sign_WoodLight` (5,8 × 1,3 studs, face −Z "
                            "Roblox, SurfaceAppearance `rough_wood`) : texte « Tapis débutants » posé par le jeu (DEC-050), "
                            "repère `Sign`. Planchette suspendue sous le linteau : vierge, non nommée (décor).",
                            "Galerie vitrée en berceau sur 72 studs (10 arcs de bois tous les 8 studs, 5,9 studs de "
                            "dégagement au-dessus de la bande), soubassement de planches, vitres claires `_Pane` "
                            "(transparence 0,45 par la finition), neige sur le faîte ; **sans collision**."])


# =========================================================================================================== canon palier 1
def oct_prism(a, key, start, d, r, L, twist=R(22.5)):
    """Prisme octogonal d'axe d (unitaire) a partir de start, longueur L, rayon aux sommets r (plat en haut)."""
    d = Vector(d).normalized()
    th = math.atan2(-d.y, d.z)                       # rotation autour de X qui amene +Z sur d (d.x = 0)
    rot = (Matrix.Rotation(th, 3, "X") @ Matrix.Rotation(twist, 3, "Z")).to_euler("XYZ")
    a.cyl(key, r, L, tuple(start), rot=tuple(rot), seg=8, smooth=False)


def oct_ring(a, key, start, d, r_out, r_in, L, twist=R(22.5)):
    """Anneau octogonal (buse) d'axe d, de start a start + d*L."""
    d = Vector(d).normalized()
    M = Matrix.Rotation(math.atan2(-d.y, d.z), 3, "X")
    verts = []
    for t in (0.0, L):
        for rr in (r_out, r_in):
            for i in range(8):
                ang = twist + 2 * math.pi * i / 8
                verts.append(tuple(Vector(start) + M @ Vector((rr * math.cos(ang), rr * math.sin(ang), t))))
    lo_o, lo_i, hi_o, hi_i = 0, 8, 16, 24
    faces = []
    for i in range(8):
        j = (i + 1) % 8
        faces += [(lo_o + i, lo_o + j, hi_o + j, hi_o + i), (lo_i + j, lo_i + i, hi_i + i, hi_i + j),
                  (hi_o + i, hi_o + j, hi_i + j, hi_i + i), (lo_o + j, lo_o + i, lo_i + i, lo_i + j)]
    a.faces(key, verts, faces)


def b_cannon_look1(a):
    """Canon a neige palier 1 (planche 111, formes du palier 1, couleurs bois DEC-077) : socle de pierre, tour de blocs a
    piliers d'angle, chapeau, plateau tournant, fourche, fut octogonal a deux bandes, buse grise, helice, gyrophare chaud."""
    D = 4.9                                                             # dessus du chapeau = plateau tournant
    a.bx(ST, (-2.8, -2.8, 0), (2.8, 2.8, 0.7))                          # socle
    a.bx("Snow", (-2.7, -2.7, 0.7), (2.7, 2.7, 0.82), bevel=0.05, smooth=True)
    a.bx(D_, (-1.6, -1.6, 0.7), (1.6, 1.6, 4.3))                        # tour
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.bx(L_, (sx * 1.6 - 0.4, sy * 1.6 - 0.4, 0.7), (sx * 1.6 + 0.4, sy * 1.6 + 0.4, 4.3))   # piliers d'angle
    a.bx("BlockSand", (-2.3, -2.3, 4.3), (2.3, 2.3, D))                  # chapeau
    for sx, sy, w, dd in ((0, 1, 4.4, 0.85), (0, -1, 4.4, 0.85), (1, 0, 0.85, 2.7), (-1, 0, 0.85, 2.7)):
        cx, cy = sx * 1.78, sy * 1.78
        a.bx("Snow", (cx - w / 2, cy - dd / 2, D), (cx + w / 2, cy + dd / 2, D + 0.14), bevel=0.05, smooth=True)
    # arrivee d'eau et d'air : tuyau de bloc sombre vers l'arriere, boitier de vannes sur le flanc +X
    a.beam(IR, (0.8, -2.0, 1.3), (0.8, -2.6, 0.55), 0.5, 0.5)
    a.beam(IR, (0.8, -2.6, 0.55), (1.7, -3.55, 0.3), 0.45, 0.45)
    a.bx(IR, (1.95, -0.6, 1.0), (2.45, 0.6, 2.4))
    a.bx(IR, (2.0, -0.45, 2.4), (2.4, 0.45, 2.55))
    # tete orientable (groupe Head) : tourne autour de l'axe vertical de HeadPivot
    p = R(15)
    d = Vector((0, math.cos(p), math.sin(p)))
    up = Vector((0, -math.sin(p), math.cos(p)))
    A = Vector((0, 0.3, 7.3))                                           # axe du fut (tourillons)
    a.group = "Head"
    a.bx(D_, (-1.3, -1.3, D), (1.3, 1.3, D + 0.5))                       # plateau tournant
    a.bx(D_, (-2.05, -0.8, D + 0.5), (2.05, 0.8, D + 1.1))               # traverse de la fourche
    for sx in (-1, 1):
        a.bx(D_, (sx * 1.8 - 0.25, -0.6, D + 1.1), (sx * 1.8 + 0.25, 0.6, A.z + 0.5))   # bras
        a.bx(ST, (sx * 1.8 - 0.32, -0.32, A.z - 0.32), (sx * 1.8 + 0.32, 0.32, A.z + 0.32))   # tourillon
    L0, L1 = -1.8, 2.6
    oct_prism(a, L_, A + d * L0, d, 1.35, L1 - L0)                       # fut
    for t in (-0.9, 1.4):
        oct_prism(a, D_, A + d * t, d, 1.47, 0.4)                        # bandes
    oct_prism(a, D_, A + d * (L0 - 0.3), d, 1.0, 0.3)                    # culasse
    oct_ring(a, ST, A + d * L1, d, 1.58, 1.05, 0.5)                      # buse
    oct_prism(a, D_, A + d * (L1 - 0.02), d, 1.08, 0.06)                 # fond sombre de la buse
    bpos = A + d * (L0 + 0.7) + up * 1.25
    a.bx(ST, tuple(bpos - Vector((0.3, 0.3, 0.0))), tuple(bpos + Vector((0.3, 0.3, 0.2))), rot=(-p, 0, 0))
    a.box("Light", (0.42, 0.42, 0.42), tuple(bpos + up * 0.4), rot=(-p, 0, 0))   # gyrophare (seule touche chaude)
    a.group = "Fan"
    hub = A + d * (L1 + 0.15)
    oct_prism(a, ST, hub, d, 0.32, 0.18)
    for k in range(4):
        ang = R(90 * k + 45)
        side = Vector((math.cos(ang), 0, 0)) + up * math.sin(ang)
        c = hub + d * 0.09 + side * 0.55
        rotm = Matrix((side.normalized(), d, side.normalized().cross(d))).transposed()
        a.box(ST, (0.9, 0.08, 0.32), tuple(c), rot=tuple(rotm.to_euler("XYZ")))
    a.group = None
    S.center_box(a)
    cols = V.Cols()
    cols.add("Tower", (-2.3, -2.3, 0), (2.3, 2.3, D))
    cols.add("Head", (-2.1, -2.3, D), (2.1, 3.6, 9.4))
    markers = {
        "HeadPivot": ((0, 0, D), (0, 1, 0)),
        "Nozzle": (tuple(A + d * (L1 + 0.5 + 0.8)), tuple(d)),
        "FanAxis": (tuple(hub), tuple(d)),
        "Beacon": (tuple(bpos + up * 0.4), None),
    }
    return dict(cols=cols, markers=markers,
                groups_doc=["Même contrat que `MET_Tree_SnowCannon` (version 2, `Config/SkillVisuals`) : tête orientable "
                            "= groupe `Head` (`_Head_*`), à tourner autour de l'axe vertical de `HeadPivot` (centre du "
                            "plateau tournant) ; hélice = groupe `Fan` (`_Fan_BlockStone`), à faire tourner autour de "
                            "`FanAxis` (LookVector) et avec la tête ; `Nozzle` : sortie du nuage de neige (ParticleEmitter "
                            "vers l'avant, 15° vers le haut). Le nuage « en cubes » de la planche est un effet du jeu "
                            "(particules carrées), pas un maillage.",
                            "Palier 1 (DEC-077) : socle de pierre, tour brun foncé à piliers d'angle clairs, chapeau sable, "
                            "fût octogonal brun clair à bandes sombres, buse grise ; **aucun jaune, bleu ni rouge** (la "
                            "planche 111 ne sert que pour les formes). Une seule touche chaude : le gyrophare "
                            "`_Head_Light` (repère `Beacon`, clignotement possible côté jeu ; respecter « réduire les "
                            "mouvements »)."])


# =========================================================================================================== location palier 1
def b_rental_look1(a):
    """Location de skis palier 1 (planche 31 niveau 1 + planche 64b « Stand ») : cabane de blocs bruns sur socle de pierre,
    pignon en facade, grand comptoir ouvert a gauche (etageres de chaussures et casques en blocs), porte a droite, enseigne
    vierge sur le pignon, lanterne (seule touche chaude), skis de bois appuyes, chevalet vierge."""
    X0, X1, Y0, Y1, FL, WT = -7.0, 7.0, -4.5, 4.5, 0.6, 8.3
    a.bx(ST, (X0 - 0.15, Y0 - 0.15, 0), (X1 + 0.15, Y1 + 0.15, FL))                      # socle de pierre
    # murs : dos et cotes pleins, facade percee (comptoir x -6,0..0,5 / z 3,2..7,0 ; porte x 2,4..5,2 / z FL..7,4)
    a.bx(D_, (X0, Y0, FL), (X1, Y0 + 0.6, WT))
    for x in (X0, X1 - 0.6):
        a.bx(D_, (x, Y0 + 0.6, FL), (x + 0.6, Y1, WT))
    yf0 = Y1 - 0.6
    a.bx(D_, (X0 + 0.6, yf0, FL), (-6.0, Y1, WT))
    a.bx(D_, (-6.0, yf0, FL), (0.5, Y1, 3.2))
    a.bx(D_, (-6.0, yf0, 7.0), (0.5, Y1, WT))
    a.bx(D_, (0.5, yf0, FL), (2.4, Y1, WT))
    a.bx(D_, (2.4, yf0, 7.4), (5.2, Y1, WT))
    a.bx(D_, (5.2, yf0, FL), (X1 - 0.6, Y1, WT))
    a.bx(T_, (X0 + 0.6, Y0 + 0.6, FL), (X1 - 0.6, Y1 - 0.6, FL + 0.1))                  # plancher
    # poteaux d'angle et sabliere
    for x in (X0, X1):
        for y in (Y0, Y1):
            a.bx(T_, (x - 0.5, y - 0.5, FL), (x + 0.5, y + 0.5, WT))
    a.bx(T_, (X0 - 0.5, Y1 - 0.1, WT - 0.7), (X1 + 0.5, Y1 + 0.5, WT))
    a.bx(T_, (X0 - 0.5, Y0 - 0.5, WT - 0.7), (X1 + 0.5, Y0 + 0.1, WT))
    # comptoir du stand : plateau sable, devanture claire en saillie, encadrement (emplacement 2)
    a.bx(L_, (-6.0, Y1, FL), (0.5, Y1 + 0.7, 3.0))
    a.bx("BlockSand", (-6.25, Y1 - 0.9, 3.0), (0.75, Y1 + 1.0, 3.4))
    for (x0, x1, z0, z1) in ((-6.35, -6.0, 3.4, 7.35), (0.5, 0.85, 3.4, 7.35), (-6.35, 0.85, 7.0, 7.35)):
        a.bx("Secondary", (x0, Y1 - 0.05, z0), (x1, Y1 + 0.25, z1))
    # interieur vu par le comptoir : deux etageres, chaussures et casques en blocs
    for z in (4.4, 5.9):
        a.bx(L_, (-6.3, Y0 + 0.6, z), (0.2, Y0 + 1.5, z + 0.25))
        for i in range(5):
            x = -5.6 + i * 1.3
            if z < 5:
                a.bx(ST, (x - 0.35, Y0 + 0.75, z + 0.25), (x + 0.35, Y0 + 1.35, z + 0.85))
            else:
                a.bx(T_, (x - 0.4, Y0 + 0.7, z + 0.25), (x + 0.4, Y0 + 1.4, z + 0.95))
    a.bx(T_, (-6.3, Y0 + 2.4, FL), (0.2, Y0 + 3.4, 2.8))                                  # etabli de fartage
    # porte (emplacement 1), encadrement (emplacement 2), poignee, marche de pierre
    a.bx("Primary", (2.4, Y1 - 0.45, FL), (5.2, Y1 - 0.2, 7.4))
    for (x0, x1, z0, z1) in ((2.05, 2.4, FL, 7.75), (5.2, 5.55, FL, 7.75), (2.05, 5.55, 7.4, 7.75)):
        a.bx("Secondary", (x0, Y1 - 0.05, z0), (x1, Y1 + 0.25, z1))
    a.bx(IR, (4.55, Y1 - 0.2, 3.7), (4.8, Y1 + 0.05, 4.3))
    a.bx(ST, (2.0, Y1, 0), (5.6, Y1 + 1.0, 0.35))
    # toit a deux pans enneige, pignon en facade ; planches de rive (emplacement 3)
    pitch, ov = 28.0, 0.9
    K.Asset.gable_roof(a, width=X1 - X0, depth=Y1 - Y0, wall_top=WT, pitch_deg=pitch, overhang=ov, thick=0.5, snow=0.45,
                       ridge_axis="Y", cx=0, cy=0, roof_key=L_, snow_key="Snow", gable_key=D_)
    tp = math.tan(R(pitch))
    ridge = WT + tp * (X1 - X0) / 2
    for yy in (Y1 + ov + 0.05, Y0 - ov - 0.05):
        for s in (-1, 1):
            p0 = (s * ((X1 - X0) / 2 + ov), yy, WT - tp * ov + 0.15)
            p1 = (0.0, yy, ridge + 0.15)
            a.beam("Accent", p0, p1, 0.3, 0.6)
    # enseigne VIERGE sur le pignon (texte « Location » pose par le jeu, DEC-050)
    a.group = "Sign"
    a.bx("BlockSand", (-3.0, Y1, 8.65), (3.0, Y1 + 0.35, 10.15))
    a.group = None
    # lanterne (seule touche chaude) a droite de la porte
    lx, lyy, lz = 6.15, Y1 + 0.5, 6.1
    a.bx(IR, (lx - 0.08, Y1, lz + 0.9), (lx + 0.08, lyy + 0.1, lz + 1.05))
    a.bx(IR, (lx - 0.3, lyy - 0.3, lz + 0.75), (lx + 0.3, lyy + 0.3, lz + 0.9))
    a.bx("Light", (lx - 0.22, lyy - 0.22, lz), (lx + 0.22, lyy + 0.22, lz + 0.75))
    a.bx(IR, (lx - 0.26, lyy - 0.26, lz - 0.1), (lx + 0.26, lyy + 0.26, lz))
    # skis de bois appuyes contre le mur +X, batons sombres
    for i, y in enumerate((0.6, 1.5, 2.4)):
        key = "BlockSand" if i % 2 == 0 else L_
        for dy in (-0.2, 0.2):
            c = Vector((X1 + 0.5 + 0.55, y + dy, 2.7))
            a.box(key, (0.12, 0.32, 5.4), tuple(c), rot=(0, R(-12), 0))
    for dy in (-0.15, 0.15):
        a.box(IR, (0.12, 0.12, 4.6), (X1 + 0.5 + 0.45, -0.6 + dy, 2.3), rot=(0, R(-10), 0))
    # chevalet vierge devant la facade (tableau sombre, rien d'ecrit)
    cxs, cys = 1.4, Y1 + 1.6
    for s in (-1, 1):
        a.box(T_, (1.3, 0.12, 3.0), (cxs, cys + s * 0.3, 1.45), rot=(R(s * 11), 0, 0))
        a.box(IR, (1.05, 0.06, 1.6), (cxs, cys + s * 0.36, 1.85), rot=(R(s * 11), 0, 0))
    # congeres au pied des murs
    for c, sz in (((X0 + 0.4, Y1 + 0.6, 0), (1.3, 0.9, 0.55)), ((X1 - 0.3, Y0 - 0.6, 0), (1.5, 1.0, 0.6)),
                  ((X0 - 0.6, Y0 + 1.0, 0), (1.0, 1.6, 0.5))):
        V.drift(a, c, sz, key="Snow", sub=1)
    # miroir en X : vue de face (depuis -Z Roblox), la porte est a DROITE comme sur la planche 31 et la V3
    for b in a.bms.values():
        for v in b.verts:
            v.co.x = -v.co.x
    S.center_box(a)
    cols = V.Cols()
    cols.add("Body", (X0 - 0.5, Y0 - 0.5, 0), (X1 + 0.5, Y1 + 0.1, WT))
    cols.add("Counter", (-0.75, Y1, 0), (6.25, Y1 + 1.0, 3.4))
    markers = {
        "Sign": ((0.0, Y1 + 0.35, 9.4), (0, 1, 0)),
        "Door": ((-3.8, Y1 + 1.6, 0.0), (0, 1, 0)),
        "Customer": ((2.75, Y1 + 2.2, 0.0), (0, -1, 0)),
        "Staff": ((2.75, Y1 - 2.2, FL + 0.1), (0, 1, 0)),
        "Lamp": ((-lx, lyy, lz + 0.37), None),
    }
    return dict(cols=cols, markers=markers,
                groups_doc=["Version palier 1 « blocs couleur bois » (DEC-077) de la location, niveau 1 : même emprise "
                            "que `MET_Building_Rental_L1_V3` (20 × 14 studs de `Config/Buildings.Rental`), pivot au sol au "
                            "centre, façade −Z Roblox. Formes de la planche 31 (cabane à pignon en façade) et du « Stand » de "
                            "la planche 64b (grand comptoir ouvert, étagères de matériel). Aucune couleur vive.",
                            "Enseigne **vierge** `MET_Building_Rental_L1_Look1_Sign_BlockSand` (6,0 × 1,5 studs) sur le "
                            "pignon : à ajouter à `signs` de `Config/Buildings.Rental` (texte « Location », DEC-050). "
                            "Repère `Sign`.",
                            "Recoloration (`Customization.Recolorable.Rental`, `CustomizeRules.SlotOfName`) : `_Primary` = "
                            "porte, `_Secondary` = encadrements du comptoir et de la porte, `_Accent` = planches de rive ; "
                            "bruns du palier 1 par défaut, SmoothPlastic (aucune texture qui masquerait la couleur).",
                            "Repères : `Customer` (client au comptoir, face au bâtiment), `Staff` (loueur derrière le "
                            "comptoir, face aux clients), `Door`, `Lamp` (PointLight chaude la nuit si le jeu l'allume ; "
                            "seule touche chaude). Collisions : `Body` (murs) et `Counter` (comptoir) ; skis, chevalet et "
                            "lanterne sans collision."])


# =========================================================================================================== teleski palier 1
TB_CABLE, TB_OFF = 12.3, 2.5     # TrackModels : appui du cable aux pylones = sol + CABLE_HEIGHT (12) + 0,3 ; CABLE_OFFSET


def b_tbar_pylon_look1(a):
    """Pylone du teleski, palier 1 (planche 66) : semelle de pierre, mat de bois en bloc, matelas de protection sable,
    echelle, traverse sombre, deux balanciers de 2 galets ; le cable (+-2,5) passe sur les galets a 12,3 studs."""
    a.bx(ST, (-1.3, -1.3, 0), (1.3, 1.3, 0.8))
    a.bx("Snow", (-1.25, -1.25, 0.8), (1.25, 1.25, 0.92), bevel=0.04, smooth=True)
    a.bx(T_, (-0.6, -0.6, 0.8), (0.6, 0.6, 11.2))
    a.bx("BlockSand", (-0.85, -0.85, 0.8), (0.85, 0.85, 3.6))                     # matelas de protection (sans rouge)
    for z in [4.4 + 0.9 * i for i in range(7)]:                                   # echelle cote aval (+Y)
        a.bx(IR, (-0.35, 0.6, z), (0.35, 0.78, z + 0.12))
    for sx in (-1, 1):
        a.bx(IR, (sx * 0.4 - 0.06, 0.6, 4.2), (sx * 0.4 + 0.06, 0.82, 10.6))
    a.bx(D_, (-3.3, -0.45, 10.6), (3.3, 0.45, 11.3))                              # traverse
    a.bx("Snow", (-3.2, -0.4, 11.3), (3.2, 0.4, 11.42), bevel=0.04, smooth=True)
    for sx in (-1, 1):
        x = sx * TB_OFF
        a.bx(IR, (x - 0.3, -1.4, 11.3), (x + 0.3, 1.4, 11.55))                    # balancier
        for y in (-0.9, 0.9):
            a.cyl(ST, 0.35, 0.36, (x - 0.18, y, TB_CABLE - 0.125 - 0.35), rot=(0, R(90), 0), seg=8, smooth=False)
    S.center_box(a)
    cols = V.Cols()
    cols.add("Mast", (-0.85, -0.85, 0), (0.85, 0.85, 11.3))
    cols.add("Footing", (-1.3, -1.3, 0), (1.3, 1.3, 0.8))
    markers = {"CableUp": ((-TB_OFF, 0, TB_CABLE), (0, 1, 0)), "CableDown": ((TB_OFF, 0, TB_CABLE), (0, 1, 0))}
    return dict(cols=cols, markers=markers, attrs={"CableHeight": TB_CABLE},
                groups_doc=["Remplace le pylône greybox du téléski avant la grande réparation (`TrackModels.CreateLift`, "
                            "branche `not useKit` : `Pylon_n` 1,2 × 13 × 1,2 et `Crossbar_n`). Pivot = pied du pylône "
                            "(`stationCFrame(pylon, ground, 0)`, −Z Roblox vers l'amont). Câbles du code à ±2,5 studs, "
                            "posés sur les galets à **12,3 studs** (`supports.y = ground + CABLE_HEIGHT + 0,3`) ; attribut "
                            "`CableHeight` = 12,3 (même convention que le kit du télésiège, `kitCableHeight`).",
                            "Palier 1 (DEC-077) : mât de bois en bloc, matelas de protection **sable** au lieu du rouge de "
                            "la planche 66, échelle côté aval, traverse brun foncé enneigée, balanciers sombres à galets "
                            "gris. Aucune touche chaude (objet de ligne, répété)."])


def b_tbar_hanger_look1(a):
    """Perche du teleski, palier 1 : pince de blocs, tige, boitier de ressort sable, barre (assiette en T) de bois sombre.
    Pivot = bas de la barre ; pince a 5,15 studs (le code pend la perche 5 studs sous le cable)."""
    a.bx(D_, (-0.9, -0.15, 0), (0.9, 0.15, 0.3))                                   # barre
    a.bx(D_, (-0.12, -0.12, 0.3), (0.12, 0.12, 3.4))                               # tige
    a.bx("BlockSand", (-0.25, -0.25, 3.4), (0.25, 0.25, 4.8))                      # boitier du ressort
    a.bx(IR, (-0.08, -0.08, 4.8), (0.08, 0.08, 5.0))
    a.bx(IR, (-0.22, -0.3, 5.0), (0.22, 0.3, 5.4))                                  # pince
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"Cable": ((0, 0, 5.15), None), "Bar": ((0, 0, 0.15), (0, 1, 0))},
                groups_doc=["Remplace les pièces greybox `Hanger` (0,2 × 5 × 0,2) et `Bar` (1,8 × 0,25 × 0,25) du téléski "
                            "avant la grande réparation. Pivot = **bas de la barre** : poser à `head − (0 ; 5,15 ; 0)` "
                            "(repère `Cable` = point du câble), barre en travers de la ligne (X Roblox). Sans collision, "
                            "comme aujourd'hui ; 1 perche tous les 24 studs : 3 MeshParts et ≈ 70 triangles seulement."])


# =========================================================================================================== planches
def butte(coll):
    """Butte de rendu (profil de MET_School_Ground_A sous le tapis), studs -> metres, rendu seulement."""
    me = bpy.data.meshes.new("RenderButte")
    ys = sorted({y for y in range(-75, 76, 2)} | {58, -50, -63}, reverse=True)
    verts, faces = [], []
    for y in ys:
        z = h(y) + LIFT
        for x in (-12.0, 12.0):
            verts.append((x * V.U, ly(y) * V.U, z * V.U))
    for i in range(len(ys) - 1):
        faces.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
    me.from_pydata(verts, [], faces)
    me.materials.append(V.simple_mat("M_Butte", "EEF3FA", 0.9))
    ob = bpy.data.objects.new("RenderButte", me)
    coll.objects.link(ob)
    return ob


def render_sheet(sc, built, mdir):
    S._TXT_MAT.clear()
    for b in built:
        S.preview_materials(root, b["objs"], extra_alpha={"Pane": 0.45})
    coll = bpy.data.collections.new("Sheet")
    sc.collection.children.link(coll)
    ref = V.person(coll, 0.0, 0.0)
    outs = []
    res = (800, 560)
    for b in built:
        spec = b["spec"]
        if RENDER_ONLY and spec["file"] not in RENDER_ONLY:
            continue
        extra = []
        if spec.get("carpet"):
            extra.append(butte(coll))
        tiles = []
        for (txt, fmn, fmx, direction, zoom, pxy) in spec["views"]:
            for bb in built:
                for o in bb["objs"]:
                    o.hide_render = (bb is not b) or o.name.endswith("_Anchor")
            for o in ref:
                o.location = (pxy[0] * V.U, pxy[1] * V.U, pxy[2] * V.U)
            for ob in [o for o in sc.objects if o.type == "CAMERA" or o.name.startswith("Label")]:
                bpy.data.objects.remove(ob)
            S._scene_ready(sc, res, 32)
            cam = K.frame_camera(sc, Vector(fmn) * V.U, Vector(fmx) * V.U, direction=direction, lens=45, margin=1.0,
                                 aspect=res[0] / res[1])
            c = (Vector(fmn) + Vector(fmx)) * V.U / 2
            cam.location = c + (cam.location - c) / zoom
            S.label(sc, f"{spec['short']} : {txt}", res[0] / res[1])
            p = os.path.join(mdir, f"p1b_tmp_{spec['file']}_{len(tiles)}.png")
            K.render_to(sc, p)
            tiles.append(p)
        rel = f"docs/reports/img/import-palier1-bois-{spec['file'].replace('_', '-')}-{V.TODAY}.png"
        W_, H_ = S.save_grid(tiles, 2, os.path.join(root, rel))
        print(f"SHEET {rel} {W_}x{H_}", flush=True)
        outs.append(rel)
        for o in extra:
            bpy.data.objects.remove(o)
    for o in ref:
        bpy.data.objects.remove(o)
    for ob in [o for o in sc.objects if o.name.startswith("Label")]:
        bpy.data.objects.remove(ob)
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    if RENDER_ONLY:
        outs = [f"docs/reports/img/import-palier1-bois-{s['file'].replace('_', '-')}-{V.TODAY}.png" for s in SPECS]
    return outs


# =========================================================================================================== lot
SPECS = [
    dict(name="MET_School_Carpet_A_Look1", folder="School", builder=b_carpet_look1, budget=2500,
         file="carpet_look1", short="Tapis roulant, palier 1", carpet=True,
         views=[("entrée (3/4 avant)", (-6, 30, 0), (6, 67, 12), (0.9, 1.25, 0.6), 1.35, (-5.0, ly(BELT_Y0 + 7.8), LIFT)),
                ("toute la longueur", (-6, -67, 0), (6, 67, 14), (1.4, 0.35, 0.5), 1.0, (-5.0, ly(BELT_Y0 + 7.8), LIFT)),
                ("haut du tapis (3/4 arrière)", (-6, -67, 0), (6, -30, 14), (0.9, -1.25, 0.6), 1.3,
                 (-5.0, ly(BELT_Y1 - 2.0), HTOP + LIFT)),
                ("face (−Z Roblox)", (-6, 50, 0), (6, 67, 12), (0.0, 1.0, 0.18), 1.2, (-5.5, ly(BELT_Y0 + 7.8), LIFT))]),
    dict(name="MET_Equip_SnowCannon_A_Look1", folder="Equipment", builder=b_cannon_look1, budget=1200,
         file="snow_cannon_look1", short="Canon à neige, palier 1",
         views=[("3/4 avant", (-4, -4, 0), (6.5, 4, 9.5), (0.9, 1.2, 0.55), 1.1, (5.2, 0.0, 0.0)),
                ("3/4 arrière", (-4, -4, 0), (6.5, 4, 9.5), (-1.0, -1.1, 0.5), 1.1, (5.2, 0.0, 0.0)),
                ("profil (+X)", (-4, -4, 0), (6.5, 4, 9.5), (1.0, 0.0, 0.12), 1.05, (0.0, -6.0, 0.0)),
                ("face (−Z Roblox)", (-4, -4, 0), (6.5, 4, 9.5), (0.0, 1.0, 0.2), 1.1, (5.2, 0.0, 0.0))]),
    dict(name="MET_Building_Rental_L1_Look1", folder="Buildings", builder=b_rental_look1, budget=4000,
         file="rental_l1_look1", short="Location de skis, palier 1",
         views=[("3/4 avant", (-9, -6, 0), (8.5, 7, 13.5), (-0.8, 1.3, 0.5), 1.1, (2.75, 7.0, 0.0)),
                ("3/4 arrière", (-9, -6, 0), (8.5, 7, 13.5), (0.9, -1.2, 0.55), 1.1, (9.5, 0.0, 0.0)),
                ("face (−Z Roblox)", (-9, -6, 0), (8.5, 7, 13.5), (0.0, 1.0, 0.15), 1.1, (2.75, 7.0, 0.0)),
                ("comptoir (vue rapprochée)", (-1.5, 2, 0), (7, 7, 8), (-0.35, 1.2, 0.3), 1.0, (2.75, 7.0, 0.0))]),
    dict(name="MET_School_Carpet_A_Look3", folder="School", builder=b_carpet_look3, budget=6000,
         file="carpet_look3", short="Tapis roulant, palier 3", carpet=True,
         views=[("entrée (3/4 avant)", (-6, 30, 0), (6, 67, 13), (0.9, 1.25, 0.6), 1.35, (-5.0, ly(BELT_Y0 + 7.8), LIFT)),
                ("toute la longueur", (-6, -67, 0), (6, 67, 14), (1.4, 0.35, 0.5), 1.0, (-5.0, ly(BELT_Y0 + 7.8), LIFT)),
                ("galerie (3/4 arrière)", (-6, -20, 0), (6, 20, 14), (-0.9, -1.25, 0.7), 1.2,
                 (-5.5, 0.0, h(OY) + LIFT)),
                ("face (−Z Roblox)", (-6, 50, 0), (6, 67, 13), (0.0, 1.0, 0.18), 1.2, (-5.5, ly(BELT_Y0 + 7.8), LIFT))]),
    dict(name="MET_Lift_Pylon_A_Look1", folder="Lift", builder=b_tbar_pylon_look1, budget=800,
         file="tbar_pylon_look1", short="Pylône du téléski, palier 1",
         views=[("3/4 aval", (-3.5, -1.5, 0), (5, 1.5, 12.8), (0.8, 1.2, 0.45), 1.05, (3.6, 0.0, 0.0)),
                ("face (−Z Roblox)", (-3.5, -1.5, 0), (5, 1.5, 12.8), (0.0, 1.0, 0.15), 1.05, (3.6, 0.0, 0.0))]),
    dict(name="MET_Lift_TBarHanger_A_Look1", folder="Lift", builder=b_tbar_hanger_look1, budget=200,
         file="tbar_hanger_look1", short="Perche du téléski, palier 1",
         views=[("3/4", (-1.0, -0.5, 0), (3.2, 0.5, 5.4), (0.8, 1.2, 0.35), 1.0, (2.2, 0.0, 0.0)),
                ("face (−Z Roblox)", (-1.0, -0.5, 0), (3.2, 0.5, 5.4), (0.0, 1.0, 0.1), 1.0, (2.2, 0.0, 0.0))]),
]

INTRO = [
    "Commande : Studio Director, 2026-12-10 (lot Art suivant, agent Art permanent DEC-088) : modèles des paliers visuels "
    "qui manquaient pour la V1 du 26/12. Palier 1 « blocs couleur bois » (DEC-077, planche 112 = modèle du palier 1) : clés "
    "`Block*` (SmoothPlastic, bruns unis, gris pierre), neige, **une seule touche chaude par objet**, jamais de couleur vive "
    "(les planches 111 et 114 ne servent que pour les formes) ; aucun texte ni marque modélisé (DEC-050).",
    "",
    "**Contrats lus dans le code avant de modéliser** :",
    "- Tapis : `Config/V1Look` (`ground.carpet = School/MET_School_Carpet_A`, repère `Carpet_1`), `SchoolController."
    "CARPET_MARKS` (positions des repères), `V1Service` (pose au repère). Le tapis n'a **pas de versions** dans le code "
    "aujourd'hui (pas de `lookAssets`, pas de cible `Look`) : les versions 1 et 3 sont prêtes à brancher (voir « Branchement "
    "proposé »).",
    "- Canon à neige : seul `Tree/MET_Tree_SnowCannon` (bois, ≈ palier 2) est cité (`Config/SkillVisuals`, enveloppe "
    "7,26 × 9,41 × 7,49) ; `MET_Equip_SnowCannon_A` (P2, ≈ palier 3) n'est branché nulle part.",
    "- Location : `Config/Buildings.Rental` (emprise 20 × 14, `assets` = `_L1_V3` puis `_L1`, `levelAssets[2]` = `_L2_V2`, "
    "`signs`, recoloration `Customization.Recolorable.Rental`). La location n'a **pas de versions** (`LookRules.TargetOfKind` "
    "renvoie nil, « ex. la location »).",
]

BRANCH = [
    "Aucun fichier de `src/` n'est modifié. Propositions pour le **lead-luau-developer**, après l'import :",
    "1. **Tapis** : `V1Look` pose un seul modèle (`ground.carpet`). Pour les paliers, soit une liste par version "
    "(`carpetLooks = { [1] = \"School/MET_School_Carpet_A_Look1\", [2] = \"School/MET_School_Carpet_A\", [3] = "
    "\"School/MET_School_Carpet_A_Look3\" }`) choisie par une cible `Look` « Carpet » (prix : game-economy-designer), soit "
    "le palier 1 en modèle de départ. Même pivot, mêmes repères, mêmes collisions : `SchoolController` n'a rien à changer.",
    "2. **Canon à neige** : versions par le nommage habituel (3 = `Equipment/MET_Equip_SnowCannon_A`, 2 = "
    "`Tree/MET_Tree_SnowCannon`, 1 = `Equipment/MET_Equip_SnowCannon_A_Look1`). Même enveloppe (≈ 5,6 × 9,5 × 7,5 contre "
    "7,26 × 9,41 × 7,49), mêmes repères `HeadPivot`, `Nozzle`, `FanAxis`, mêmes groupes `Head` et `Fan` : il peut "
    "remplacer `Tree/MET_Tree_SnowCannon` dans `SkillVisuals` aux premiers rangs (taille de `SkillVisuals` à ajuster : "
    "`Vector3.new(5.6, 9.51, 7.47)`), ou servir de canon posé au palier 1 si une cible `Look` « SnowCannon » est créée.",
    "3. **Location** : la location garde un modèle par **niveau** (pas de versions). Deux choix, à trancher par le Studio "
    "Director avec le créateur : (a) `MET_Building_Rental_L1_Look1` devient le modèle du niveau 1 au début de partie "
    "(`assets = { \"Buildings/MET_Building_Rental_L1_Look1\", \"Buildings/MET_Building_Rental_L1_V3\", ... }`), la V3 "
    "réaliste venant avec une cible `Look` « Rental » ; (b) ajouter `lookAssets = { [1] = ..._L1_Look1, [3] = ..._L1_V3 }` "
    "(attention : `BuildingModels` ne prend alors plus le modèle par niveau). Dans les deux cas, ajouter à `signs` : "
    "`{ part = \"MET_Building_Rental_L1_Look1_Sign_BlockSand\", text = \"Location\", facing = Vector3.new(0, 0, -1) }`. "
    "Size 17,34 × 13,22 × 13,49 : tient dans l'emprise 20 × 14.",
    "4. **Téléski palier 1** (planche 66) : les gares sont faites (commit 49c9627, `TBarStationAssets`), mais la ligne "
    "reste en greybox avant la grande réparation. Dans `TrackModels.CreateLift`, branche `not useKit` (téléski) : si "
    "`MET_Assets.Lift.MET_Lift_Pylon_A_Look1` existe, `placeKit` au `stationCFrame(pylon, ground, 0)` à la place de "
    "`Pylon_n` et `Crossbar_n` (appui du câble inchangé : `ground + 12,3`, attribut `CableHeight`) ; si "
    "`MET_Lift_TBarHanger_A_Look1` existe, une copie par perche, pivot à `head − (0 ; 5,15 ; 0)`, orientée comme "
    "`stationCFrame` (barre en travers de la ligne), à la place de `Hanger` et `Bar`. Attention : `MET_Lift_Pylon_A` "
    "(sans suffixe) est le pylône du téléski **restauré** (`HeritageLiftRules.Assets.Pylon`), ce n'est pas la version 3 de "
    "ce pylône.",
]

LIMITS = [
    "Rien n'est importé : statut **généré, exporté, FBX relu**. Captures Studio en qualité haute et basse (éclairage "
    "Realistic) à faire à l'import, sur la butte `MET_School_Ground_A`, avec un Play pour voir les élèves monter sous le "
    "tunnel.",
    "Les clés `Block*`, `BlockIron`, `Pane`, `Primary`, `Secondary` et la valeur brune d'`Accent` ne sont pas dans la copie "
    "Studio d'ApplyPalette : la finition les pose (table `EXTRA`) ; un avertissement « clé inconnue » est sans conséquence.",
    "Les SurfaceAppearance ne sont pas utilisées au palier 1 (blocs lisses, DEC-077).",
]

V.run_pipeline(root, "model_palier1_bois.py", SLUG, "Paliers manquants de la V1 : tapis roulant, canon à neige, location",
               SPECS, render_fn=render_sheet, do_render=DO_RENDER,
               fiche=dict(intro=INTRO, limits=LIMITS, sections=[("Branchement proposé (Lead)", BRANCH)]),
               finish_title="paliers manquants de la V1 (tapis roulant, canon a neige, location)", category=CAT,
               fiche_prefix="import", finish_prefix="finish")
print("PALIER1_BOIS_DONE", flush=True)
