# assets_p5.py : lot P5 (refonte, DEC-050, Art Bible §29). Proprietaire : art-blender-artist.
#  - plaques d'achat d'Emile (planche 50) : dalle carree de planches cerclee de fer, coins rivetes, anneau d'etat
#    separe (Neon, couleur posee par le code), lanterne sur poteau (1 pour le petit plus, 2 pour le chantier) ;
#  - empreinte de guidage (1,1 x 1,8 studs) avec contour Nuit, fleche de fin ;
#  - couvre-chefs du personnel (planche 44) : casque, bonnet (crayon de Lea a part), masque de ski.
# Toutes les cotes sont ecrites en STUDS puis converties en metres (1 stud = 0,28 m), comme le reste du kit.
# Avant (porte, cote lecture) : +Y Blender = -Z Roblox (LookVector).
import math, random
import bmesh
from mathutils import Vector
from met_kit import asset, R, STUD

U = STUD


def m(*v):
    """studs -> metres"""
    return tuple(x * U for x in v)


def triangulate(a):
    """Tout en triangles : Roblox recoit exactement la triangulation mesuree (polygones concaves compris)."""
    for bm in a.bms.values():
        bm.normal_update()  # sans normales a jour, la decoupe des polygones concaves (L, fleche) se fait de travers
        bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="EAR_CLIP")


def ccw(poly):
    area = sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1]
               for i in range(len(poly)))
    return poly if area > 0 else list(reversed(poly))


def slab(a, key, poly, z0, z1, bottom=True, smooth=False):
    """Polygone 2D (studs, plan XY) extrude de z0 a z1 (studs). Faces orientees vers l'exterieur."""
    poly = ccw(poly)
    bm = a.bm(key)
    b = [bm.verts.new(Vector(m(x, y, z0))) for x, y in poly]
    t = [bm.verts.new(Vector(m(x, y, z1))) for x, y in poly]
    fs = [bm.faces.new(t)]
    if bottom:
        fs.append(bm.faces.new(list(reversed(b))))
    n = len(poly)
    for i in range(n):
        j = (i + 1) % n
        fs.append(bm.faces.new((b[i], b[j], t[j], t[i])))
    for f in fs:
        f.smooth = smooth


def square_ring(a, key, ho, hi, z0, z1):
    """Cadre carre (anneau) : demi-cote exterieur ho, interieur hi (studs), de z0 a z1."""
    bm = a.bm(key)
    sq = [(-1, -1), (1, -1), (1, 1), (-1, 1)]  # CCW vu de dessus
    ob = [bm.verts.new(Vector(m(ho * x, ho * y, z0))) for x, y in sq]
    ot = [bm.verts.new(Vector(m(ho * x, ho * y, z1))) for x, y in sq]
    ib = [bm.verts.new(Vector(m(hi * x, hi * y, z0))) for x, y in sq]
    it = [bm.verts.new(Vector(m(hi * x, hi * y, z1))) for x, y in sq]
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((ot[i], ot[j], it[j], it[i]))   # dessus
        bm.faces.new((ob[j], ob[i], ib[i], ib[j]))   # dessous
        bm.faces.new((ob[i], ob[j], ot[j], ot[i]))   # flanc exterieur
        bm.faces.new((ib[j], ib[i], it[i], it[j]))   # flanc interieur


def offset_poly(poly, d):
    """Decalage vers l'exterieur d'un polygone CCW (onglets aux sommets)."""
    poly = ccw(poly)
    n = len(poly)
    out = []
    for i in range(n):
        p0, p1, p2 = Vector(poly[i - 1]), Vector(poly[i]), Vector(poly[(i + 1) % n])
        e1, e2 = (p1 - p0).normalized(), (p2 - p1).normalized()
        n1, n2 = Vector((e1.y, -e1.x)), Vector((e2.y, -e2.x))
        nn = (n1 + n2).normalized()
        k = d / max(0.35, nn.dot(n1))
        q = p1 + nn * k
        out.append((q.x, q.y))
    return out


# =========================================================================================================
# PLAQUES D'ACHAT D'EMILE
PAD_NOTES = [
    "Plaque d'Émile (planche 50, DEC-050, Art Bible §29) : dalle **carrée** de planches cerclée de fer, coins rivetés, "
    "anneau d'état en retrait du bord, lanterne sur poteau. Texte, icône, prix et tampon « Émile » : SurfaceGui sur la face "
    "du dessus de `_WoodLight` (aucun texte modélisé, aucun « ALPIKA »).",
    "**Pose** : le bas du modèle (min Z = 0) est **0,25 stud sous la neige** : le dessus du bois sort de 0,15 stud, le "
    "cadre de fer de 0,19 stud, le poteau de 4 studs. Cette jupe cache les petits creux du terrain.",
    "**États (couleurs posées localement par le client, aucune SurfaceAppearance)** — `_WoodLight` : verrouillée #7C879B, "
    "à acheter #8A5A34, achetée #B9824F ; `_Ring` (Neon) : masqué (Transparency 1) si verrouillée, Or #FFC857 à 0,6 si trop "
    "cher, `Pine` #6EE09A qui respire (0,1 ↔ 0,35, 1,6 s) si disponible, `Lantern` #FFB65C opaque pendant le maintien ; "
    "`_Light` : Neon #FFB65C allumée, Glass #2B3A4F éteinte.",
    "L'anneau est fait de 4 bandes qui s'engagent sous les coins de fer : il ne se voit qu'entre les coins, comme sur la planche (liseré sur chaque bord).",
    "Une seule `PointLight` par plaque (#FFB65C, portée 12, luminosité 1,5), seulement pour « disponible » et « maintien » : "
    "la parenter à `_Light` (petit plus) ou à une Attachment au point indiqué dans les repères (chantier).",
    "PadService : cloner ce modèle (ReplicatedStorage) au lieu de la Part « Plate » ; PrimaryPart = `_WoodLight` (centre de "
    "la dalle). PadGuide : rayon « sur la plaque » = demi-côté + 1 (4 studs petit plus, 5 studs chantier).",
]


def lantern(a, cx, cy, meta_key):
    """Lanterne d'Emile sur poteau de bois (studs). Le poteau part de z = 0 (0,25 sous la neige) : 4 studs visibles."""
    a.box("Timber", m(0.40, 0.40, 4.25), m(cx, cy, 2.125))                       # poteau
    a.box("Timber", m(0.56, 0.56, 0.08), m(cx, cy, 4.29))                        # chapeau du poteau
    a.box("Cage", m(0.45, 0.45, 0.12), m(cx, cy, 3.70))                          # collier de fer
    a.box("Cage", m(0.72, 0.72, 0.07), m(cx, cy, 4.365))                         # socle de la lanterne
    a.box("Light", m(0.52, 0.52, 0.62), m(cx, cy, 4.71))                         # verre (Neon allumee / Glass eteinte)
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("Cage", m(0.08, 0.08, 0.62), m(cx + sx * 0.30, cy + sy * 0.30, 4.71))  # montants
    a.box("Cage", m(0.78, 0.78, 0.06), m(cx, cy, 5.05))                          # couvercle
    a.cone("Cage", 0.56 * U, 0.30 * U, m(cx, cy, 5.08), seg=4, twist=R(45), smooth=False)  # toit pyramidal
    a.box("Cage", m(0.07, 0.30, 0.22), m(cx, cy, 5.45))                          # anse
    a.meta[meta_key] = (f"centre du verre (PointLight) à x = {cx:+.2f}, y = {cy:+.2f}, z = 4,71 studs (Blender) "
                        f"= Roblox ({cx:+.2f} ; 4,71 ; {-cy:+.2f}) depuis le centre du dessous de la dalle").replace(".", ",")


def emile_pad(a, S, n_planks, leg, bw, rw, lantern_corners, seed, finish=True):
    """finish=False : ne triangule pas (une variante ajoute ses pieces puis appelle triangulate, voir assets_p6)."""
    h = S / 2.0
    fw = 0.25           # largeur du cadre de fer
    hi = h - fw         # demi-cote interieur (planches)
    rnd = random.Random(seed)
    # bois : fond plein + planches (un leger jeu entre elles se lit comme des joints)
    a.box("WoodLight", m(2 * hi - 0.02, 2 * hi - 0.02, 0.30), m(0, 0, 0.15))
    pitch = 2 * hi / n_planks
    for k in range(n_planks):
        yc = -hi + pitch * (k + 0.5)
        w = pitch - 0.07
        top = 0.40 + rnd.uniform(-0.012, 0.012)
        tilt = (R(rnd.uniform(-0.6, 0.6)), 0, 0)
        if rnd.random() < 0.4:  # planche en deux morceaux (about)
            xs = rnd.uniform(-hi * 0.45, hi * 0.45)
            for x0, x1 in ((-hi + 0.01, xs - 0.03), (xs + 0.03, hi - 0.01)):
                t2 = top + rnd.uniform(-0.01, 0.01)
                a.box("WoodLight", m(x1 - x0, w, 0.12), m((x0 + x1) / 2, yc, t2 - 0.06), rot=tilt)
        else:
            a.box("WoodLight", m(2 * hi - 0.02, w, 0.12), m(0, yc, top - 0.06), rot=tilt)
    # cadre de fer (cerclage), un peu plus haut que le bois
    square_ring(a, "Iron", h, hi, 0.0, 0.44)
    # coins en equerre (dessus et flancs), legerement debordants
    e = 0.04
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx, cy = sx * (h + e), sy * (h + e)
            loc = [(0, 0), (leg, 0), (leg, bw), (bw, bw), (bw, leg), (0, leg)]
            poly = [(cx - sx * u, cy - sy * v) for u, v in loc]
            slab(a, "Iron", poly, 0.12, 0.50)
            for u, v in ((bw / 2, bw / 2), (leg - 0.17, bw / 2), (bw / 2, leg - 0.17)):
                a.cone("Iron", 0.075 * U, 0.05 * U, m(cx - sx * u, cy - sy * v, 0.50), seg=4, twist=R(45),  # tete de rivet (pyramide basse)
                       smooth=False)
    # anneau d'etat : 4 bandes en retrait de 0,3 du bord, 0,05 au-dessus du bois, entre les coins de fer
    # (elles s'engagent de 0,05 sous chaque coin : liseré continu d'un coin a l'autre, comme sur la planche 50)
    ln = S - 2 * leg + 0.10
    off = h - 0.30 - rw / 2
    for sx, sy in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        size = (ln, rw, 0.08) if sx == 0 else (rw, ln, 0.08)
        a.box("Ring", m(*size), m(sx * off, sy * off, 0.41))
    # lanternes hors de la dalle, a 0,8 stud du coin (diagonale)
    d = 0.8 / math.sqrt(2)
    for i, (sx, sy) in enumerate(lantern_corners):
        lantern(a, sx * (h + d), sy * (h + d), "lanterne" + ("" if len(lantern_corners) == 1 else f" {i + 1}"))
    a.meta["dalle"] = (f"{S:g} × {S:g} studs ; dessus du bois z ≈ 0,40, dessus du cadre z = 0,44, coins z = 0,50 (+ rivets 0,05) ; "
                       f"bois (SurfaceGui, face Top de `_WoodLight`) {2 * hi:.2f} × {2 * hi:.2f} studs").replace(".", ",")
    a.meta["anneau"] = (f"4 bandes de {ln:.2f} × {rw:.2f} studs entre les coins (bord extérieur à 0,30 du bord de la dalle), "
                        f"dessus à z = 0,45 ; visible sur {S - 2 * leg:.1f} studs par côté").replace(".", ",")
    if finish:
        triangulate(a)


@asset("pad_small", "P5", "pads", "MET_Pad_Small", "Plaque d'Émile, petit plus (6 × 6 studs)", budget=650,
       origin="centre du dessous de la dalle (0,25 stud sous la neige une fois posée)",
       notes=PAD_NOTES + ["Petit plus (`Small`) : 1 lanterne au coin **arrière droit** vu de l'avant (−X, −Y Blender = −X, +Z Roblox), "
                          "à 0,8 stud du coin, hors de la dalle. Budget : dalle ≤ 400 + lanterne ≤ 250."])
def pad_small(a):
    emile_pad(a, S=6.0, n_planks=6, leg=1.2, bw=0.42, rw=0.35, lantern_corners=[(-1, -1)], seed=506)


@asset("pad_work", "P5", "pads", "MET_Pad_Work", "Plaque d'Émile, chantier (8 × 8 studs)", budget=1000,
       origin="centre du dessous de la dalle (0,25 stud sous la neige une fois posée)",
       notes=PAD_NOTES + ["Chantier (`Work`) : 2 lanternes aux coins **arrière** (−Y Blender = +Z Roblox), hors de la dalle. "
                          "`_Light` regroupe les 2 verres : une seule PointLight à poser sur une Attachment (repères), "
                          "ou au centre de `_Light` (entre les deux lanternes, à 4,71 studs). Budget : dalle ≤ 500 + 2 lanternes ≤ 250."])
def pad_work(a):
    emile_pad(a, S=8.0, n_planks=8, leg=1.5, bw=0.50, rw=0.45, lantern_corners=[(-1, -1), (1, -1)], seed=508)


# =========================================================================================================
# GUIDAGE : EMPREINTE ET FLECHE
SOLE = [(0.38, -0.12), (0.52, 0.20), (0.55, 0.45), (0.48, 0.70), (0.30, 0.86), (0.0, 0.90),
        (-0.30, 0.86), (-0.48, 0.70), (-0.55, 0.45), (-0.52, 0.20), (-0.38, -0.12), (0.0, -0.17)]
HEEL = [(0.36, -0.30), (0.40, -0.55), (0.32, -0.80), (0.0, -0.90), (-0.32, -0.80), (-0.40, -0.55), (-0.36, -0.30)]
OUTLINE = [(0.52, 0.20), (0.55, 0.45), (0.48, 0.70), (0.30, 0.86), (0.0, 0.90), (-0.30, 0.86), (-0.48, 0.70),
           (-0.55, 0.45), (-0.52, 0.20), (-0.42, -0.21), (-0.40, -0.55), (-0.32, -0.80), (0.0, -0.90), (0.32, -0.80),
           (0.40, -0.55), (0.42, -0.21)]
GUIDE_NOTES = [
    "Guidage (Art Bible §29, fiche §A.6) : `_Glow` en Neon `Glow` #6FD0FF (cyan de la charte, distinct du bleu des pistes) ; "
    "`_Night` = contour #1B2A4E en SmoothPlastic, **Transparency 0,4 posée par le code** (le script de palette ne la règle pas). "
    "Contraste du contour sur la neige ≈ 13:1.",
    "Pose : à plat, bas du modèle à +0,05 stud au-dessus de la neige (ou au ras si le terrain est irrégulier). Le dessus de "
    "`_Glow` est à 0,08 stud, celui du contour à 0,06 (0,02 plus bas, 0,15 plus large). Pas de face de dessous (jamais vue).",
    "Orientation : la pointe (orteils ou flèche) vers +Y Blender = **−Z Roblox (LookVector)** : `CFrame.lookAt(pos, cible)`.",
    "Vague de brillance et fondu : uniquement par `Transparency` de `_Glow` (boucle existante à 10 Hz), aucun Tween par empreinte.",
]


@asset("pad_footprint", "P5", "pads", "MET_Pad_Footprint_A", "Empreinte de guidage (1,1 × 1,8 studs)", budget=100,
       collide_all=False, origin="au sol, au centre de l'empreinte",
       notes=GUIDE_NOTES + [
           "Semelle et talon séparés (lecture « chaussure ») ; forme **symétrique** : la même empreinte sert au pied gauche et "
           "au pied droit (une MeshPart ne se met pas en miroir), le quinconce ±0,6 suffit à lire la marche.",
           "Budget : `_Glow` ≤ 60 (fiche §A.5), contour en plus ; 18 empreintes ≈ 1 800 triangles côté client, seulement pendant le Réveil."])
def pad_footprint(a):
    a.recalc = False
    slab(a, "Glow", SOLE, 0.02, 0.08, bottom=False)
    slab(a, "Glow", HEEL, 0.02, 0.08, bottom=False)
    slab(a, "Night", offset_poly(OUTLINE, 0.15), 0.0, 0.06, bottom=False)
    triangulate(a)


ARROW = [(0.30, -1.10), (0.30, 0.10), (0.80, 0.10), (0.0, 1.10), (-0.80, 0.10), (-0.30, 0.10), (-0.30, -1.10)]


@asset("pad_guide_arrow", "P5", "pads", "MET_Pad_GuideArrow_A", "Flèche de fin de guidage (vers la plaque)", budget=80,
       collide_all=False, origin="au sol, au centre de la flèche",
       notes=GUIDE_NOTES + ["Remplace la dernière empreinte avant la plaque. Budget : `_Glow` ≤ 40 (fiche §A.5) + contour ≤ 40."])
def pad_guide_arrow(a):
    a.recalc = False
    slab(a, "Glow", ARROW, 0.02, 0.08, bottom=False)
    slab(a, "Night", offset_poly(ARROW, 0.15), 0.0, 0.06, bottom=False)
    triangulate(a)


# =========================================================================================================
# COUVRE-CHEFS DU PERSONNEL (planche 44)
# Repere commun : centre de la tete R15 (Head 1,2 x 1,2 x 1,2 studs) en (0, 0, Z0). HatAttachment de la tete R15 :
# (0 ; 0,6 ; 0) depuis son centre. Les trois accessoires partagent ce repere : casque et masque s'alignent.
Z0 = 1.0
HEAD_TOP = 0.6

HEAD_NOTES = [
    "Accessoire de PNJ R15 (fiche §B) : couleur du corps par `BodyColors`, **un couvre-chef par métier**. Repère commun aux 3 "
    "accessoires : tête R15 de 1,2 × 1,2 × 1,2 studs ; ils s'emboîtent (casque + masque) sans réglage.",
    "**Montage en Accessory** (Studio Director, après import et palette) : créer un `Accessory`, y mettre la MeshPart « poignée » "
    "renommée `Handle`, ajouter dans `Handle` une `Attachment` nommée **`HatAttachment`** à la position donnée dans les repères ; "
    "souder les autres MeshParts à `Handle` (WeldConstraint) ; toutes les pièces **Anchored = false**, Massless = true, "
    "CanCollide/CanTouch/CanQuery = false (le script de palette ancre tout : décocher Anchored ensuite).",
    "Variante sans Accessory (PNJ fixes) : souder les pièces à `Head` avec le décalage « centre de la poignée depuis le centre de la tête ».",
    "Ajustement : l'ajustement sur la vraie tête des PNJ (R15 par défaut, HeadScale) n'est **pas vérifié** ; si besoin, "
    "agrandir toutes les pièces du même facteur (Size) et la position de l'Attachment avec.",
]


def handle_meta(a, key, extra=None):
    bm = a.bms[key]
    xs = [v.co.x for v in bm.verts]; ys = [v.co.y for v in bm.verts]; zs = [v.co.z for v in bm.verts]
    c = Vector(((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, (min(zs) + max(zs)) / 2)) / U
    top = Vector((0, 0, Z0 + HEAD_TOP))
    att = top - c
    rel = c - Vector((0, 0, Z0))
    fmt = lambda v: f"({v.x:+.3f} ; {v.z:+.3f} ; {-v.y:+.3f})".replace(".", ",")
    a.meta["poignée"] = f"`{a.name}_{key}` (renommée `Handle`)"
    a.meta["HatAttachment (Position dans Handle, studs, axes Roblox)"] = fmt(att)
    a.meta["centre de la poignée depuis le centre de la tête (soudure à Head, studs, axes Roblox)"] = fmt(rel)
    if extra:
        a.meta.update(extra)


def ell(rx, ry, rz, th, ph, grow=0.0):
    p = Vector((rx * math.sin(th) * math.cos(ph), ry * math.sin(th) * math.sin(ph), rz * math.cos(th)))
    return p * (1 + grow)


HELMET_R = (0.75, 0.78, 0.76)  # demi-axes de la calotte (studs) : tete 0,6 + 0,15 de coque


def helmet_theta(ph):
    s = math.sin(ph)  # +1 = avant (+Y), -1 = arriere
    return R(100 - 25 * max(s, 0.0) ** 1.2 + 10 * max(-s, 0.0))


@asset("char_helmet", "P5", "characters", "MET_Char_Helmet_A", "Casque de ski du personnel", budget=300, collide_all=False,
       origin="repère de tête (centre de la tête à 1 stud au-dessus de z = 0)",
       notes=HEAD_NOTES + [
           "Coque `_Red` recolorée par le code : pisteur `Red` #C8282E (variante `Roof` #3B3F46), moniteur `PisteBlue` #2F6FD6, "
           "conducteur de dameuse `Roof` #3B3F46. Liseré et bord `_Rubber` #1C1C1E.",
           "Couvre le haut du front (bord avant à +0,19 stud du centre de la tête : les yeux restent visibles), les oreilles et la nuque.",
           "Masque : ajouter `MET_Char_Goggles_A` (même repère) pour le moniteur et le conducteur."])
def char_helmet(a):
    a.recalc = False
    rx, ry, rz = HELMET_R
    seg, rings = 16, 5
    bm = a.bm("Red")
    z0 = Vector(m(0, 0, Z0))
    phis = [2 * math.pi * i / seg for i in range(seg)]
    pole = bm.verts.new(z0 + Vector(m(0, 0, rz)))
    grid = []
    for k in range(1, rings + 1):
        grid.append([bm.verts.new(z0 + ell(rx, ry, rz, helmet_theta(ph) * k / rings, ph) * U) for ph in phis])
    fs = []
    for i in range(seg):
        j = (i + 1) % seg
        fs.append(bm.faces.new((pole, grid[0][i], grid[0][j])))
    for k in range(rings - 1):
        for i in range(seg):
            j = (i + 1) % seg
            fs.append(bm.faces.new((grid[k][i], grid[k + 1][i], grid[k + 1][j], grid[k][j])))
    for f in fs:
        f.smooth = True
    # liseré de caoutchouc au bord + rebord (epaisseur de la coque)
    rb = a.bm("Rubber")
    up = [rb.verts.new(z0 + ell(rx, ry, rz, helmet_theta(ph) - R(9), ph, 0.02) * U) for ph in phis]
    lo = [rb.verts.new(z0 + ell(rx, ry, rz, helmet_theta(ph), ph, 0.02) * U) for ph in phis]
    inn = []
    for ph in phis:
        p = ell(rx, ry, rz, helmet_theta(ph), ph)
        q = Vector((p.x * 0.86, p.y * 0.86, p.z + 0.02))
        inn.append(rb.verts.new(z0 + q * U))
    fs = []
    for i in range(seg):
        j = (i + 1) % seg
        fs.append(rb.faces.new((up[i], lo[i], lo[j], up[j])))     # bande exterieure
        fs.append(rb.faces.new((lo[i], inn[i], inn[j], lo[j])))   # rebord (vers le bas)
    for f in fs:
        f.smooth = True
    a.sharp = 50
    handle_meta(a, "Red")
    triangulate(a)


@asset("char_goggles", "P5", "characters", "MET_Char_Goggles_A", "Masque de ski (sur le casque)", budget=300, collide_all=False,
       origin="repère de tête (centre de la tête à 1 stud au-dessus de z = 0)",
       notes=HEAD_NOTES + [
           "Taillé pour se porter **avec `MET_Char_Helmet_A`** (sangle autour de la coque, haut du cadre glissé sous le bord du casque). "
           "Sur une tête nue ou un bonnet, la sangle flotte d'environ 0,15 stud : réserver aux casques.",
           "Verre `_GlassDark` #2B3A4F (matière Glass) ; moniteur : le code peut le teinter en bleu (#2F6FD6). Cadre et sangle `_Rubber`."])
def char_goggles(a):
    a.recalc = False
    xs = [-0.56, -0.37, -0.18, 0.0, 0.18, 0.37, 0.56]
    yb = lambda x: 0.66 - 0.16 * (x / 0.56) ** 2
    zt = lambda x: 0.25 - 0.03 * (x / 0.56) ** 2
    zb = lambda x: -0.14 + 0.09 * max(0.0, 1 - abs(x) / 0.22)
    bm = a.bm("Rubber")
    V = lambda x, y, z: bm.verts.new(Vector(m(x, y, Z0 + z)))
    fb = [V(x, yb(x) + 0.09, zb(x)) for x in xs]
    ft = [V(x, yb(x) + 0.09, zt(x)) for x in xs]
    bb = [V(x, yb(x), zb(x)) for x in xs]
    bt = [V(x, yb(x), zt(x)) for x in xs]
    fs = []
    for i in range(len(xs) - 1):
        j = i + 1
        fs.append(bm.faces.new((fb[i], ft[i], ft[j], fb[j])))   # face avant
        fs.append(bm.faces.new((ft[i], bt[i], bt[j], ft[j])))   # dessus
        fs.append(bm.faces.new((fb[i], fb[j], bb[j], bb[i])))   # dessous
    fs.append(bm.faces.new((fb[0], bb[0], bt[0], ft[0])))       # bout gauche
    fs.append(bm.faces.new((fb[-1], ft[-1], bt[-1], bb[-1])))   # bout droit
    # sangle autour du casque (face exterieure seulement)
    half = [(0.56, 0.55), (0.70, 0.36), (0.76, 0.10), (0.75, -0.18), (0.64, -0.48), (0.40, -0.70), (0.0, -0.81)]
    path = [(-x, y) for x, y in half] + [(x, y) for x, y in reversed(half[:-1])]  # avant gauche -> arriere -> avant droit (CCW)
    sb = [V(x, y, 0.0) for x, y in path]
    st = [V(x, y, 0.11) for x, y in path]
    for i in range(len(path) - 1):
        j = i + 1
        fs.append(bm.faces.new((sb[i], sb[j], st[j], st[i])))
    for f in fs:
        f.smooth = True
    # verre
    gm = a.bm("GlassDark")
    lx = [x * 0.86 for x in xs]
    lb = [gm.verts.new(Vector(m(x, yb(x) + 0.102, Z0 + zb(x) + 0.045))) for x in lx]
    lt = [gm.verts.new(Vector(m(x, yb(x) + 0.102, Z0 + zt(x) - 0.045))) for x in lx]
    for i in range(len(lx) - 1):
        f = gm.faces.new((lb[i], lt[i], lt[i + 1], lb[i + 1]))
        f.smooth = True
    a.sharp = 50
    handle_meta(a, "Rubber")
    triangulate(a)


@asset("char_beanie", "P5", "characters", "MET_Char_Beanie_A", "Bonnet de laine du personnel (crayon de Léa à part)",
       budget=300, collide_all=False, origin="repère de tête (centre de la tête à 1 stud au-dessus de z = 0)",
       notes=HEAD_NOTES + [
           "Bonnet à revers `_Fabric` recoloré par le code : Léa `Red` #C8282E, location `PisteBlue` #2F6FD6, perchman `Orange` #E8772E.",
           "`_Yellow` = **crayon de Léa** glissé dans le revers au-dessus de l'oreille droite (CINEMATIQUE_OUVERTURE_V2) : "
           "supprimer cette pièce pour les autres PNJ.",
           "Bord bas à +0,12 stud du centre de la tête (au-dessus des yeux), sommet à 0,42 stud au-dessus du crâne (bonnet un peu haut, "
           "comme sur la planche 44)."])
def char_beanie(a):
    a.recalc = False
    seg = 16
    kx, ky = 0.71, 0.73
    bm = a.bm("Fabric")
    phis = [2 * math.pi * i / seg for i in range(seg)]
    ring = lambda f, z: [bm.verts.new(Vector(m(kx * f * math.cos(p), ky * f * math.sin(p) - 0.02, Z0 + z))) for p in phis]
    inner = ring(0.88, 0.12)
    c0 = ring(1.0, 0.12)
    c1 = ring(0.985, 0.42)
    rows = [ring(0.93, 0.44), ring(0.92, 0.66), ring(0.79, 0.85), ring(0.52, 0.98)]
    top = bm.verts.new(Vector(m(0, -0.02, Z0 + 1.02)))
    fs = []
    for i in range(seg):
        j = (i + 1) % seg
        fs.append(bm.faces.new((inner[i], inner[j], c0[j], c0[i])))   # bord bas (vers le bas)
        fs.append(bm.faces.new((c0[i], c0[j], c1[j], c1[i])))         # revers
        fs.append(bm.faces.new((c1[i], c1[j], rows[0][j], rows[0][i])))  # pli du revers
        for k in range(len(rows) - 1):
            fs.append(bm.faces.new((rows[k][i], rows[k][j], rows[k + 1][j], rows[k + 1][i])))
        fs.append(bm.faces.new((rows[-1][i], rows[-1][j], top)))
    for f in fs:
        f.smooth = True
    # crayon de Lea (cote droit du personnage = +X, pointe vers l'avant)
    base = (0.73, -0.30, Z0 + 0.27)
    rot = (-R(76), 0, 0)
    a.cyl("Yellow", 0.045 * U, 0.48 * U, m(*base), rot=rot, seg=6, smooth=False)
    d = Vector((0, math.sin(R(76)), math.cos(R(76))))
    tip = Vector(base) + d * 0.48
    a.cone("Yellow", 0.045 * U, 0.12 * U, m(*tip), rot=rot, seg=6, smooth=False)
    a.sharp = 50
    handle_meta(a, "Fabric")
    triangulate(a)
