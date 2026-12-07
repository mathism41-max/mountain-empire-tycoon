# assets_p6.py : lot P6 (construction encadree, DEC-051, CONSTRUCTION_ENCADREE §6.1, REFONTE_UI §9.5 et §16.1).
# Proprietaire : art-blender-artist.
#  - plaque d'emplacement : la plaque d'Emile 8 x 8 de MET_Pad_Work (meme dalle, meme anneau Ring, memes lanternes)
#    + un petit pupitre de bois portant le plan d'Emile (papier creme cloue, traits de crayon). Le pupitre distingue
#    d'un coup d'oeil « choisir quoi construire ici » (Carre) de « acheter cet objet » (marcher dessus).
# Cotes en STUDS converties en metres (1 stud = 0,28 m). Avant (allee, cote lecture) : +Y Blender = -Z Roblox.
import math
import bmesh
from mathutils import Vector
from met_kit import asset, R, STUD
from assets_p5 import emile_pad, triangulate, m, PAD_NOTES

U = STUD

# --- pupitre (studs, repere Blender) ---------------------------------------------------------------------
TILT = 55.0            # inclinaison du plateau par rapport a l'horizontale (lisible debout ET depuis la camera a 55 deg)
LY = -2.40             # pied du pupitre : au milieu du bord arriere, entre les deux lanternes, dans l'anneau
BW, BH, BT = 2.40, 1.70, 0.14   # plateau : largeur, hauteur (le long de la pente), epaisseur
B_LOW = 2.30           # hauteur du bord bas du plateau (z, depuis le dessous de la dalle)
PW, PH = 2.08, 1.40    # feuille (papier)
P_V0 = 0.06            # decalage de la feuille vers le haut du plateau
P_T = 0.03             # epaisseur de la feuille
LIFT = 0.025           # traits de crayon au-dessus du papier (evite le scintillement)
SKEW = R(1.5)          # dessin un peu de travers sur la feuille (fait main)


def frame():
    t = R(TILT)
    n = Vector((0.0, math.sin(t), math.cos(t)))      # normale du plateau (vers l'avant et le haut)
    up = Vector((0.0, -math.cos(t), math.sin(t)))    # haut de la pente (vers l'arriere)
    x = Vector((1.0, 0.0, 0.0))
    c = Vector((0.0, LY, B_LOW + BH / 2 * math.sin(t)))  # centre de la face avant du plateau
    return t, c, x, up, n


def lectern(a):
    t, C, X, UP, N = frame()
    rot = (-t, 0.0, 0.0)   # axe Z local -> N, axe Y local -> bas de la pente
    P = lambda u, v, w: C + X * u + UP * v + N * w

    # pied en croix pose sur les planches (dessus du bois z ~ 0,40), deux jambes de force avant/arriere
    a.box("Timber", m(1.50, 0.24, 0.16), m(0, LY, 0.46))
    a.box("Timber", m(0.24, 1.50, 0.16), m(0, LY, 0.46))
    for s in (-1, 1):
        ang = math.atan2(0.85, 0.62)
        L = math.hypot(0.62, 0.85)
        a.box("Timber", m(0.14, L, 0.12), m(0, LY + s * 0.41, 0.54 + 0.85 / 2), rot=(-s * ang, 0, 0))
    # poteau et tete en coin (le plateau incline repose dessus)
    back = C - N * BT   # point de la face arriere du plateau, au centre
    zplane = lambda y: back.z - math.tan(t) * (y - back.y)
    y0, y1 = back.y - 0.17, back.y + 0.17
    ztop = zplane(y1) - 0.20
    a.box("Timber", m(0.30, 0.30, ztop - 0.38), m(0, back.y, (ztop + 0.38) / 2))
    prof = [(y0, ztop), (y1, ztop), (y1, zplane(y1) + 0.03), (y0, zplane(y0) + 0.03)]
    a.prism("Timber", [(x * U, z * U) for x, z in prof], 0.34 * U, (0, 0, 0), rot=(0, 0, R(90)))
    # plateau (chanfreine), rebord bas qui tient la feuille
    a.box("Timber", m(BW, BH, BT), m(*P(0, 0, -BT / 2)), rot=rot, bevel=0.03 * U)
    a.box("Timber", m(BW, 0.12, 0.24), m(*P(0, -BH / 2 + 0.02, 0.07)), rot=rot)
    # feuille creme, clouee aux 4 coins (clous en fer, tete pyramidale)
    a.box("Paper", m(PW, PH, P_T), m(*P(0, P_V0, P_T / 2)), rot=rot)
    for su in (-1, 1):
        for sv in (-1, 1):
            a.cone("Iron", 0.05 * U, 0.035 * U, m(*P(su * (PW / 2 - 0.08), P_V0 + sv * (PH / 2 - 0.08), P_T)), rot=rot,
                   seg=4, twist=R(45), smooth=False)
    pencil_drawing(a, P, N)
    return C, N, t


def pencil_drawing(a, P, N):
    """Plan d'Emile au crayon : cadre a traits debordants (geste d'architecte), petite montagne (embleme, coin haut
    gauche), cercle de l'emplacement (comme les cercles au crayon du carnet, K3) avec 4 reperes, cote sous le cercle,
    cartouche et 2 lignes d'ecriture (aucun texte). Le centre du cercle reste libre pour le pictogramme de la famille
    (SurfaceGui pose par le code). Surfaces ouvertes, faces orientees vers N a la main (keep_normals)."""
    bm = a.bm("Pencil")
    cs, sn = math.cos(SKEW), math.sin(SKEW)
    w_ = P_T + LIFT

    def to3(u, v):
        # u = droite du lecteur, qui regarde vers -Y : sa droite est -X (Blender comme Roblox, aucun miroir a l'export)
        uu, vv = u * cs - v * sn, u * sn + v * cs
        return Vector(m(*P(-uu, P_V0 + vv, w_)))

    def quad(pts):
        vs = [bm.verts.new(to3(u, v)) for u, v in pts]
        f = bm.faces.new(vs)
        f.normal_update()
        if f.normal.dot(N) < 0:
            f.normal_flip()

    def stroke(pts, w, closed=False):
        """Polyligne a onglets (largeur w, studs, repere de la feuille)."""
        n = len(pts)
        left, right = [], []
        for i in range(n):
            p = Vector(pts[i])
            if closed:
                d0 = (p - Vector(pts[i - 1])).normalized()
                d1 = (Vector(pts[(i + 1) % n]) - p).normalized()
            else:
                d0 = (p - Vector(pts[i - 1])).normalized() if i > 0 else (Vector(pts[1]) - p).normalized()
                d1 = (Vector(pts[i + 1]) - p).normalized() if i < n - 1 else d0
            tg = (d0 + d1).normalized() if (d0 + d1).length > 1e-6 else d1
            nn = Vector((-tg.y, tg.x))
            k = w / 2 / max(0.4, nn.dot(Vector((-d1.y, d1.x))))
            left.append(p + nn * k)
            right.append(p - nn * k)
        segs = n if closed else n - 1
        for i in range(segs):
            j = (i + 1) % n
            quad([tuple(right[i]), tuple(right[j]), tuple(left[j]), tuple(left[i])])

    def line(p0, p1, w):
        stroke([p0, p1], w)

    # cadre, traits qui se croisent aux coins
    bx, by, ov = 0.90, 0.56, 0.06
    line((-bx - ov, by), (bx + ov, by), 0.035)
    line((-bx - ov, -by), (bx + ov, -by), 0.035)
    line((-bx, -by - ov), (-bx, by + ov), 0.035)
    line((bx, -by - ov), (bx, by + ov), 0.035)
    # petite montagne (embleme, coin haut gauche)
    stroke([(-0.82, 0.30), (-0.70, 0.45), (-0.62, 0.37), (-0.50, 0.50), (-0.36, 0.30)], 0.03)
    # cercle de l'emplacement : un peu plus d'un tour, rayon qui derive (trace a main levee)
    cx, cy = 0.0, 0.03
    seg = 22
    ring = []
    for i in range(seg + 1):
        f = i / seg
        ang = R(100) + f * R(380)
        r = 0.355 + 0.03 * f
        ring.append((cx + r * math.cos(ang), cy + r * math.sin(ang)))
    stroke(ring, 0.05)
    for ang in (0, 90, 180, 270):  # reperes qui traversent le cercle
        c_, s_ = math.cos(R(ang)), math.sin(R(ang))
        line((cx + 0.29 * c_, cy + 0.29 * s_), (cx + 0.47 * c_, cy + 0.47 * s_), 0.03)
    # cote sous le cercle (ligne + 2 traits d'extremite)
    yc = -0.45
    line((-0.38, yc), (0.38, yc), 0.025)
    line((-0.38, yc - 0.06), (-0.38, yc + 0.06), 0.025)
    line((0.38, yc - 0.06), (0.38, yc + 0.06), 0.025)
    # cartouche (bas droit) et lignes d'ecriture (haut droit), sans texte
    stroke([(0.56, -0.38), (0.84, -0.38), (0.84, -0.52), (0.56, -0.52)], 0.025, closed=True)
    line((0.60, -0.45), (0.78, -0.45), 0.02)
    line((0.50, 0.46), (0.82, 0.46), 0.025)
    line((0.50, 0.38), (0.72, 0.38), 0.025)
    return (cx, cy)


SPOT_NOTES = [
    "Plaque d'emplacement (construction encadrée, DEC-051 ; `CONSTRUCTION_ENCADREE` §4.3 et §6.1, `REFONTE_UI` §9.5) : "
    "la plaque d'Émile 8 × 8 de `MET_Pad_Work` (même dalle, même anneau `_Ring`, mêmes 2 lanternes) **plus un pupitre** qui porte "
    "le plan d'Émile. Marcher dessus n'achète rien : l'invite dit `[Carré] Construire ici`. Aucun texte modélisé, aucun « ALPIKA ».",
    "**Pupitre** : au milieu du bord **arrière** (−Y Blender = +Z Roblox), entre les deux lanternes, plateau incliné à 55° tourné "
    "vers l'avant (l'allée). Écart assumé avec « au centre » de la spec : le centre de la dalle reste libre pour s'y tenir "
    "(le pupitre est solide) et le joueur arrive face au plan. Pièces : `_Timber` (pied en croix, poteau, plateau, rebord), "
    "`_Paper` (feuille crème), `_Pencil` (traits), clous dans `_Iron`.",
    "**Couleur du papier** : crème #EDE3CF (demande du Studio Director). La spec dit « feuille bleu-gris » : si le créateur la "
    "préfère, le code pose simplement `_Paper.Color` (par exemple #6E7F96) et `_Pencil.Color` = #F2F2EE (traits blancs de calque).",
    "**Pictogramme de la famille** : pas modélisé (une seule maquette pour toutes les familles). Le centre du cercle au crayon est "
    "libre : le code pose une Part transparente sur le plan du papier (repère `feuille` ci-dessous) avec un SurfaceGui "
    "Face = Front et l'icône dessinée en traits gris. Ne pas mettre le SurfaceGui sur `_Paper` : une MeshPart place le "
    "SurfaceGui sur sa boîte englobante (horizontale), pas sur la feuille inclinée.",
    "États (ceux des plaques d'achat, `PadRules`) : `_Ring` Pine #6EE09A qui respire si disponible, Or #FFC857 si trop cher ; "
    "pas de plaque si rien n'est constructible ici (pas d'état « verrouillée » à afficher). `_WoodLight` : #8A5A34 (à construire), "
    "puis la plaque s'enfonce avec son pupitre (même animation que les plaques d'achat). Le pupitre dépasse de la neige de "
    "3,4 studs et les lanternes de 5,3 : si l'enfoncement reste court, finir par un fondu (Transparency), comme pour les lanternes "
    "de la plaque d'achat.",
    "**Orientation** : LookVector (−Z Roblox) vers **l'allée**, dos à l'emplacement : le joueur qui arrive par l'allée lit le plan. "
    "PrimaryPart = `_WoodLight` (centre de la dalle, inchangé par rapport à `MET_Pad_Work`).",
    "Lanternes, PointLight et pose : identiques à `MET_Pad_Work` (voir les notes reprises ci-dessous).",
] + PAD_NOTES[1:]


@asset("pad_spot", "P6", "pads", "MET_Pad_Spot_A", "Plaque d'emplacement (8 × 8 studs, pupitre au plan d'Émile)", budget=1500,
       origin="centre du dessous de la dalle (0,25 stud sous la neige une fois posée)", notes=SPOT_NOTES)
def pad_spot(a):
    a.keep_normals = {"Pencil"}
    emile_pad(a, S=8.0, n_planks=8, leg=1.5, bw=0.50, rw=0.45, lantern_corners=[(-1, -1), (1, -1)], seed=508, finish=False)
    C, N, t = lectern(a)
    triangulate(a)
    # repere de la feuille pour le SurfaceGui du pictogramme (axes Roblox : x, y = z Blender, z = -y Blender)
    UP = Vector((0.0, -math.cos(t), math.sin(t)))
    pc = C + UP * P_V0 + N * (P_T + LIFT + 0.03 + 0.025)  # Part de 0,05 : son dos est 0,03 au-dessus des traits
    cc = C + UP * (P_V0 + 0.03) + N * (P_T + LIFT + 0.03 + 0.025)
    fr = lambda x, sign=False: (f"{x:+.2f}" if sign else f"{x:.2f}").replace(".", ",")
    rb = lambda v: f"({fr(v.x, True)} ; {fr(v.z, True)} ; {fr(-v.y, True)})"
    a.meta["feuille"] = (f"Part transparente de {fr(PW)} × {fr(PH)} × 0,05 studs (CanCollide/CanQuery/CanTouch false), "
                         f"centre Roblox {rb(pc)} depuis le centre du dessous de la dalle, orientation "
                         f"`CFrame.Angles(math.rad({90 - TILT:g}), 0, 0)` (LookVector = normale du papier), SurfaceGui Face = Front")
    a.meta["cercle du plan"] = (f"centre Roblox {rb(cc)} (0,03 stud plus haut que le centre de la feuille, dans son plan), "
                                f"rayon intérieur ≈ 0,33 stud : pictogramme de 0,55 × 0,55 stud au plus")
    top = C + UP * (BH / 2)
    a.meta["pupitre"] = (f"pied à Roblox (0 ; 0,40 ; {fr(-LY, True)}) ; plateau {fr(BW)} × {fr(BH)} studs incliné à {TILT:g}° ; "
                         f"bord haut à {fr(top.z)} studs au-dessus du dessous de la dalle")
