# model_debut_kit.py : objets du nouveau debut guide (DEC-110, docs/reports/point-techniques-debut-2026-12-09.md).
# Proprietaire : art-blender-artist (agent Art permanent). Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_debut_kit.py -- <racine> [lot ...] [--no-render]
#   lots : souvenir, reveil, secrets, oiseau (defaut : ces 4) ; cle_marcel (2026-12-18, a demander par son nom). Une fiche d'import, un .blend et un script de finition par lot.
# Sorties : assets/models/kit_debut/<objet>.fbx (+ _parts.json), assets/blender/kit_debut/<lot>.blend,
#   assets/models/kit_debut/debut_<lot>_sheet.png (avatar de 5 studs), tools/blender/finish_debut_<lot>_studio.luau,
#   docs/reports/import-debut-<lot>-<date>.md.
#
# Conventions (skill import-blender-roblox, Art Bible §20-§23) : construction en studs, export en metres (1 stud = 0,28 m),
# origine au sol au centre de l'emprise, facade +Y Blender = -Z Roblox, une matiere par MeshPart (cle de palette),
# aucune MeshPart ne collisionne (Colliders = Parts simples), reperes = Attachments sous `Markers`, aucun texte ni marque
# modelise (DEC-050 : surfaces vierges, texte pose par le jeu en SurfaceGui). Le nom affiche d'Emile est Steve (DEC-112) ;
# les identifiants restent neutres (pas de nom de personnage dans les noms de modele, sauf la cle).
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
LOTS = [x for x in argv[1:] if not x.startswith("--")] or ["souvenir", "reveil", "secrets", "oiseau"]
CAT = "kit_debut"

# Cles du kit (ajoutees a la palette et a la table EXTRA des finitions : absentes de la copie Studio d'ApplyPalette)
S.register_keys({
    "Brass": ("B8924A", "Metal", 0.35, 1.0, False, "laiton use : cle de Steve"),
    "Canvas": ("7C7A62", "Fabric", 0.95, 0.0, False, "bache de toile kaki delavee"),
    "Plumage": ("1A1A20", "SmoothPlastic", 0.85, 0.0, False, "plumage noir du chocard"),
    "CutWood": ("D9B98A", "Wood", 0.80, 0.0, False, "bois frais mis a nu par une entaille au couteau"),
})


def ccw(pts):
    """Polygone (x, y) dans le sens trigonometrique : normales vers l'exterieur (Roblox cache les faces arriere)."""
    area = sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts)))
    return list(pts) if area > 0 else list(pts)[::-1]


def slab(a, key, pts, z0, z1):
    """Prisme vertical d'un polygone (x, y) quelconque (concave accepte), de z0 a z1."""
    pts = ccw(pts)
    n = len(pts)
    verts = [(x, y, z0) for x, y in pts] + [(x, y, z1) for x, y in pts]
    faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
    faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    a.faces(key, verts, faces)


def wing_slab(a, key, pts, hinge, dihedral, thick=0.08):
    """Aile plate (polygone en x, y), relevee de `dihedral` (rad) autour de l'axe avant-arriere passant par hinge."""
    hx, hy, hz = hinge
    pts = ccw(pts)
    n = len(pts)
    out = []
    for dz in (-thick / 2, thick / 2):
        for x, y in pts:
            dx = x - hx
            out.append((hx + dx * math.cos(dihedral), y, hz + abs(dx) * math.sin(dihedral) + dz))
    faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
    faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    a.faces(key, out, faces)


# =========================================================================================================== lot 1
def b_key(a):
    """Cle a molette de Steve, a plat (posee sur la caisse a outils), ruban rouge noue au manche. ~1,7 x la taille
    reelle (0,6 m) pour se lire de loin ; Model:ScaleTo() pour un gros plan ou la main d'un personnage."""
    B, F = "Brass", "Fabric"
    t = 0.11
    a.box(B, (1.32, 0.22, t), (-0.31, 0, t / 2), bevel=0.04)                    # manche
    a.cyl(B, 0.15, t, (-0.97, 0, 0), seg=10, smooth=False)                     # bout arrondi (trou du ruban)
    a.box(B, (0.44, 0.5, 0.14), (0.55, 0, 0.07), bevel=0.05)                    # tete
    a.box(B, (0.34, 0.15, 0.14), (0.9, 0.17, 0.07), bevel=0.03)                 # machoire fixe
    a.box(B, (0.26, 0.14, 0.13), (0.84, -0.17, 0.065), bevel=0.03)              # machoire mobile
    a.cyl(B, 0.075, 0.34, (0.52, -0.17, 0.15), rot=(R(-90), 0, 0), seg=8)       # vis sans fin moletee
    for s in (-1, 1):                                                            # rainures du manche
        a.box(B, (0.9, 0.025, 0.02), (-0.35, s * 0.07, t + 0.005))
    # ruban rouge : noeud + deux pans qui tombent sur la caisse
    a.uvsphere(F, 0.14, (-1.0, 0, 0.14), scale=(1.0, 1.2, 0.75), seg=8, rings=5)
    for s in (-1, 1):                                                            # deux boucles du noeud (lisibles de loin)
        a.uvsphere(F, 0.17, (-1.02, s * 0.27, 0.1), scale=(0.75, 1.3, 0.45), seg=6, rings=4)
    for s, ang in ((1, R(160)), (-1, R(205))):
        p0 = Vector((-1.05, s * 0.06, 0.06))
        d1 = Vector((math.cos(ang), math.sin(ang), 0))
        p1 = p0 + d1 * 0.34
        d2 = Vector((math.cos(ang + s * R(18)), math.sin(ang + s * R(18)), 0))
        p2 = p1 + d2 * 0.3
        for q0, q1 in ((p0, p1), (p1, p2)):
            c = (q0 + q1) / 2
            L = (q1 - q0).length
            a.box(F, (L + 0.02, 0.17, 0.025), (c.x, c.y, 0.025), rot=(0, 0, math.atan2((q1 - q0).y, (q1 - q0).x)))
        a.box(F, (0.06, 0.17, 0.025), (p2.x, p2.y, 0.025), rot=(0, 0, ang + s * R(18) + R(30)))   # bout coupe en biais
    S.center_box(a)
    markers = {"Grip": ((-0.4, 0, 0.06), (1, 0, 0)), "Jaw": ((0.95, 0, 0.07), (1, 0, 0)), "Shine": ((0.55, 0.1, 0.16), None)}
    return dict(cols=V.Cols(), markers=markers,
                groups_doc=["Pièces : `_Brass` (laiton : Metal #B8924A, posé par la finition, table EXTRA) et `_Fabric` (ruban, rouge "
                            "#C8282E de l'écharpe de Steve).",
                            "Repères : `Grip` (milieu du manche, regard = vers la tête : la main ou la caméra s'y accroche), `Jaw` "
                            "(entre les mâchoires : contact avec le boulon de la réparation jouée), `Shine` (reflet doré toutes "
                            "les 3 s : ParticleEmitter ou Sparkles posé par le code).",
                            "Pivot = centre de la clé, posée à plat (sur `MET_Prop_Crate_A` devant le moteur du téléski). Aucune "
                            "collision : l'invite « Inspecter » vient du code."])


# =========================================================================================================== lot cle_marcel
# Cles propres a ce lot, enregistrees seulement quand il est construit : les finitions des autres lots ne changent pas.
MARCEL_KEYS = {
    "SteelWarm": ("D0CBC0", "Metal", 0.32, 1.0, False, "acier clair chaud, ancien mais entretenu : cle de serrage de Marcel"),
    "LeatherTan": ("7A4A2A", "Leather", 0.60, 0.0, False, "cuir fauve use : poignee de la cle de Marcel"),
}
W_ZC = 0.125                 # plan median de la cle (studs)
W_JAW = (0.768, 0.0)          # axe du boulon
W_TILT = R(15)               # inclinaison de la machoire
W_OPEN = 0.42                # ouverture entre les deux mors
W_RING = (-0.87, 0.0)        # centre de l'anneau
W_GRIP = (-0.42, 0.20)       # debut et fin du cuir
W_TOP = 0.28                 # haut du rivet = epaisseur totale


def inset(pts, c):
    """Polygone ferme (sens trigo) rentre de c, coins en onglet."""
    out, n = [], len(pts)
    for i in range(n):
        p0, p1, p2 = (Vector(pts[(i + k) % n]) for k in (-1, 0, 1))
        d0, d1 = (p1 - p0).normalized(), (p2 - p1).normalized()
        n0, n1 = Vector((-d0.y, d0.x)), Vector((-d1.y, d1.x))
        m = (n0 + n1) / (1 + n0.dot(n1))
        out.append(tuple(p1 + m * c))
    return out


def chamfer_slab(a, key, pts, z0, z1, c):
    """Prisme d'un polygone (x, y) a aretes biseautees dessus et dessous ; biseaux nets, contours courbes lisses."""
    pts = ccw(pts)
    q, n = inset(pts, c), len(pts)
    verts = [(x, y, z) for ring, z in ((q, z0), (pts, z0 + c), (pts, z1 - c), (q, z1)) for x, y in ring]
    faces = [tuple(reversed(range(n))), tuple(range(3 * n, 4 * n))]
    for k in range(3):
        faces += [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for i in range(n)]
    a.faces(key, verts, faces, smooth=True)


def loft_x(a, key, sections, caps=True):
    """Sections fermees (points x, y, z, meme nombre) reliees bout a bout ; caps=False : bouts caches dans une autre piece."""
    n = len(sections[0])
    verts = [p for sec in sections for p in sec]
    faces = [tuple(reversed(range(n))), tuple(range((len(sections) - 1) * n, len(sections) * n))] if caps else []
    for k in range(len(sections) - 1):
        faces += [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for i in range(n)]
    a.faces(key, verts, faces, smooth=True)


def b_marcel_wrench(a):
    """Cle mixte de Marcel : machoire ouverte en U (+X, inclinee de 15 deg), anneau a trou hexagonal (-X), manche d'acier
    evase aux deux bouts, poignee de cuir en 4 tours qui se chevauchent, rivet de laiton."""
    M = "SteelWarm"
    a.keep_normals.add(M)   # manche ouvert aux bouts : le recalcul retournait un morceau (invisible dans Roblox) ; ordre pose a la main
    zc = W_ZC
    # --- tete : repere local (u le long de l'ouverture, origine = axe du boulon)
    hw, r, cu = W_OPEN / 2, 0.425, -0.08
    half = (48, 62, 77, 94, 112, 132, 155)
    outer = [(cu + (0.62 if math.cos(R(d)) > 0 else r) * math.cos(R(d)), r * math.sin(R(d))) 
             for d in half + (180,) + tuple(360 - d for d in half[::-1])]
    tip = [(0.372, 0.285), (0.372, 0.240), (0.342, hw)]
    throat = [(-0.12 - 0.16 * math.sin(R(d)), hw * math.cos(R(d))) for d in (0, 30, 60, 90, 120, 150, 180)]
    prof = outer + [(u, -v) for u, v in tip] + throat[::-1] + tip[::-1]
    ct, st = math.cos(W_TILT), math.sin(W_TILT)
    chamfer_slab(a, M, [(W_JAW[0] + u * ct - v * st, W_JAW[1] + u * st + v * ct) for u, v in prof], zc - 0.115, zc + 0.115, 0.04)
    # --- anneau : contour rond (24 cotes), trou hexagonal (meme famille de boulon)
    h, c, ro, ri, n = 0.115, 0.04, 0.33, 0.195, 24
    verts = []
    for rad, z in ((ro - c, -h), (ro, -h + c), (ro, h - c), (ro - c, h)):
        verts += [(W_RING[0] + rad * math.cos(R(15 * j)), rad * math.sin(R(15 * j)), zc + z) for j in range(n)]
    for rad, z in ((ri + c, -h), (ri, -h + c), (ri, h - c), (ri + c, h)):
        verts += [(W_RING[0] + rad * math.cos(R(60 * i)), rad * math.sin(R(60 * i)), zc + z) for i in range(6)]
    O = lambda k, j: k * n + j % n
    I = lambda k, i: 4 * n + k * 6 + i % 6
    faces = []
    for k in range(3):
        faces += [(O(k, j), O(k, j + 1), O(k + 1, j + 1), O(k + 1, j)) for j in range(n)]
        faces += [(I(k, i + 1), I(k, i), I(k + 1, i), I(k + 1, i + 1)) for i in range(6)]
    for i in range(6):
        for j in range(4 * i - 2, 4 * i + 2):
            faces += [(I(3, i), O(3, j), O(3, j + 1)), (I(0, i), O(0, j + 1), O(0, j))]
        faces += [(I(3, i), O(3, 4 * i + 2), I(3, i + 1)), (I(0, i), I(0, i + 1), O(0, 4 * i + 2))]
    a.faces(M, verts, faces, smooth=True)
    # --- manche : section a huit pans, plus fine que l'anneau et la tete (marche nette), evasee vers eux ; le morceau
    #     cache sous le cuir n'est pas modelise
    for part in (((-0.65, 0, 0.215), (-0.54, 0, 0.142), (-0.38, 0, 0.112)),
                 ((0.14, 0, 0.114), (0.30, -0.004, 0.155), (0.43, -0.012, 0.265))):
        secs, c, hh = [], 0.04, 0.074
        for x, y, w in part:
            yz = [(w, -hh + c), (w, hh - c), (w - c, hh), (-w + c, hh), (-w, hh - c), (-w, -hh + c), (-w + c, -hh), (w - c, -hh)]
            secs.append([(x, y + p, zc + q) for p, q in yz])
        loft_x(a, M, secs, caps=False)
    # --- cuir : 4 tours en biais separes par un sillon en V, ventre au milieu (manche renfle)
    x0, x1 = W_GRIP
    turns, secs = 4, []
    for t, f, k in [(t, f, k) for t in range(turns) for f, k in ((0.0, 0.84), (0.20, 1.0), (0.84, 0.97))] + [(turns - 1, 1.0, 0.84)]:
        s = (t + f) / turns
        belly = math.sin(math.pi * (0.12 + 0.76 * s))
        ry, rz = (0.142 + 0.040 * belly) * k, (0.107 + 0.018 * belly) * k
        x = x0 + (x1 - x0) * s
        secs.append([(x + 0.22 * ry * math.cos(R(15 + 30 * j)), ry * math.cos(R(15 + 30 * j)), zc + rz * math.sin(R(15 + 30 * j)))
                     for j in range(12)])
    loft_x(a, "LeatherTan", secs)
    # --- rivet de laiton bombe sur le dernier tour, cote tete
    xr, n = 0.120, 8
    prof = ((0.068, 0.200), (0.066, 0.245), (0.051, 0.268), (0.027, W_TOP))
    verts = [(xr + rad * math.cos(R(45 * j)), rad * math.sin(R(45 * j)), z) for rad, z in prof for j in range(n)]
    faces = [tuple(range(3 * n, 4 * n))]
    for k in range(3):
        faces += [(k * n + j, k * n + (j + 1) % n, (k + 1) * n + (j + 1) % n, (k + 1) * n + j) for j in range(n)]
    a.faces("Brass", verts, faces, smooth=True)
    S.center_box(a)
    markers = {"Grip": (((x0 + x1) / 2, 0, zc), (1, 0, 0)), "Jaw": ((*W_JAW, zc), (ct, st, 0)), "Ring": ((*W_RING, zc), (-1, 0, 0))}
    return dict(cols=V.Cols(), markers=markers, expect=(2.4, W_TOP, None),
                groups_doc=["Commande exacte de ce lot : `blender --background --factory-startup --python "
                            "tools/blender/model_debut_kit.py -- . cle_marcel`.",
                            f"Positions exactes (studs, repère du pivot) : `Grip` ({V.num((x0 + x1) / 2)} ; {V.num(zc)} ; 0), "
                            f"`Jaw` ({V.num(W_JAW[0])} ; {V.num(zc)} ; 0), `Ring` ({V.num(W_RING[0])} ; {V.num(zc)} ; 0) ; le tableau "
                            "ci-dessous arrondit.",
                            "Pièces : `_SteelWarm` (acier clair chaud), `_LeatherTan` (cuir fauve, 4 tours), `_Brass` (rivet), `_Anchor` "
                            "(boîte d'import invisible).",
                            "`Grip` : milieu de la poignée de cuir, regard vers la mâchoire (+X).",
                            "`Jaw` : axe du boulon, au centre de l'ouverture ; regard = sortie de l'ouverture, incliné de 15° "
                            "(LookVector exact (0,966 ; 0 ; −0,259)). Le boulon tourne autour de l'axe **Y** de ce repère. "
                            "Ouverture 0,42 stud : une tête hexagonale de 0,42 stud entre plats (0,485 entre pointes) y entre entièrement.",
                            "`Ring` : centre de l'anneau, trou hexagonal de 0,34 stud entre plats."])


# =========================================================================================================== lot 2
SIGN_TOP = 6.87   # MET_Sign_Piste_* : 2,07 x 6,87 x 0,41 studs (CATALOGUE.md), disque en haut du poteau


def b_tarp(a):
    """Bache nouee sur le panneau de depart (MET_Sign_Piste_*) : meme pivot que le panneau (pied du poteau)."""
    C = "Canvas"
    z0, z1 = 3.55, SIGN_TOP + 0.12
    a.cone(C, 1.5, z1 - z0 - 0.25, (0, 0, z0), seg=14, star=0.1, rtop=1.08, scale=(1, 0.42, 1), smooth=False)
    a.uvsphere(C, 1.1, (0, 0, z1 - 0.28), scale=(1.0, 0.42, 0.36), seg=12, rings=5)
    a.uvsphere("Snow", 0.9, (0, 0, z1 + 0.02), scale=(0.95, 0.38, 0.16), seg=10, rings=4)
    a.cyl("Rope", 1.02, 0.14, (0, 0, 4.55), seg=14, scale=(1, 0.5, 1), caps=False)          # corde nouee sous le disque
    a.box("Rope", (0.08, 0.08, 0.9), (0.95, 0.12, 4.1), rot=(0, R(12), 0))                  # bout de corde qui pend
    a.box("Rope", (0.08, 0.08, 0.7), (0.85, 0.2, 4.15), rot=(0, R(-8), 0))
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"Knot": ((0.95, 0.25, 4.55), None)},
                groups_doc=["Bâche posée sur `MET_Sign_Piste_<Couleur>` : **même pivot** (pied du poteau) et même orientation que le "
                            "panneau. Réveil « Ouvrir la piste » : le code fait glisser ce modèle vers le bas et de côté (≈ 0,6 s), "
                            "puis le remplace par `MET_Wake_StartTarp_Fallen` posé dans la neige (repère `Knot` = d'où part la "
                            "corde, pour le petit nuage de neige).",
                            "Pièce `_Anchor` (invisible) : boîte posée au sol pour que le pivot de FinishImport tombe au pied du "
                            "poteau et non sous la bâche."])


def b_tarp_fallen(a):
    """Bache tombee, froissee dans la neige (fin du reveil)."""
    C = "Canvas"
    a.uvsphere(C, 1.0, (0, 0, 0.12), scale=(1.55, 1.05, 0.28), seg=12, rings=5)
    a.uvsphere(C, 0.6, (0.55, 0.25, 0.3), scale=(1.1, 0.9, 0.55), seg=10, rings=4)
    a.cone(C, 0.7, 0.45, (-0.75, -0.2, 0.05), seg=7, star=0.25, smooth=False)
    a.cyl("Rope", 0.38, 0.08, (-0.2, 0.5, 0.22), seg=10, caps=False, scale=(1.2, 0.8, 1))
    a.box("Rope", (1.2, 0.08, 0.06), (0.8, 0.95, 0.04), rot=(0, 0, R(20)))
    a.uvsphere("SnowShade", 0.5, (-1.2, 0.6, 0.0), scale=(1.4, 1.0, 0.35), seg=8, rings=4)
    return dict(cols=V.Cols(), markers={},
                groups_doc=["Bâche tombée : posée au sol à ≈ 2 studs du panneau, côté aval ; aucune collision (on marche dessus)."])


def b_station_sign(a):
    """Enseigne de la station sur deux poteaux : face vierge (texte pose par le jeu, lettre par lettre), ampoules."""
    T_, I = "Timber", "Iron"
    W, zb0, zb1 = 16.0, 7.4, 10.9
    for s in (-1, 1):
        a.box(T_, (0.7, 0.7, 11.6), (s * (W / 2 + 0.2), 0, 5.8), bevel=0.06)
        a.box(T_, (0.12, 1.6, 0.6), (s * (W / 2 + 0.2), 0, 0.3))                       # sabot
        a.beam(T_, (s * (W / 2 + 0.2), -0.05, 5.9), (s * (W / 2 - 1.4), -0.05, zb0 + 0.1), 0.35, 0.35)   # jambe de force
        a.uvsphere("Snow", 1.0, (s * (W / 2 + 0.2), 0.2, 0.0), scale=(1.3, 1.1, 0.45), seg=8, rings=4)
    a.box(T_, (W + 0.6, 0.5, zb1 - zb0), (0, -0.1, (zb0 + zb1) / 2))                    # fond du panneau
    for z in (zb0 - 0.12, zb1 + 0.12):                                                   # cadre haut et bas
        a.box(T_, (W + 1.0, 0.7, 0.3), (0, 0.05, z), bevel=0.04)
    a.group = "Sign"
    a.box("Night", (W - 0.6, 0.08, zb1 - zb0 - 0.6), (0, 0.19, (zb0 + zb1) / 2))         # face vierge (SurfaceGui Front)
    a.group = None
    a.box(T_, (W + 1.4, 1.5, 0.22), (0, 0.15, zb1 + 0.45), rot=(R(8), 0, 0))           # petit toit
    a.box("Snow", (W + 1.2, 1.35, 0.3), (0, 0.12, zb1 + 0.68), rot=(R(8), 0, 0), bevel=0.1)
    # 9 ampoules sous le petit toit (eteintes par la finition ; GlowColor #FFB65C)
    for k in range(9):
        x = -W / 2 + 1.0 + k * (W - 2.0) / 8
        a.box(T_, (0.12, 0.35, 0.12), (x, 0.55, zb1 + 0.26))
        a.uvsphere("Glass", 0.17, (x, 0.72, zb1 + 0.08), seg=6, rings=4)
    S.center_box(a)
    cols = V.Cols()
    for s in (-1, 1):
        cols.add(f"Post{'L' if s < 0 else 'R'}", (s * (W / 2 + 0.2) - 0.4, -0.4, 0), (s * (W / 2 + 0.2) + 0.4, 0.4, 11.6))
    markers = {"SignFace": ((0, 0.24, (zb0 + zb1) / 2), (0, 1, 0))}
    for k in range(9):
        markers[f"Bulb_{k + 1}"] = ((-W / 2 + 1.0 + k * (W - 2.0) / 8, 0.72, zb1 + 0.08), None)
    return dict(cols=cols, markers=markers, sleep_glass=True, attrs={"Lit": "false"},
                groups_doc=["Face vierge `MET_Wake_StationSign_Sign_Night` (15,4 × 2,9 studs, bleu Nuit) : nom de la station posé par le "
                            "jeu en SurfaceGui sur la face **Front** (côté −Z), lettre par lettre au réveil « Venir 3 » (DEC-050 : "
                            "aucun texte modélisé). Repère `SignFace` au centre de la face.",
                            "9 ampoules `_Glass` éteintes par la finition (Glass #2B3A4F, attribut `GlowColor` = #FFB65C) : le code "
                            "les rallume une à une (Neon + `GlowColor`), repères `Bulb_1` à `Bulb_9` de gauche à droite ; "
                            "attribut `Lit` à tenir à jour. Pas de PointLight dans le modèle (budget de lumières de la vallée)."])


def b_steps(a):
    """Escalier d'entree de 4 marches, enneige ; chaque couche de neige est une piece a part (deneigement marche par marche)."""
    T_ = "Timber"
    W, rise, tread, n = 6.0, 0.9, 1.5, 4
    depth = tread * n
    y_front = depth / 2
    for k in range(n):
        yf = y_front - k * tread                     # nez de la marche k (k = 0 en bas)
        a.box(T_, (W, yf + depth / 2, rise), (0, (yf - depth / 2) / 2, k * rise + rise / 2), bevel=0.05)
        a.box(T_, (W + 0.1, 0.16, 0.14), (0, yf - 0.02, (k + 1) * rise - 0.07))          # nez de marche
    for s in (-1, 1):                                                                      # limons en dents de scie
        prof = [(y_front + 0.1, 0.0)]
        for k in range(n):
            yf = y_front - k * tread
            prof += [(yf + 0.1, (k + 1) * rise + 0.15), (yf - tread + 0.1, (k + 1) * rise + 0.15)]
        prof += [(-depth / 2, n * rise + 0.15), (-depth / 2, 0.0)]
        prof = [prof[0]] + prof[1:]
        a.prism_x(T_, [(y, z) for y, z in prof][::-1], s * W / 2, s * (W / 2 + 0.3))
    groups = []
    for k in range(n):
        g = "Snow" + "ABCD"[k]
        groups.append(g)
        yf = y_front - k * tread
        a.group = g
        a.box("Snow", (W - 0.1, tread + 0.12, 0.38), (0, yf - tread / 2 + 0.06, (k + 1) * rise + 0.16), bevel=0.14, smooth=True)
        a.uvsphere("Snow", 0.6, (W / 2 - 0.6, yf - 0.4, (k + 1) * rise + 0.3), scale=(1.2, 1.0, 0.45), seg=8, rings=4)
        a.group = None
    cols = V.Cols()
    for k in range(n):
        yf = y_front - k * tread
        cols.add(f"Step{k + 1}", (-W / 2, -depth / 2, 0), (W / 2, yf, (k + 1) * rise))
    return dict(cols=cols, markers={f"Step_{k + 1}": ((0, y_front - k * tread - tread / 2, (k + 1) * rise), None) for k in range(n)},
                groups_doc=["4 marches de 0,9 × 1,5 studs, 6 studs de large ; **le haut est à l'arrière** (+Z Roblox) : poser la "
                            "dernière marche contre la porte. Hauteur de palier : 3,6 studs.",
                            "Neige par marche : groupes `SnowA` (marche du bas) à `SnowD` (marche du haut), pièces "
                            "`MET_Wake_SnowySteps_SnowA_Snow`… Réveil « Venir 4 à 8 » : le code cache une couche par achat "
                            "(Transparency 1 + petit nuage de neige au repère `Step_k`). État importé : tout enneigé.",
                            "Collisions : 4 boîtes `Step1` à `Step4` (bois, sans la neige : les pieds s'enfoncent un peu, voulu)."])


# =========================================================================================================== lot 3
def b_snowman(a):
    """Bonhomme de neige tout frais (secret 1) : ecaharpe rouge de Steve, carotte, miettes de neige fraiche autour."""
    for r, z in ((1.25, 1.05), (0.92, 2.85), (0.66, 4.25)):
        a.uvsphere("Snow", r, (0, 0, z), seg=10, rings=6)
    a.cone("Orange", 0.13, 0.75, (0, 0.6, 4.25), rot=(R(-90), 0, 0), seg=6, smooth=False)
    for s in (-1, 1):
        a.uvsphere("Iron", 0.08, (s * 0.24, 0.58, 4.45), seg=5, rings=3)
        a.beam("Bark", (s * 0.85, 0.0, 3.0), (s * 2.0, 0.1, 3.75), 0.1, 0.1)
        a.beam("Bark", (s * 1.6, 0.05, 3.5), (s * 1.75, 0.1, 3.95), 0.07, 0.07)
    for z in (2.55, 2.9, 3.25):
        a.uvsphere("Iron", 0.09, (0, 0.9 - abs(z - 2.9) * 0.35, z), seg=5, rings=3)
    a.cyl("Fabric", 0.72, 0.34, (0, 0, 3.55), seg=12, smooth=True)                      # echarpe rouge
    a.box("Fabric", (0.34, 0.1, 1.1), (0.32, 0.72, 3.05), rot=(R(-12), 0, R(12)), bevel=0.03)
    a.box("Fabric", (0.3, 0.1, 0.8), (0.0, 0.74, 3.15), rot=(R(-10), 0, R(-8)), bevel=0.03)
    for k, (x, y) in enumerate(((1.6, 0.6), (-1.4, 1.0), (1.1, -1.3), (-1.7, -0.6), (0.2, 1.6))):
        a.uvsphere("SnowShade", 0.22 + 0.06 * (k % 2), (x, y, 0.05), scale=(1.2, 1.0, 0.6), seg=6, rings=3)
    S.center_box(a)
    cols = V.Cols()
    cols.add("Body", (-1.0, -1.0, 0), (1.0, 1.0, 4.9))
    return dict(cols=cols, markers={"Inspect": ((0, 0.7, 4.25), (0, 1, 0)), "Sparkle": ((0, 0.4, 4.9), None)},
                groups_doc=["Secret 1 « Il est tout frais… » : écharpe `_Fabric` du même rouge que celle de Steve ; miettes de neige "
                            "fraîche autour (`_SnowShade`). Hauteur ≈ 5 studs, comme l'avatar. Repères `Inspect` (gros plan de la "
                            "caméra, regard vers la face) et `Sparkle` (scintillement à moins de 20 studs)."])


def b_calendar(a):
    """Calendrier du guichet arrete il y a 30 ans (secret 2), accroche au mur par un clou. Page vierge (SurfaceGui)."""
    a.box("Timber", (2.1, 0.06, 3.0), (0, 0.03, 1.5))                                      # carton de fond
    a.box("Red", (2.1, 0.1, 0.5), (0, 0.08, 2.75), bevel=0.03)                             # bandeau du haut
    a.group = "Page"
    a.box("Paper", (1.9, 0.04, 2.3), (0, 0.1, 1.27))                                       # page du mois (vierge)
    a.group = None
    a.faces("Paper", [(0.95, 0.12, 0.12), (0.45, 0.12, 0.12), (0.95, 0.12, 0.62), (0.78, 0.32, 0.3)],
            [(0, 1, 3), (0, 3, 2), (1, 2, 3), (0, 2, 1)])                                  # coin corne de la page
    a.cyl("Iron", 0.05, 0.35, (0, 0.0, 3.25), rot=(R(-90), 0, 0), seg=6)                    # clou
    a.cyl("Iron", 0.11, 0.04, (0, 0.33, 3.25), rot=(R(-90), 0, 0), seg=8)
    for s in (-1, 1):
        a.box("Rope", (0.05, 0.05, 0.42), (s * 0.2, 0.2, 3.1), rot=(0, R(s * 30), 0))      # ficelle
    a.uvsphere("Snow", 0.2, (0.7, 0.12, 3.0), scale=(1.6, 0.6, 0.3), seg=6, rings=3)         # un peu de givre
    S.center_box(a)   # boite symetrique en Y : pivot de FinishImport = bas du dos (y = 0)
    return dict(cols=V.Cols(), markers={"Page": ((0, 0.13, 1.27), (0, 1, 0)), "Nail": ((0, 0.0, 3.25), None)},
                groups_doc=["Objet **mural** : pivot en bas au centre du dos (posé contre un mur, face vers −Z). Fixer au mur du "
                            "guichet, intérieur ou abri, à ≈ 4 studs du sol.",
                            "Page vierge `MET_Secret_Calendar_Page_Paper` (1,9 × 2,3 studs) : grille du mois, jour entouré et "
                            "« Ce soir. » écrits par le jeu en SurfaceGui sur la face **Front** (DEC-050). Repère `Page` au "
                            "centre de la page. Le bandeau rouge du haut reste vierge (pas d'année ni de marque)."])


def b_carving(a):
    """Flocon grave au couteau dans le bois du 1er pylone, fleche vers le sommet (secret 4) : planche a clouer sur le pylone."""
    a.box("Timber", (1.8, 0.16, 2.8), (0, 0.08, 1.4), bevel=0.04)
    C = "CutWood"
    cx, cz, r = 0.0, 1.05, 0.55
    for k in range(3):                                            # flocon : 3 traits croises + petites branches
        ang = R(90 + 60 * k)
        dx, dz = math.cos(ang), math.sin(ang)
        a.box(C, (0.07, 0.05, 2 * r), (cx, 0.17, cz), rot=(0, -(ang - R(90)), 0))
        for s in (-1, 1):
            px, pz = cx + dx * r * 0.62 * s, cz + dz * r * 0.62 * s
            for t in (-1, 1):
                b = ang + R(180 if s < 0 else 0) + t * R(40)
                a.box(C, (0.05, 0.05, 0.24), (px + math.cos(b) * 0.1, 0.17, pz + math.sin(b) * 0.1),
                      rot=(0, -(b - R(90)), 0))
    a.box(C, (0.07, 0.05, 0.75), (0, 0.17, 2.05))                 # fleche vers le haut
    for s in (-1, 1):
        a.box(C, (0.06, 0.05, 0.32), (s * 0.1, 0.17, 2.32), rot=(0, R(s * -40), 0))
    for x, z in ((-0.7, 0.2), (0.7, 0.2), (-0.7, 2.6), (0.7, 2.6)):
        a.cyl("Iron", 0.06, 0.04, (x, 0.16, z), rot=(R(-90), 0, 0), seg=6)                 # clous
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"Inspect": ((0, 0.2, 1.4), (0, 1, 0)), "Sparkle": ((0, 0.25, 2.3), None)},
                groups_doc=["Planche murale (pivot en bas au centre du dos, face vers −Z) à fixer sur le côté du 1er pylône de la "
                            "ligne de Steve, à ≈ 3 studs du sol. Entailles `_CutWood` (bois frais clair #D9B98A) : flocon et flèche "
                            "vers le haut (le flocon de la carte, autorisé par la bible §12). Aucun texte."])


# =========================================================================================================== lot 4
def b_chough(a):
    """Chocard a bec jaune (oiseau des Alpes : noir, bec jaune, pattes rouges), ~2 fois la taille reelle, ailes a part.
    Pose modelisee : ailes deployees (vol plane). Pivot = entre les pattes, au sol."""
    P = "Plumage"
    zb = 1.05
    a.uvsphere(P, 0.5, (0, 0.05, zb), scale=(0.72, 1.55, 0.78), seg=10, rings=6)            # corps
    a.uvsphere(P, 0.36, (0, 0.78, zb + 0.38), seg=8, rings=5)                                # tete
    a.cone("Yellow", 0.1, 0.42, (0, 1.08, zb + 0.36), rot=(R(-98), 0, 0), seg=6, smooth=False)   # bec un peu courbe
    slab(a, P, [(-0.12, -0.55), (0.12, -0.55), (0.34, -1.45), (0.0, -1.32), (-0.34, -1.45)], zb + 0.02, zb + 0.1)  # queue
    for s in (-1, 1):
        a.box("Red", (0.07, 0.07, zb - 0.45), (s * 0.15, 0.05, (zb - 0.45) / 2 + 0.05))     # pattes
        a.box("Red", (0.08, 0.36, 0.05), (s * 0.15, 0.12, 0.025))                           # doigts
        a.uvsphere("White", 0.055, (s * 0.2, 0.98, zb + 0.48), seg=5, rings=3)              # oeil (reflet)
    # ailes : polygone (x, y) depuis l'epaule, 3 remiges digitees au bout
    wing = [(0.0, 0.42), (1.1, 0.5), (1.9, 0.38), (2.45, 0.22), (2.62, 0.02), (2.4, -0.08), (2.55, -0.22),
            (2.25, -0.26), (2.35, -0.42), (1.95, -0.42), (1.2, -0.38), (0.0, -0.3)]
    sh = 0.3
    for g, s in (("WingL", -1), ("WingR", 1)):
        a.group = g
        pts = [(s * (sh + x), y) for x, y in wing]
        wing_slab(a, P, pts, (s * sh, 0.0, zb + 0.2), R(8))
        a.group = None
    S.center_box(a)
    markers = {"WingL": ((-sh, 0.06, zb + 0.2), (0, 1, 0)), "WingR": ((sh, 0.06, zb + 0.2), (0, 1, 0)),
               "Head": ((0, 0.85, zb + 0.4), (0, 1, 0)), "Feet": ((0, 0.1, 0.0), None)}
    return dict(cols=V.Cols(), markers=markers,
                groups_doc=["**Pas de squelette** : 5 MeshParts dont 2 ailes séparées `MET_Animal_Chough_WingL_Plumage` et "
                            "`…_WingR_Plumage`, articulées par le code autour des repères `WingL` / `WingR` (Attachments à "
                            "l'épaule, LookVector = vers l'avant de l'oiseau). Pose importée = ailes déployées (vol plané).",
                            "Battement (vol) : `aile.CFrame = epaule * CFrame.Angles(0, 0, ±a) * epaule:Inverse() * repos`, a de "
                            "−35° à +35°, signe opposé pour les deux ailes, ≈ 3 battements par seconde puis plané. Ailes repliées "
                            "(posé, ex. sur la clé) : `CFrame.Angles(0, ±math.rad(85), 0)` dans le même repère (aile vers l'arrière, "
                            "le long du dos ; +85° à gauche, −85° à droite) ; voir la planche.",
                            "Réduire les mouvements : planer seulement (pas de battement), trajets plus lents. Pivot = entre les "
                            "pattes (repère `Feet`) pour se poser ; `Head` pour orienter le regard. Aucune collision."])


# =========================================================================================================== rendu
def render_lot(lot):
    def fn(sc, built, mdir):
        S._TXT_MAT.clear()   # materiau d'etiquette du lot precedent supprime par la remise a zero de la scene
        for b in built:
            S.preview_materials(root, b["objs"], extra_alpha={"GlassDark": 0.6})
        prev = bpy.data.collections.new("Preview")
        sc.collection.children.link(prev)
        ref = V.person(prev, 0.0, 0.0)
        tiles = S.render_tiles(sc, built, mdir, f"deb_{lot}_tmp", ref, res=(620, 480), samples=24)
        extra = []
        if lot == "reveil":
            extra = compose_tarp(sc, built, mdir, ref)
        if lot == "oiseau":
            extra = bird_poses(sc, built, mdir, ref)
        tiles += extra
        out = os.path.join(mdir, f"debut_{lot}_sheet.png")
        W_, H_ = S.save_grid(tiles, min(3, len(tiles)), out)
        print(f"SHEET debut_{lot}_sheet.png {W_}x{H_}", flush=True)
        for b in built:
            for o in b["objs"]:
                o.hide_render = o.name.endswith("_Anchor")
        return [f"assets/models/{CAT}/debut_{lot}_sheet.png"]
    return fn


def compose_tarp(sc, built, mdir, ref):
    """La bache posee sur le vrai panneau de piste (FBX du depot), et le panneau nu apres le reveil."""
    by = {b["spec"]["name"]: b for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    coll = bpy.data.collections.new("TarpCompose")
    sc.collection.children.link(coll)
    out = []
    try:
        sign = S.import_fbx_piece(root, "assets/models/signage/sign_piste_green.fbx", coll)
    except Exception as e:
        print("TARP_COMPOSE sans panneau :", e, flush=True)
        return out
    for o in sign:
        o.matrix_world = Matrix.Translation(Vector((-2.0 * V.U, 0, 0))) @ o.matrix_world
    cov = S.place_copy(by["MET_Wake_StartTarp"]["objs"], coll, loc=(-2.0, 0, 0))
    sign2 = [o.copy() for o in sign]
    for o in sign2:
        coll.objects.link(o)
        o.matrix_world = Matrix.Translation(Vector((4.0 * V.U, 0, 0))) @ o.matrix_world
    fall = S.place_copy(by["MET_Wake_StartTarp_Fallen"]["objs"], coll, loc=(4.0, -2.4, 0))
    for o in ref:
        o.location = (7.5 * V.U, 0, 0)
    p = os.path.join(mdir, "deb_reveil_tmp_compose.png")
    S.render_view(sc, (-4.0, -4.0, 0), (9.0, 2.0, 8.0), p, res=(620, 480), samples=24, direction=(0.55, 1.4, 0.45), lens=50)
    out.append(p)
    for o in cov + fall + sign + sign2:
        bpy.data.objects.remove(o)
    for o in ref:
        o.location = (0, 0, 0)
    return out


def bird_poses(sc, built, mdir, ref):
    """Battement (ailes relevees de 35 deg) et pose perchee (ailes repliees de 85 deg), par rotation autour des reperes."""
    b = built[0]
    info = b["info"]["markers"]
    out = []
    objs = b["objs"]
    base = {o.name: o.matrix_world.copy() for o in objs}
    for o in ref:
        o.location = (3.6 * V.U, 0, 0)
    for tag, rot in (("flap", lambda s: Matrix.Rotation(R(35) * -s, 4, "Y")),
                     ("perch", lambda s: Matrix.Rotation(R(85) * -s, 4, "Z"))):
        for o in objs:
            o.hide_render = o.name.endswith("_Anchor")
            o.matrix_world = base[o.name]
            for g, s in (("WingL", -1), ("WingR", 1)):
                if f"_{g}_" in o.name:
                    h = Vector(info[g][0]) * V.U
                    o.matrix_world = Matrix.Translation(h) @ rot(s) @ Matrix.Translation(-h) @ base[o.name]
        p = os.path.join(mdir, f"deb_oiseau_tmp_{tag}.png")
        S.render_view(sc, (-2.8, -2.0, 0), (4.4, 2.0, 5.0), p, res=(620, 480), samples=24, direction=(0.8, 1.2, 0.55), lens=50)
        out.append(p)
    for o in objs:
        o.matrix_world = base[o.name]
    for o in ref:
        o.location = (0, 0, 0)
    return out


def render_marcel_wrench(sc, built, mdir):
    """Apercu propre : vue 3/4 et vue de dessus, fond neutre clair, sans avatar ni texte."""
    objs = built[0]["objs"]
    for o in objs:
        key = o.name.rsplit("_", 1)[-1]
        o.hide_render = key == "Anchor"
        hx, _, rough, metal, *_ = K.PALETTE[key]
        m = V.simple_mat(f"M_{key}_preview", hx, rough)
        next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Metallic"].default_value = 0.55 * metal
        o.data.materials[0] = m
    S._scene_ready(sc, (1400, 800), 64)
    next(o for o in sc.objects if o.name == "Ground").data.materials[0] = V.simple_mat("M_Neutral", "F1F1EF", 1.0)
    sc.world.node_tree.nodes.get("Background").inputs["Color"].default_value = (*K.hex_rgb("E4E2DE"), 1.0)
    sc.world.node_tree.nodes.get("Background").inputs["Strength"].default_value = 0.55
    sun = next(o for o in sc.objects if o.type == "LIGHT")
    sun.data.energy, sun.data.angle, sun.rotation_euler = 2.3, R(12), (R(42), R(-12), R(-30))
    sun.data.color = K.hex_rgb("FFF6EA")
    for loc, power, size in (((-0.7, 0.35, 0.45), 1.0, 0.5), ((0.7, -0.5, 0.35), 1.2, 0.4)):   # lumieres d'appoint : biseaux
        ld = bpy.data.lights.new("Soft", "AREA")
        ld.energy, ld.size = power, size
        lo = bpy.data.objects.new("Soft", ld)
        lo.location = loc
        lo.rotation_euler = (-Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(lo)
    tiles = []
    for tag, d, zoom in (("34", (0.45, -1.15, 0.95), 1.45), ("top", (0.0, -0.001, 1.0), 1.5)):
        p = os.path.join(mdir, f"marcel_tmp_{tag}.png")
        S.render_view(sc, (-1.2, -0.45, 0), (1.2, 0.45, 0.28), p, res=(1400, 800), samples=64, direction=d, lens=60, zoom=zoom)
        tiles.append(p)
    W_, H_ = S.save_grid(tiles, 1, os.path.join(mdir, "marcel_wrench_preview.png"))
    print(f"PREVIEW marcel_wrench_preview.png {W_}x{H_}", flush=True)
    return [f"assets/models/{CAT}/marcel_wrench_preview.png"]


LOT_SPECS = {
    "cle_marcel": ("Clé de serrage de Marcel", [
        ("MET_Story_MarcelWrench", "Story", b_marcel_wrench, 900, "marcel_wrench", "Clé de Marcel")]),
    "souvenir": ("Souvenir de Steve : sa clé au ruban rouge", [
        ("MET_Story_SteveKey", "Story", b_key, 550, "steve_key", "Clé de Steve")]),
    "reveil": ("La station se réveille à chaque achat (technique 7)", [
        ("MET_Wake_StartTarp", "Wake", b_tarp, 600, "start_tarp", "Bâche du panneau de départ"),
        ("MET_Wake_StartTarp_Fallen", "Wake", b_tarp_fallen, 400, "start_tarp_fallen", "Bâche tombée"),
        ("MET_Wake_StationSign", "Wake", b_station_sign, 1200, "station_sign", "Enseigne de la station"),
        ("MET_Wake_SnowySteps", "Wake", b_steps, 800, "snowy_steps", "Escalier enneigé")]),
    "secrets": ("Secrets près du départ (technique 9)", [
        ("MET_Secret_FreshSnowman", "Secrets", b_snowman, 900, "fresh_snowman", "Bonhomme tout frais"),
        ("MET_Secret_Calendar", "Secrets", b_calendar, 300, "calendar", "Calendrier du guichet"),
        ("MET_Secret_PylonCarving", "Secrets", b_carving, 500, "pylon_carving", "Flocon gravé")]),
    "oiseau": ("Oiseau des montagnes qui guide (technique 4)", [
        ("MET_Animal_Chough", "Animals", b_chough, 600, "chough", "Chocard (oiseau guide)")]),
}

INTRO = {
    "cle_marcel": ["Commande du créateur (2026-12-18) : « une clé faite pour serrer un boulon », « modélise-la un petit peu mieux pour "
                   "qu'elle soit plus belle ». Marcel la donne au joueur pour resserrer le boulon rouillé du téléski ; elle remplace la "
                   "clé dorée de porte dans cette scène. Vue en main, en cinématique et en très gros plan.",
                   "Clé mixte : mâchoire ouverte en U inclinée de 15° (+X), anneau à trou hexagonal (−X), poignée de cuir, rivet de "
                   "laiton. Aucun texte ni marque. `MET_Story_SteveKey` n'est pas modifiée."],
    "souvenir": ["Commande : Studio Director (DEC-110, précision du créateur : **un seul** souvenir, la clé au ruban rouge) ; "
                 "`docs/reports/point-techniques-debut-2026-12-09.md` §1. Vieille clé à molette en laiton usé, ruban rouge noué au "
                 "manche (le rouge de l'écharpe de Steve). Revue 3 fois : cinématique plan 3 (Steve jeune serre le boulon), "
                 "réparation jouée (§2 : l'icône du bouton et le dernier boulon), cinématique plan 6 (les mains du joueur).",
                 "Posée sur une caisse existante (`MET_Prop_Crate_A`) devant le moteur du téléski : pas de nouvelle caisse."],
    "reveil": ["Commande : Studio Director, technique 7 de DEC-110 ; `docs/reports/point-techniques-debut-2026-12-09.md` §4 : "
               "« l'Art fournit la bâche, l'enseigne et les marches enneigées ». La forme sous la bâche est le panneau de piste "
               "**déjà importé** (`MET_Sign_Piste_<Couleur>`, 2,07 × 6,87 × 0,41 studs) : la bâche est faite à sa mesure, même "
               "pivot. Les autres réveils du tableau (volet de la location, voitures, Léa, perches, pièces rouillées) utilisent "
               "des modèles existants et le code."],
    "secrets": ["Commande : Studio Director, technique 9 de DEC-110 ; `docs/reports/point-techniques-debut-2026-12-09.md` §5 "
                "(liste à faire relire par le narrative designer). Modélisés ici : secrets 1 (bonhomme tout frais), 2 (calendrier "
                "arrêté) et 4 (flocon gravé au pylône).",
                "**Réutilisés sans nouveau modèle** (DEC-084) : secret 3 = `MET_Story_LanternBrass` (lanterne de laiton du lot J, "
                "repère `Handle` sur un clou ; fumée de mèche = ParticleEmitter du code) ; secret 5 = empreintes du guidage "
                "existantes (code), de la route jusqu'à la porte du vieux chalet."],
    "oiseau": ["Commande : Studio Director, technique 4 de DEC-110 (« un oiseau des montagnes qui guide, en plus du faisceau, "
               "sans toucher aux pas au sol »). Espèce : **chocard à bec jaune**, l'oiseau des cimes alpines (noir, bec jaune, "
               "pattes rouges) : silhouette lisible de loin sur la neige. ≈ 2 fois la taille réelle (envergure ≈ 5,8 studs). "
               "Ce n'est pas `MET_Animal_Birds` (mésanges et rouge-gorge de 0,14 m sur une branche, squelette) : trop petits pour guider."],
}
LIMITS = {
    "cle_marcel": ["Rien n'est importé ; aucune capture Studio. L'image de contrôle est un rendu Blender : l'acier `Metal` de Roblox "
                   "peut paraître plus sombre ou plus grenu, à juger dans Studio en qualité haute et basse.",
                   "Pas de texture : usure du cuir et de l'acier non peinte (couleurs unies, matières Roblox).",
                   "Le rivet n'est que sur le dessus (+Y Roblox) ; tenir la clé dessus vers la caméra.",
                   "Modèle petit et plat : FinishImport met à l'échelle sur la hauteur ; contrôler que X mesure bien 2,40 après import."],
    "souvenir": ["Rien n'est importé ; captures Studio (qualités haute et basse) à faire à l'import.",
                 "Vis moletée et rainures simplifiées (lisibilité de loin) ; reflet doré = effet du code (repère `Shine`)."],
    "reveil": ["Rien n'est importé.", "La bâche couvre la forme du panneau **vert** de la planche ; les 4 panneaux de piste ont la "
               "même taille (CATALOGUE), à vérifier sur le noir en Studio.",
               "L'enseigne n'a pas de PointLight (budget) : ampoules Neon seulement, le Lead peut en ajouter une au centre."],
    "secrets": ["Rien n'est importé.", "La liste des 5 secrets attend la relecture du narrative designer : si un secret change, "
                "le modèle peut changer aussi."],
    "oiseau": ["Rien n'est importé.", "Animation à coder (CFrame des ailes) : aucune Animation à envoyer.",
               "Plumage uni (SmoothPlastic noir) : pas de texture de plumes."],
}

for lot in LOTS:
    title, specs = LOT_SPECS[lot]
    if lot == "cle_marcel":
        S.register_keys(MARCEL_KEYS)
    SPECS = [dict(name=n, folder=f, builder=fn, budget=bud, file=fi, short=sh) for n, f, fn, bud, fi, sh in specs]
    V.run_pipeline(root, "model_debut_kit.py", lot, title, SPECS, render_fn=render_marcel_wrench if lot == "cle_marcel" else render_lot(lot), do_render=DO_RENDER,
                   fiche=dict(intro=INTRO[lot], limits=LIMITS[lot]), finish_title=f"kit du debut : {lot}", category=CAT,
                   fiche_prefix="import-debut", finish_prefix="finish_debut")
print("DEBUT_KIT_DONE", LOTS, flush=True)
