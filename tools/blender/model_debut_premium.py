# model_debut_premium.py : les objets du tout debut qui avaient encore l'air de blocs provisoires (essai en partie neuve du
# Studio Director, 2026-12-10) : gare aval et gare amont du telesk de Steve avant la grande reparation (greybox de
# Utilities/TrackModels.CreateLift), comptoir du guichet niveau 1 et son tapis de service (greybox de
# Services/CounterService.makeModel), panneau d'accueil version 1 en rondins (greybox du meme makeModel).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_debut_premium.py -- <racine> [--no-render]
# Sorties : assets/models/kit_debut/<objet>.fbx (+ _parts.json), assets/blender/kit_debut/debut.blend,
#   docs/reports/img/import-debut-planche-<date>.png (avant / apres, avatar de 5 studs),
#   tools/blender/finish_debut_studio.luau, docs/reports/import-debut-<date>.md.
#
# Palier 1 « couleurs bois » (DEC-077, Art Bible §32.1) : cles Block* (SmoothPlastic, bruns unis, gris pierre), neige,
# une seule touche chaude par objet. Construction en studs, export en metres (1 stud = 0,28 m), origine au sol au centre,
# facade +Y Blender = -Z Roblox, une matiere par MeshPart, aucune MeshPart ne collisionne (Colliders = Parts simples),
# reperes = Attachments sous `Markers`, aucun texte ni marque modelise (DEC-050).
# Contrats du code repris tels quels (studs) : cable des gares a 8 au-dessus du sol, a +-2,5 de l'axe (TrackModels :
# STATION_CABLE_HEIGHT, CABLE_OFFSET) ; socle 12 x 12 (aval) et 9 x 9 (amont), dessus a 0,8 ; comptoir de 7,5 de large,
# face clients a 1,25 devant le point du guichet, Lea 2,375 derriere (Config/Characters.StaffPlaces), tapis 4 x 3 ;
# planche vierge du panneau d'accueil au meme endroit que la version 2 (6,8 x 3,0, centre a 5,40).
import bpy, sys, os, math
from mathutils import Vector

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
CAT = "kit_debut"

S.register_keys(dict(S.BLOCK_KEYS))
S.register_keys({
    "BlockIron": ("2A2D33", "SmoothPlastic", 0.55, 0.0, True, "palier 1 : fer lisse gris tres fonce (poulies, ferrures)"),
    "Pane": ("CFE3F0", "Glass", 0.05, 0.0, False, "vitre claire (transparence 0,45 posee par la finition)"),
})

T_, L_, D_, ST, IR = "BlockTimber", "BlockLight", "BlockDark", "BlockStone", "BlockIron"
CABLE_Z, CABLE_X = 8.0, 2.5      # TrackModels : STATION_CABLE_HEIGHT, CABLE_OFFSET (studs)
DECK = 0.8                       # dessus du socle greybox (centre a 0,3, epaisseur 1)


# =========================================================================================================== outils
def ring(a, key, c, r_out, r_in, h, seg=16):
    """Jante de poulie horizontale : anneau extrude (r_in -> r_out), centre c, hauteur h."""
    x, y, z = c
    verts = []
    for zz in (z - h / 2, z + h / 2):
        for rr in (r_out, r_in):
            for i in range(seg):
                t = 2 * math.pi * i / seg
                verts.append((x + rr * math.cos(t), y + rr * math.sin(t), zz))
    lo_o, lo_i, hi_o, hi_i = 0, seg, 2 * seg, 3 * seg
    faces = []
    for i in range(seg):
        j = (i + 1) % seg
        faces.append((lo_o + i, lo_o + j, hi_o + j, hi_o + i))      # flanc exterieur
        faces.append((lo_i + j, lo_i + i, hi_i + i, hi_i + j))      # flanc interieur
        faces.append((hi_o + i, hi_o + j, hi_i + j, hi_i + i))      # dessus
        faces.append((lo_o + j, lo_o + i, lo_i + i, lo_i + j))      # dessous
    a.faces(key, verts, faces)


def bullwheel(a, z=CABLE_Z, spokes=6):
    """Poulie horizontale de 5,5 studs : le cable (rayon 2,5, hauteur 8) passe dans la gorge de la jante."""
    ring(a, IR, (0, 0, z), 2.75, 2.28, 0.46, seg=16)
    a.cyl(IR, 0.45, 0.52, (0, 0, z - 0.26), seg=10, smooth=False)                 # moyeu
    for k in range(spokes):
        t = 2 * math.pi * (k + 0.5) / spokes
        a.beam(IR, (0.4 * math.cos(t), 0.4 * math.sin(t), z), (2.32 * math.cos(t), 2.32 * math.sin(t), z), 0.18, 0.18)


def mast(a, top=7.0, plinth=True):
    """Mat de bois au centre (sous la poulie), tete de renvoi, arbre et jambes de force vers l'avant et l'arriere."""
    if plinth:
        a.bx(ST, (-0.9, -0.9, DECK), (0.9, 0.9, DECK + 1.0))                     # massif de pierre du moteur
    a.bx(T_, (-0.5, -0.5, DECK), (0.5, 0.5, top))
    a.bx(IR, (-0.75, -0.75, top), (0.75, 0.75, top + 0.5))                       # renvoi d'angle
    a.cyl(IR, 0.2, CABLE_Z - 0.26 - (top + 0.5), (0, 0, top + 0.5), seg=8, smooth=False)   # arbre
    for s in (-1, 1):
        a.beam(T_, (0, s * 0.5, top - 1.4), (0, s * 3.4, DECK), 0.4, 0.4)


def deck(a, half, sleepers):
    """Plancher de madriers (dessus a 0,8) sur traverses : remplace la dalle grise du greybox."""
    for y in sleepers:
        a.bx(T_, (-half, y - 0.5, 0), (half, y + 0.5, 0.5))
    n = int(round(2 * half / 2.0))
    w = 2 * half / n
    for i in range(n):
        x0 = -half + i * w
        a.bx(L_, (x0 + 0.06, -half, 0.5), (x0 + w - 0.06, half, DECK))


def wall_y(a, key, x0, x1, y, t, z0, z1, hole=None):
    """Mur dans le plan X (face a y, epaisseur t vers l'interieur selon le signe de t), ouverture (hx0, hx1, hz0, hz1)."""
    ya, yb = sorted((y, y - t))
    if not hole:
        a.bx(key, (x0, ya, z0), (x1, yb, z1))
        return
    hx0, hx1, hz0, hz1 = hole
    a.bx(key, (x0, ya, z0), (x1, yb, hz0))
    a.bx(key, (x0, ya, hz1), (x1, yb, z1))
    a.bx(key, (x0, ya, hz0), (hx0, yb, hz1))
    a.bx(key, (hx1, ya, hz0), (x1, yb, hz1))


def wall_x(a, key, x, t, y0, y1, z0, z1, hole=None):
    """Mur dans le plan Y (face a x), ouverture (hy0, hy1, hz0, hz1)."""
    xa, xb = sorted((x, x - t))
    if not hole:
        a.bx(key, (xa, y0, z0), (xb, y1, z1))
        return
    hy0, hy1, hz0, hz1 = hole
    a.bx(key, (xa, y0, z0), (xb, y1, hz0))
    a.bx(key, (xa, y0, hz1), (xb, y1, z1))
    a.bx(key, (xa, y0, hz0), (xb, hy0, hz1))
    a.bx(key, (xa, hy1, hz0), (xb, y1, hz1))


# =========================================================================================================== modeles
def b_lift_bottom(a):
    """Gare aval rustique du teleski : plancher de madriers, mat de bois et poulie a rayons a la hauteur du cable,
    cabane du perchman (fenetre chaude cote arrivee), main courante du couloir d'embarquement."""
    deck(a, 6.0, (-4.8, 0.0, 4.8))
    mast(a)
    bullwheel(a)
    # cabane du perchman : cote du cable descendant (+X), en aval (-Y) ; fenetre chaude vers l'arrivee, porte cote +X
    x0, x1, y0, y1, top = 1.9, 5.6, -5.6, -1.6, 6.4
    a.bx(T_, (x0 - 0.15, y0 - 0.15, DECK), (x0 + 0.25, y0 + 0.25, top))           # poteaux d'angle
    a.bx(T_, (x1 - 0.25, y0 - 0.15, DECK), (x1 + 0.15, y0 + 0.25, top))
    a.bx(T_, (x0 - 0.15, y1 - 0.25, DECK), (x0 + 0.25, y1 + 0.15, top))
    a.bx(T_, (x1 - 0.25, y1 - 0.25, DECK), (x1 + 0.15, y1 + 0.15, top))
    wall_y(a, D_, x0, x1, y0, -0.3, DECK, top, hole=(3.0, 4.5, 3.0, 4.8))        # arriere (vers l'arrivee)
    wall_y(a, D_, x0, x1, y1, 0.3, DECK, top)                                    # avant (vers la ligne)
    wall_x(a, D_, x0, -0.3, y0, y1, DECK, top, hole=(-4.4, -2.9, 3.0, 4.8))      # cote couloir d'embarquement
    wall_x(a, D_, x1, 0.3, y0, y1, DECK, top, hole=(-4.3, -2.7, DECK, 5.0))      # porte
    a.bx(T_, (x1 - 0.12, -4.3, DECK), (x1 - 0.02, -2.7, 5.0))                    # vantail de la porte
    for (wx0, wx1) in ((3.0, 4.5),):
        a.bx("Glass", (wx0, y0 + 0.08, 3.0), (wx1, y0 + 0.16, 4.8))              # fenetre chaude (seule touche chaude)
        a.bx(T_, (wx0 - 0.15, y0 - 0.12, 2.85), (wx1 + 0.15, y0 + 0.02, 3.0))    # appui
        a.bx("Snow", (wx0 - 0.1, y0 - 0.12, 3.0), (wx1 + 0.1, y0 + 0.0, 3.1))
    a.bx("Pane", (x0 - 0.18, -4.4, 3.0), (x0 - 0.1, -2.9, 4.8))                  # vitre vers le couloir
    a.bx(T_, (x0 - 0.42, -4.55, 2.85), (x0 - 0.28, -2.75, 3.0))
    K.Asset.gable_roof(a, width=x1 - x0, depth=y1 - y0, wall_top=top, pitch_deg=30, overhang=0.15, thick=0.3, snow=0.35,
                       ridge_axis="Y", cx=(x0 + x1) / 2, cy=(y0 + y1) / 2, roof_key=L_, snow_key="Snow", gable_key=D_)
    # main courante du couloir d'embarquement (cote cable montant, -X) : deux poteaux et une lisse, sans collision
    for y in (-5.4, -2.2):
        a.bx(T_, (-4.98, y - 0.18, DECK), (-4.62, y + 0.18, DECK + 2.6))
    a.bx(L_, (-5.0, -5.7, DECK + 2.25), (-4.6, -1.9, DECK + 2.55))
    V.drift(a, (4.6, 4.6, DECK), (1.1, 1.2, 0.5), key="Snow", sub=1)               # neige restee sur le plancher
    S.center_box(a)
    cols = V.Cols()
    cols.add("Deck", (-6, -6, 0), (6, 6, DECK))
    cols.add("Mast", (-0.9, -0.9, DECK), (0.9, 0.9, 7.5))
    cols.add("Shelter", (x0 - 0.15, y0 - 0.15, DECK), (x1 + 0.15, y1 + 0.15, top))
    markers = {
        "Bullwheel": ((0, 0, CABLE_Z), None),
        "CableUp": ((-CABLE_X, 0, CABLE_Z), None),
        "CableDown": ((CABLE_X, 0, CABLE_Z), None),
        "Boarding": ((-CABLE_X, -2.0, DECK), (0, 1, 0)),
        "Operator": (((x0 + x1) / 2, (y0 + y1) / 2, DECK), (-1, 0, 0)),
        "WindowGlow": ((3.75, y0 - 0.3, 3.9), (0, -1, 0)),
    }
    return dict(cols=cols, markers=markers, transp={"Pane": 0.45}, expect=None,
                groups_doc=["Pivot = **point de la ligne** (centre de la poulie au sol) : poser au `stationCFrame(shape.bottom, "
                            "shape.bottomHeight, 0)` de `TrackModels.CreateLift`, à la place de `BottomBase`, `BottomHouse` et "
                            "`BottomRoof` (même socle 12 × 12, dessus du plancher à 0,8).",
                            "Poulie : jante de 2,28 à 2,75 studs de rayon, à **8 studs** (hauteur du câble des gares) : les "
                            "câbles du code (±2,5) passent dans sa gorge. Repères `Bullwheel`, `CableUp` (−X, perches), "
                            "`CableDown` (+X).",
                            "Cabane du perchman côté câble descendant (+X), en aval : fenêtre chaude `_Glass` vers l'arrivée "
                            "(seule touche chaude, DEC-077), vitre claire `_Pane` vers le couloir, porte côté +X. Repère "
                            "`WindowGlow` pour une lumière de nuit (aucune PointLight dans le modèle).",
                            "Main courante du couloir d'embarquement côté −X, **sans collision** (rien ne gêne les skieurs)."])


def b_lift_top(a):
    """Gare amont rustique : plancher de madriers 9 x 9, mat et poulie de retour, portique de tension et contrepoids."""
    deck(a, 4.5, (-3.6, 0.0, 3.6))
    mast(a, plinth=False)
    bullwheel(a)
    # portique de tension a l'amont (+Y), contrepoids de pierre pendu a une tige
    for s in (-1, 1):
        a.bx(T_, (s * 1.6 - 0.25, 3.3, DECK), (s * 1.6 + 0.25, 3.8, 6.6))
    a.bx(T_, (-2.0, 3.25, 6.6), (2.0, 3.85, 7.1))
    a.bx("Snow", (-1.95, 3.25, 7.1), (1.95, 3.85, 7.25))
    a.cyl(IR, 0.1, 6.6 - 4.6, (0, 3.55, 4.6), seg=6, smooth=False)
    a.bx(ST, (-0.8, 3.05, 2.6), (0.8, 4.05, 4.6))
    a.bx("Snow", (-0.75, 3.1, 4.6), (0.75, 4.0, 4.72))
    a.beam(T_, (0, 0.5, 5.6), (0, 3.3, 6.85), 0.35, 0.35)                        # liaison mat -> portique
    V.drift(a, (-3.4, -3.4, DECK), (1.0, 0.9, 0.45), key="Snow", sub=1)
    S.center_box(a)
    cols = V.Cols()
    cols.add("Deck", (-4.5, -4.5, 0), (4.5, 4.5, DECK))
    cols.add("Mast", (-0.5, -0.5, DECK), (0.5, 0.5, 7.5))
    cols.add("Frame", (-1.85, 3.3, DECK), (1.85, 3.8, 7.1))
    markers = {
        "Bullwheel": ((0, 0, CABLE_Z), None),
        "CableUp": ((-CABLE_X, 0, CABLE_Z), None),
        "CableDown": ((CABLE_X, 0, CABLE_Z), None),
        "Unload": ((-CABLE_X, -2.5, DECK), (0, -1, 0)),
    }
    return dict(cols=cols, markers=markers,
                groups_doc=["Pivot = point de la ligne en haut (centre de la poulie au sol) : à la place de `TopBase`, "
                            "`TopHouse`, `TopRoof` (socle 9 × 9). Les câbles arrivent du côté −Y Blender (+Z Roblox, l'aval) ; "
                            "le portique de tension et son contrepoids sont à l'amont (côté −Z Roblox)."])


def b_counter(a):
    """Comptoir du guichet, niveau 1 : comptoir de planches, vitre a passe-billets, petit toit en appentis enneige,
    parois laterales (calendrier du secret sur la paroi +X), plancher pour Lea, une lanterne (seule touche chaude)."""
    YF, YP, YB = 1.25, 1.0, -3.9          # face clients, poteaux avant, poteaux arriere
    XP, XO = 3.95, 4.25                   # axe des poteaux, face exterieure des parois
    zf, zb = 7.6, 8.4                     # dessus des poteaux avant / arriere = dessous du toit

    def under(y):                         # dessous du toit en appentis (pente vers les clients)
        return zf + (YP - y) * (zb - zf) / (YP - YB)
    for x in (-XP, XP):                                                         # semelles de pierre
        for y in (YP, YB):
            a.bx(ST, (x - 0.3, y - 0.45, 0), (x + 0.3, y + 0.45, 0.35))
    for x in (-XP, XP):                                                         # poteaux
        a.bx(T_, (x - 0.3, YP - 0.3, 0.35), (x + 0.3, YP + 0.3, zf))
        a.bx(T_, (x - 0.3, YB - 0.3, 0.35), (x + 0.3, YB + 0.3, zb))
    a.bx(T_, (-3.65, -4.2, 0), (3.65, 0.95, 0.2))                               # plancher de Lea
    a.bx(D_, (-3.65, 0.95, 0), (3.65, YF, 2.6))                                 # devant du comptoir
    a.bx(T_, (-3.65, YF, 0), (3.65, YF + 0.1, 0.35))                            # plinthe
    a.bx(T_, (-3.65, YF, 1.25), (3.65, YF + 0.08, 1.45))                        # couvre-joint
    a.bx(L_, (-XP, 0.1, 2.6), (XP, 1.6, 2.85))                                  # plateau
    a.bx(L_, (-3.6, 0.3, 1.4), (3.6, 0.95, 1.5))                                # tablette interieure
    # parois laterales jusqu'au toit ; -X percee d'une ouverture carree, +X pleine (calendrier du secret)
    for s in (-1, 1):
        xa, xb = (XO - 0.3, XO) if s > 0 else (-XO, -XO + 0.3)
        y0, y1 = YB + 0.3, YP - 0.3
        prof = [(y0, 0.0), (y1, 0.0), (y1, under(y1)), (y0, under(y0))]
        if s > 0:
            a.prism_x(D_, prof, xa, xb)
        else:
            hy0, hy1, hz0, hz1 = -2.8, -1.0, 3.4, 5.6
            a.bx(D_, (xa, y0, 0), (xb, y1, hz0))
            a.bx(D_, (xa, y0, hz0), (xb, hy0, hz1))
            a.bx(D_, (xa, hy1, hz0), (xb, y1, hz1))
            a.prism_x(D_, [(y0, hz1), (y1, hz1), (y1, under(y1)), (y0, under(y0))], xa, xb)
            a.bx(T_, (xa, hy0 - 0.12, hz0 - 0.15), (xb + 0.12, hy1 + 0.12, hz0))   # appui (rien ne depasse x = -4,25)
            a.bx("Snow", (xa, hy0 - 0.08, hz0), (xa + 0.2, hy1 + 0.08, hz0 + 0.1))
    # vitre a passe-billets : fente de 0,75 au-dessus du plateau
    a.bx(T_, (-3.65, 0.85, 3.6), (3.65, 1.15, 3.75))
    a.bx("Pane", (-3.65, 0.97, 3.75), (3.65, 1.03, 5.95))
    a.bx(T_, (-0.12, 0.85, 3.75), (0.12, 1.15, 5.95))
    a.bx(T_, (-3.65, 0.75, 5.95), (3.65, 1.3, 6.5))                             # traverse haute
    a.bx(T_, (-3.65, 0.85, 6.5), (3.65, 1.15, under(1.15) - 0.02))              # fronton sombre sous le toit (contraste de l'enseigne)
    a.group = "Sign"
    a.bx(L_, (-2.9, 1.15, 6.6), (2.9, 1.4, 7.45))                               # enseigne VIERGE (texte : SurfaceGui)
    a.group = None
    # toit en appentis : dalle et neige inclinees, debord de 1,4 cote clients et 0,8 a l'arriere
    yf, yb = YP + 1.4, YB - 0.8
    th = math.atan((zb - zf) / (YP - YB))
    yc = (yf + yb) / 2
    nrm = Vector((0, math.sin(th), math.cos(th)))
    base = Vector((0, yc, under(yc)))
    span = (yf - yb) / math.cos(th)
    a.box(L_, (2 * XO, span, 0.35), tuple(base + nrm * 0.175), rot=(-th, 0, 0))
    a.box("Snow", (2 * XO - 0.16, span - 0.1, 0.42), tuple(base + nrm * (0.35 + 0.2)), rot=(-th, 0, 0), bevel=0.14,
          smooth=True)
    # lanterne sur le poteau avant gauche (seule touche chaude du palier 1)
    lx, ly = -XP, YP + 0.3
    a.bx(IR, (lx - 0.06, ly, 6.15), (lx + 0.06, ly + 0.6, 6.27))                # potence
    a.bx(IR, (lx - 0.06, ly + 0.5, 5.95), (lx + 0.06, ly + 0.6, 6.27))
    a.bx(IR, (lx - 0.3, ly + 0.3, 5.88), (lx + 0.3, ly + 0.9, 5.98))            # chapeau
    a.bx("Light", (lx - 0.2, ly + 0.4, 5.3), (lx + 0.2, ly + 0.8, 5.88))
    a.bx(IR, (lx - 0.26, ly + 0.34, 5.2), (lx + 0.26, ly + 0.86, 5.3))          # culot
    S.center_box(a)
    cols = V.Cols()
    cols.add("Desk", (-XO, 0.1, 0), (XO, 1.6, 2.85))
    cols.add("SideL", (-XO, YB - 0.3, 0), (-XO + 0.3, YP + 0.3, zf))
    cols.add("SideR", (XO - 0.3, YB - 0.3, 0), (XO, YP + 0.3, zf))
    markers = {
        "Staff": ((0, -2.375, 0.2), (0, 1, 0)),
        "TicketSlot": ((0, 1.3, 3.2), (0, 1, 0)),
        "Sign": ((0, 1.4, 7.025), (0, 1, 0)),
        "Calendar": ((XO + 0.03, 0, 4.0), (1, 0, 0)),
        "Lamp": ((lx, ly + 0.6, 5.6), None),
    }
    return dict(cols=cols, markers=markers, transp={"Pane": 0.45},
                groups_doc=["Pivot = **point du guichet** (`ValleyTemplate.Spots.Counter`, centre du bureau greybox) ; face "
                            "clients (−Z Roblox) à 1,25 stud devant le pivot, comme le greybox (7,5 × 2,75 × 2,5). La file "
                            "d'attente et le tapis (10 studs derrière) ne bougent pas.",
                            "Léa : repère `Staff` (0 ; 0,2 ; +2,375) = `Config/Characters.StaffPlaces.Tickets` (0,95 m × 2,5) ; "
                            "plancher de 0,2 stud, toit à plus de 8 studs au-dessus d'elle.",
                            "Enseigne **vierge** `MET_Building_Counter_L1_Sign_BlockLight` (5,8 × 0,85 studs, face −Z) : texte "
                            "(« Billets », Strings) posé par le jeu en SurfaceGui, jamais modélisé (DEC-050). Repère `Sign`.",
                            "Vitre claire `_Pane` (transparence 0,45 par la finition) avec une fente de 0,75 stud au-dessus "
                            "du plateau : repère `TicketSlot` (passage du billet).",
                            "Calendrier du secret (`StartKitController.buildCalendar`) : la paroi **+X est pleine** et "
                            "affleure la boîte englobante (x = 4,25) : il se pose à plat dessus à 4 studs du sol. Repère "
                            "`Calendar` en plus.",
                            "Une lanterne `_Light` (Neon) sur le poteau avant gauche : seule touche chaude (DEC-077). Repère `Lamp`."])


def b_counter_mat(a):
    """Caillebotis de bois a la place du tapis bleu : place du joueur pour encaisser a la main (4 x 3 studs)."""
    for y in (-1.05, 1.05):
        a.bx(T_, (-2.0, y - 0.22, 0), (2.0, y + 0.22, 0.09))
    n = 7
    for i in range(n):
        x = -2.0 + 0.29 + i * (4.0 - 0.58) / (n - 1)
        a.bx(L_, (x - 0.22, -1.5, 0.09), (x + 0.22, 1.5, 0.2))
    return dict(cols=V.Cols(), markers={"Stand": ((0, 0, 0.2), (0, 1, 0))},
                groups_doc=["Même emprise que le tapis greybox (4 × 3 studs), posé au même point "
                            "(`ValleyTemplate.Spots.CounterMat`), **sans collision** (comme le tapis actuel). Teinte bois : "
                            "aucune couleur vive (DEC-077) ; si le joueur doit mieux le repérer, l'anneau ou la lueur du "
                            "guidage restent au code (ui-ux)."])


def b_welcome_look1(a):
    """Panneau d'accueil, version 1 : deux rondins sur semelles de pierre, lisses en rondin, planche vierge."""
    PX, PR, PH = 3.85, 0.5, 8.3
    for s in (-1, 1):
        x = s * PX
        a.bx(ST, (x - 0.6, -0.7, 0), (x + 0.6, 0.6, 0.55))                      # semelle
        a.bx("Snow", (x - 0.56, -0.66, 0.55), (x + 0.56, 0.56, 0.66), bevel=0.05, smooth=True)
        a.cyl(T_, PR, PH, (x, -0.05, 0), seg=10)                                 # rondin
        a.cyl(L_, PR - 0.1, 0.05, (x, -0.05, PH), seg=10, smooth=False)         # bout scie
        a.uvsphere("Snow", 0.56, (x, -0.05, PH + 0.04), scale=(1.0, 1.0, 0.42), seg=10, rings=5)
    for z, r, half in ((7.45, 0.36, 4.4), (3.6, 0.27, 4.2)):                  # lisses haute et basse
        a.cyl(T_, r, 2 * half, (-half, -0.05, z), rot=(0, R(90), 0), seg=10)
        for s in (-1, 1):
            a.cyl(L_, r - 0.08, 0.04, (s * half, -0.05, z), rot=(0, R(90 * s), 0), seg=10, smooth=False)
    a.box("Snow", (8.4, 0.62, 0.2), (0, -0.05, 7.45 + 0.36 + 0.06), bevel=0.08, smooth=True)
    a.group = "Sign"
    a.box(L_, (6.8, 0.3, 3.0), (0, -0.05, 5.4))                                 # planche VIERGE (texte : SurfaceGui)
    a.group = None
    for x in (-2.2, 2.2):                                                       # tasseaux au dos
        a.bx(T_, (x - 0.2, -0.32, 3.95), (x + 0.2, -0.2, 6.85))
    S.center_box(a)
    cols = V.Cols()
    for s, nm in ((-1, "PostL"), (1, "PostR")):
        cols.add(nm, (s * PX - 0.5, -0.55, 0), (s * PX + 0.5, 0.45, PH))
    cols.add("Board", (-3.4, -0.2, 3.9), (3.4, 0.1, 6.9))
    return dict(cols=cols, markers={"Sign": ((0, 0.1, 5.4), (0, 1, 0))},
                groups_doc=["Version 1 de `WelcomeSign` (DEC-056 : même emprise et même pivot que `MET_Sign_Welcome_A_Look2`, "
                            "9,00 × 9,54 × 2,26) ; planche **vierge** `MET_Sign_Welcome_A_Look1_Sign_BlockLight` 6,8 × 3,0 studs, "
                            "centre (0 ; 5,40 ; +0,05) Roblox comme la version 2 : à ajouter à `SIGN_BOARDS` de "
                            "`CounterService` (texte « Bienvenue » posé par le jeu, DEC-050).",
                            "Deux rondins (Ø 1 stud) au lieu du gros poteau carré du greybox ; lisses en rondin, semelles de "
                            "pierre enneigées, bouts sciés brun clair. Aucune touche chaude (DEC-077)."])


# =========================================================================================================== planche
GREY = {"Metal": "5A5F66", "Station": "8A5A34", "Roof": "F4F7FB", "Desk": "966946", "Mat": "466EA0",
        "Post": "6E5037", "Board": "C4A06E", "Cable": "1E1E1E", "Pole": "3A3A3A", "Bar": "FFB65C"}


def ghost(coll, name, c, size, hexc):
    """Boite de rendu (studs, c = centre) : greybox du code ou cable du jeu."""
    mn = Vector(c) - Vector(size) / 2
    mx = Vector(c) + Vector(size) / 2
    mn.z = max(mn.z, 0.0)
    return V.ghost_box(coll, name, tuple(mn), tuple(mx), V.simple_mat("M_" + name, hexc, 0.6))


def greybox(coll, subject):
    """Pieces simples dessinees aujourd'hui par le code (memes tailles, memes couleurs)."""
    g = []
    if subject == "bottom":
        g += [ghost(coll, "GB_Base", (0, 0, 0.3), (12, 12, 1), GREY["Metal"]),
              ghost(coll, "GB_House", (0, 0, 0.8 + 3.0), (7, 7, 6), GREY["Station"]),
              ghost(coll, "GB_Roof", (0, 0, 1.2 + 6.0), (8.5, 8.5, 0.8), GREY["Roof"])]
    elif subject == "top":
        g += [ghost(coll, "GT_Base", (0, 0, 0.3), (9, 9, 1), GREY["Metal"]),
              ghost(coll, "GT_House", (0, 0, 0.8 + 2.5), (5, 5, 5), GREY["Station"]),
              ghost(coll, "GT_Roof", (0, 0, 1.2 + 5.0), (6.5, 6.5, 0.8), GREY["Roof"])]
    elif subject == "counter":
        g += [ghost(coll, "GC_Desk", (0, 0, 1.375), (7.5, 2.5, 2.75), GREY["Desk"]),
              ghost(coll, "GC_Mat", (0, -10, 0.0625), (4, 3, 0.125), GREY["Mat"])]
    elif subject == "sign":
        g += [ghost(coll, "GS_Post", (0, 0, 3.75), (1.5, 1.5, 7.5), GREY["Post"]),
              ghost(coll, "GS_Board", (0, 0, 6.75), (7.5, 0.75, 3.5), GREY["Board"])]
    return g


def lift_extras(coll, tag, sign_y):
    """Cables, premiere perche (montant, -X) : dessines par le code, identiques avant et apres."""
    out = []
    for s in (-1, 1):
        L = 26.0
        rise = 4.0
        ang = math.atan2(rise, L)
        o = V.ghost_box(coll, f"{tag}_Cable{s}", (-0.125, 0, -0.125), (0.125, math.hypot(L, rise), 0.125),
                        V.simple_mat(f"M_{tag}_Cable{s}", GREY["Cable"], 0.6))
        o.rotation_euler = (ang, 0, 0) if sign_y > 0 else (-ang, 0, math.pi)
        o.location = Vector((s * CABLE_X, 0, CABLE_Z)) * V.U
        out.append(o)
    if sign_y > 0:
        out.append(ghost(coll, f"{tag}_Hanger", (-CABLE_X, 0, CABLE_Z - 2.5), (0.2, 0.2, 5.0), GREY["Pole"]))
        out.append(ghost(coll, f"{tag}_Bar", (-CABLE_X, 0, CABLE_Z - 5.0), (1.8, 0.25, 0.25), GREY["Bar"]))
    return out


def render_sheet(sc, built, mdir):
    S._TXT_MAT.clear()
    by = {b["spec"]["name"]: b for b in built}
    for b in built:
        S.preview_materials(root, b["objs"], extra_alpha={"Pane": 0.45})
    coll = bpy.data.collections.new("Sheet")
    sc.collection.children.link(coll)
    ref = V.person(coll, 0.0, 0.0)
    subjects = [
        ("bottom", "MET_Lift_StationBottom_A_Look1", "Gare aval du téléski", (-0.85, -1.35, 0.7), 1),
        ("counter", "MET_Building_Counter_L1", "Guichet, niveau 1 (+ tapis)", (0.95, 1.35, 0.62), 0),
        ("sign", "MET_Sign_Welcome_A_Look1", "Panneau d'accueil, version 1", (0.7, 1.45, 0.42), 0),
        ("top", "MET_Lift_StationTop_A_Look1", "Gare amont du téléski", (0.9, -1.3, 0.7), -1),
    ]
    extra_copies = []
    mat_copy = S.place_copy(by["MET_Building_Counter_Mat_L1"]["objs"], coll, loc=(0, -10.0, 0))
    extra_copies += mat_copy
    tiles = []
    res = (760, 560)
    for subject, name, short, direction, cables in subjects:
        gb = greybox(coll, subject)
        ex = lift_extras(coll, subject, cables) if cables else []
        model = [o for o in by[name]["objs"] if not o.name.endswith("_Anchor")]
        mn, mx = V.bbox_studs(model)
        gmn, gmx = V.bbox_studs(gb)
        lo = Vector([min(mn[i], gmn[i]) for i in range(3)])
        hi = Vector([max(mx[i], gmx[i]) for i in range(3)])
        px = hi.x + 2.4
        for o in ref:
            o.location = (px * V.U, (lo.y + hi.y) / 2 * V.U, 0)
        fmn = (lo.x, lo.y, 0.0)
        fmx = (px + 1.0, hi.y, max(hi.z, 5.0))
        for phase in ("avant", "après"):
            for bb in built:
                for o in bb["objs"]:
                    o.hide_render = True
            for o in extra_copies:
                o.hide_render = not (phase == "après" and subject == "counter")
            for o in gb:
                o.hide_render = phase != "avant"
            for o in model:
                o.hide_render = phase != "après"
            for ob in [o for o in sc.objects if o.type == "CAMERA" or o.name.startswith("Label")]:
                bpy.data.objects.remove(ob)
            S._scene_ready(sc, res, 32)
            cam = K.frame_camera(sc, Vector(fmn) * V.U, Vector(fmx) * V.U, direction=direction, lens=45, margin=1.0,
                                 aspect=res[0] / res[1])
            c = (Vector(fmn) + Vector(fmx)) * V.U / 2
            cam.location = c + (cam.location - c) / 1.12
            txt = f"{short} : {'avant (greybox du code)' if phase == 'avant' else 'après'}"
            S.label(sc, txt, res[0] / res[1])
            p = os.path.join(mdir, f"deb_prem_tmp_{subject}_{'a' if phase == 'avant' else 'b'}.png")
            K.render_to(sc, p)
            tiles.append(p)
        for o in gb + ex:
            bpy.data.objects.remove(o)
    rel = f"docs/reports/img/import-debut-planche-{V.TODAY}.png"
    out = os.path.join(root, rel)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    W_, H_ = S.save_grid(tiles, 2, out)
    print(f"SHEET {rel} {W_}x{H_}", flush=True)
    for o in extra_copies + ref:
        bpy.data.objects.remove(o)
    for ob in [o for o in sc.objects if o.name.startswith("Label")]:
        bpy.data.objects.remove(ob)
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [rel]


# =========================================================================================================== lot
SPECS = [
    dict(name="MET_Lift_StationBottom_A_Look1", folder="Lift", builder=b_lift_bottom, budget=2500,
         file="tbar_station_bottom_look1", short="Gare aval du téléski"),
    dict(name="MET_Lift_StationTop_A_Look1", folder="Lift", builder=b_lift_top, budget=1500,
         file="tbar_station_top_look1", short="Gare amont du téléski"),
    dict(name="MET_Building_Counter_L1", folder="Buildings", builder=b_counter, budget=2500,
         file="counter_l1", short="Guichet niveau 1"),
    dict(name="MET_Building_Counter_Mat_L1", folder="Buildings", builder=b_counter_mat, budget=300,
         file="counter_mat_l1", short="Tapis de service"),
    dict(name="MET_Sign_Welcome_A_Look1", folder="Signage", builder=b_welcome_look1, budget=800,
         file="welcome_sign_look1", short="Panneau d'accueil v1"),
]

INTRO = [
    "Commande : Studio Director, 2026-12-10 (essai en partie neuve : trois objets des 2 premières minutes ont l'air de blocs "
    "provisoires). Palier 1 « couleurs bois » (DEC-077, Art Bible §32.1) : clés `Block*` (SmoothPlastic, bruns unis, gris "
    "pierre), neige, **une seule touche chaude par objet** ; aucun texte ni marque modélisé (DEC-050).",
    "",
    "**Ce qui est dessiné aujourd'hui (lu dans le code)** :",
    "- Gare du téléski après « Relancer le téléski » (`OpenTBar`) : `Utilities/TrackModels.CreateLift`, branche greybox "
    "(`BottomBase` 12 × 1 × 12 gris métal, `BottomHouse` 7 × 6 × 7 brun, `BottomRoof` 8,5 × 0,8 × 8,5 blanc ; gare amont "
    "9 / 5 / 6,5). Les modèles de l'Art (`MET_Cine_Pulley_New`, `MET_Cine_LeverCabin_New`, lanternes, pylônes) ne sont posés "
    "qu'**après la grande réparation** (`HeritageLiftRules.IsRestored`). `MET_Lift_StationBottom_A` / `_StationTop_A` "
    "(kit P1, importés le 2026-12-06, `import-kit-phase3-2026-12-06.md`) ne sont branchés nulle part, mais ce sont des gares "
    "modernes en acier à carter rouge, de 21,5 × 23,5 studs : ni palier 1, ni le socle de 12.",
    "- Guichet (`Counter_Tickets`, niveau 1) : `Services/CounterService.makeModel`, bureau 3 × 1,1 × 1 m (7,5 × 2,75 × 2,5 "
    "studs) et tapis bleu 4 × 3 studs. `MET_Building_TicketBooth_A` (importé le 2026-12-06) est une cabane fermée, déjà jugée "
    "inadaptée (Art Bible §32.3 : Léa et le tapis tomberaient derrière la vitre).",
    "- Panneau d'accueil (`WelcomeSign`, version 1, avant la plaque `Welcome1`) : même `makeModel`, poteau 1,5 × 7,5 × 1,5 "
    "studs brun et planche 7,5 × 3,5. Les versions 2 et 3 existent (`MET_Sign_Welcome_A_Look2`, `MET_Sign_Welcome_A`) ; "
    "`LookRules.FixtureAssets.WelcomeSign` n'a pas d'entrée `[1]` et `signAsset` s'arrête à la version 2.",
]

BRANCH = [
    "Aucun fichier de `src/` n'est modifié. Propositions pour le **lead-luau-developer**, après l'import :",
    "1. **Téléski** (`TrackModels.CreateLift`, branche `not useKit and not heritage`) : si `MET_Assets.Lift."
    "MET_Lift_StationBottom_A_Look1` existe, le cloner au `stationCFrame(shape.bottom, shape.bottomHeight, 0)` (pivot = point "
    "de la ligne, façade −Z vers l'amont) à la place de `BottomBase`, `BottomHouse`, `BottomRoof` ; idem `_StationTop_A_Look1` "
    "pour `TopBase`, `TopHouse`, `TopRoof`. Copie ancrée, MeshParts sans collision, `Colliders` gardés. Les câbles, perches "
    "et fondations ne changent pas (poulie à 8 studs, gorge à ±2,5). Les emplacements de couleur (`slots` : BottomHouse, "
    "BottomRoof, BottomBase) n'existent plus sur le modèle : soit on ne personnalise pas la gare au palier 1, soit "
    "`ApplyColors` vise `_BlockDark` / `_BlockLight`. La fondation R3 (greybox `Metal`) peut prendre la couleur `BlockTimber`.",
    "2. **Guichet** (`CounterService.makeModel`, branche `else`, niveau 1 seulement) : cloner `MET_Assets.Buildings."
    "MET_Building_Counter_L1` au point `Counter` (pivot au centre du bureau, sans rotation, comme le greybox) et "
    "`MET_Building_Counter_Mat_L1` au point `CounterMat` ; `PrimaryPart` = une pièce du modèle (ex. `_Sign_BlockLight`). Aux "
    "niveaux 2 à 4, garder les pièces actuelles (`addLevelPieces` + `MET_Building_Counter_Trim`) : leurs murs se "
    "superposeraient aux parois du niveau 1. Texte « Billets » sur l'enseigne vierge si ui-ux le souhaite.",
    "3. **Panneau d'accueil** : `LookRules.FixtureAssets.WelcomeSign[1] = { \"Signage/MET_Sign_Welcome_A_Look1\" }`, "
    "boucle de `signAsset` jusqu'à 1 (et non 2), entrée `MET_Sign_Welcome_A_Look1_Sign_BlockLight` ajoutée à `SIGN_BOARDS`.",
]

LIMITS = [
    "Rien n'est importé : statut **généré, exporté, FBX relu**. Captures Studio en qualité haute et basse (éclairage "
    "Realistic) à faire à l'import, avec un Play pour voir les câbles du code passer dans la gorge de la poulie.",
    "« Le poteau gauche du panneau STATION DE STEVE » est interprété comme le **poteau greybox du panneau d'accueil** "
    "(1,5 × 7,5 studs, `CounterService`), posé 16 studs devant le portique `MET_Wake_StationSign` dont les poteaux sont fins. "
    "À confirmer par une capture : si c'est autre chose, ce lot ne le corrige pas.",
    "Écart assumé avec le tableau §32.1 (palier 1 = « dalle de toit plate ») : la cabane du perchman et le guichet ont un toit "
    "en pente, pour ne plus lire « cube » (retour du créateur). Couleurs et matières restent celles du palier 1.",
    "Les SurfaceAppearance ne sont pas utilisées (palier 1 sans grain, DEC-077) : la finition n'en posera aucune.",
    "Tapis `MET_Building_Counter_Mat_L1` : 0,2 stud de haut seulement ; si `FinishImport` (mise à l'échelle sur la hauteur) "
    "s'écarte de plus de 2 % en X ou en Z, le recaler sur sa largeur (4 studs), comme le tapis d'embarquement du kit P1 "
    "(`import-kit-phase3-2026-12-06.md`).",
    "Les clés `Block*`, `BlockIron` et `Pane` ne sont pas dans la copie Studio d'ApplyPalette : la finition les pose (table "
    "`EXTRA`) ; un avertissement « clé inconnue » d'ApplyPalette est sans conséquence.",
]

V.run_pipeline(root, "model_debut_premium.py", "debut", "Début premium : gare du téléski, guichet niveau 1, panneau d'accueil v1",
               SPECS, render_fn=render_sheet, do_render=DO_RENDER,
               fiche=dict(intro=INTRO, limits=LIMITS, sections=[("Branchement proposé (Lead)", BRANCH)]),
               finish_title="debut premium (gare du teleski, guichet niveau 1, panneau d'accueil v1)", category=CAT,
               fiche_prefix="import", finish_prefix="finish")
print("DEBUT_PREMIUM_DONE", flush=True)
