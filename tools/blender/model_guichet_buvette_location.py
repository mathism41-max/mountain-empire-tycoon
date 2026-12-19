# model_guichet_buvette_location.py : guichet et buvette dans le style de la location (demande du createur, 2026-12-19).
#   MET_Building_Counter_L1 : guichet niveau 1 (memes noms de modele et de pieces que l'actuel : le code les cherche)
#   MET_Place_Buvette_A     : buvette de la place (meme nom que l'actuelle)
# Reference de style : MET_Building_Rental_L1_Look1 (model_palier1_bois.py) : cabane a pignon en facade, toit a 28 degres
# enneige, poteaux et sabliere brun sombre, murs brun fonce, encadrements brun clair, plateau et enseigne sable, socle de
# pierre, une lanterne. Blocs lisses (SmoothPlastic), aucune texture.
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main. Les modeles actuels ne sont PAS ecrases
# (assets/models/kit_debut/counter_l1.fbx, assets/models/debut_place/buvette.fbx restent en place).
# Usage : blender --background --factory-startup --python tools/blender/model_guichet_buvette_location.py -- <racine>
#         [--tiles=<dossier temporaire>]   (rendus de controle ; assembles par sheet_guichet_buvette_location.py)
# Sorties : assets/models/style_location/{guichet,buvette}_location.fbx (+ _parts.json),
#   assets/blender/style_location/guichet_buvette_location.blend, tools/blender/finish_guichet_buvette_location_studio.luau.
# Construction en studs, export en metres (1 stud = 0,28 m), origine au sol, facade +Y Blender = -Z Roblox.
import bpy, sys, os, math, json
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import debut_common as D

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
TILES = next((x.split("=", 1)[1] for x in argv if x.startswith("--tiles=")), None)
CAT = "style_location"
DATE = "2026-12-19"

# cles et couleurs de la location (model_palier1_bois.py)
S.register_keys(dict(S.BLOCK_KEYS))
KEYS = {
    "BlockIron": ("2A2D33", "SmoothPlastic", 0.55, 0.0, True, "fer lisse gris tres fonce"),
    "BlockSand": ("C4A06E", "SmoothPlastic", 0.60, 0.0, True, "brun sable : plateaux, enseignes vierges"),
    "Primary": ("5A3B26", "SmoothPlastic", 0.60, 0.0, True, "porte"),
    "Secondary": ("A27A52", "SmoothPlastic", 0.60, 0.0, True, "encadrements"),
}
S.register_keys(KEYS)
K.PALETTE.update(KEYS)
# pieces dont la couleur ne suit pas le nom : le code cherche « Sign_BlockLight », la location a une enseigne sable
OVERRIDE = {"MET_Building_Counter_L1_Sign_BlockLight": "BlockSand"}
T_, L_, D_, ST, IR, SA, SE = ("BlockTimber", "BlockLight", "BlockDark", "BlockStone", "BlockIron", "BlockSand", "Secondary")
TP = math.tan(R(28.0))           # pente de la location


# =========================================================================================================== pieces communes
def gable_roof(a, half, ov, wt, y0, y1, slab, snow, rake_h, rake_t, gables):
    """Toit a deux pans, faitage le long de Y, en 2 profils extrudes : pas de jour ni de neige sous le faitage.
    half = demi-largeur des murs, ov = debord, y0/y1 = bouts du toit hors planches de rive, gables = [(y0, y1)]."""
    e = half + ov
    ridge = wt + TP * half

    def un(x):
        return ridge - TP * abs(x)                                                      # sous-face
    a.prism_y(L_, [(-e, un(e)), (0, ridge), (e, un(e)), (e, un(e) + slab), (0, ridge + slab), (-e, un(e) + slab)], y0, y1)
    s = e - 0.06
    b = 0.95 if half > 5 else 0.7                                                      # bourrelet de faitage
    st = lambda x: un(x) + slab + snow
    prof = [(-s, un(s) + slab - 0.02), (0, ridge + slab - 0.02), (s, un(s) + slab - 0.02),
            (s, st(s) - 0.16), (s - 0.16, st(s - 0.16)), (b, st(b)), (b * 0.6, st(0) + 0.1), (-b * 0.6, st(0) + 0.1),
            (-b, st(b)), (-(s - 0.16), st(s - 0.16)), (-s, st(s) - 0.16)]
    a.prism_y("Snow", prof, y0 + 0.04, y1 - 0.04)
    lo, hi = -0.16, rake_h - 0.16
    r = e + 0.04
    rake = [(-r, un(r) + lo), (0, ridge + lo), (r, un(r) + lo), (r, un(r) + hi), (0, ridge + hi), (-r, un(r) + hi)]
    for ya, yb in ((y0 - rake_t, y0), (y1, y1 + rake_t)):
        a.prism_y(T_, rake, ya, yb)
    for ya, yb in gables:
        a.prism_y(D_, [(-half, wt - 0.02), (half, wt - 0.02), (0, ridge + 0.02)], ya, yb)
    return un, ridge


def block_lantern(a, x, y, z):
    """Lanterne de la location sur une face +Y (y = face du mur, z = bas de la vitre). Renvoie le centre de la vitre."""
    yc = y + 0.5
    a.bx(IR, (x - 0.08, y - 0.02, z + 0.9), (x + 0.08, yc + 0.1, z + 1.05))
    a.bx(IR, (x - 0.3, yc - 0.3, z + 0.75), (x + 0.3, yc + 0.3, z + 0.91))
    a.bx("Light", (x - 0.22, yc - 0.22, z), (x + 0.22, yc + 0.22, z + 0.75))
    a.bx(IR, (x - 0.26, yc - 0.26, z - 0.1), (x + 0.26, yc + 0.26, z))
    return (x, yc, z + 0.37)


# =========================================================================================================== guichet
def b_counter(a):
    WT, XO, FL = 7.2, 4.25, 0.2
    YF, YB = 1.25, -4.2
    # socle de pierre (cotes et devant ; l'arriere reste ouvert : le joueur et la vue du tampon passent par la)
    for s in (-1, 1):
        a.bx(ST, (min(s * 3.85, s * 4.45), YB - 0.25, 0), (max(s * 3.85, s * 4.45), YF + 0.3, 0.5))
    a.bx(ST, (-3.85, 0.95, 0), (3.85, YF + 0.3, 0.5))
    a.bx(T_, (-3.9, YB - 0.1, 0), (3.9, 1.0, FL))                                        # plancher de Lea
    # poteaux d'angle, sablieres
    for s in (-1, 1):
        x0, x1 = sorted((s * 3.6, s * 4.35))
        a.bx(T_, (x0, 0.65, FL - 0.05), (x1, 1.4, WT))
        a.bx(T_, (x0, YB - 0.15, FL - 0.05), (x1, YB + 0.6, WT))
    a.bx(T_, (-4.4, 0.75, WT - 0.7), (4.4, 1.5, WT))
    a.bx(T_, (-4.4, YB - 0.2, WT - 0.4), (4.4, YB + 0.5, WT))
    # parois laterales : +X pleine (calendrier du secret a x = 4,25), -X percee d'une fenetre
    y0, y1 = YB + 0.5, 0.75
    a.bx(D_, (XO - 0.3, y0, 0.45), (XO, y1, WT + 0.1))
    hy0, hy1, hz0, hz1 = -2.7, -0.9, 3.4, 5.6
    a.bx(D_, (-XO, y0, 0.45), (-XO + 0.3, y1, hz0))
    a.bx(D_, (-XO, y0, hz1), (-XO + 0.3, y1, WT + 0.1))
    a.bx(D_, (-XO, y0, hz0), (-XO + 0.3, hy0, hz1))
    a.bx(D_, (-XO, hy1, hz0), (-XO + 0.3, y1, hz1))
    xa, xb = -XO - 0.1, -XO + 0.1
    for (ya, yb, za, zb) in ((hy0 - 0.25, hy0, hz0, hz1), (hy1, hy1 + 0.25, hz0, hz1), (hy0 - 0.25, hy1 + 0.25, hz1, hz1 + 0.25),
                             (hy0 - 0.25, hy1 + 0.25, hz0 - 0.25, hz0)):
        a.bx(SE, (xa, ya, za), (xb, yb, zb))
    # comptoir : devanture claire, plateau sable (hauteur et profondeur inchangees), encadrement de la baie, SANS vitre
    a.bx(L_, (-3.65, 0.95, 0.45), (3.65, YF + 0.2, 2.5))
    a.bx(SA, (-3.95, 0.1, 2.45), (3.95, 1.7, 2.85))
    a.bx(L_, (-3.6, 0.3, 1.4), (3.6, 0.96, 1.5))                                         # tablette interieure
    for s in (-1, 1):
        x0, x1 = sorted((s * 3.4, s * 3.64))
        a.bx(SE, (x0, 1.0, 2.84), (x1, 1.6, WT - 0.7))
    a.bx(SE, (-3.62, 1.0, WT - 1.04), (3.62, 1.6, WT - 0.69))
    # toit, pignons, enseigne VIERGE dans le pignon comme sur la location
    gable_roof(a, XO, 0.6, WT, YB - 0.3, 2.1, 0.36, 0.42, 0.56, 0.2, [(YB - 0.05, YB + 0.25), (0.95, YF)])
    a.group = "Sign"
    a.bx(L_, (-2.05, YF - 0.02, WT + 0.17), (2.05, YF + 0.3, WT + 1.15))
    a.group = None
    lamp = block_lantern(a, -3.95, 1.4, 5.15)
    for c, sz in (((4.5, -3.0, 0), (0.39, 1.0, 0.75)), ((-4.5, -1.6, 0), (0.39, 1.3, 0.8))):
        V.drift(a, c, sz, key="Snow", sub=1)
    S.center_box(a)
    cols = V.Cols()                                                                       # identiques a l'actuel
    cols.add("Desk", (-XO, 0.1, 0), (XO, 1.6, 2.85))
    cols.add("SideL", (-XO, -4.2, 0), (-XO + 0.3, 1.3, 7.6))
    cols.add("SideR", (XO - 0.3, -4.2, 0), (XO, 1.3, 7.6))
    markers = {
        "Staff": ((0, -2.375, 0.2), (0, 1, 0)),
        "TicketSlot": ((0, 1.3, 3.2), (0, 1, 0)),
        "Sign": ((0, YF + 0.3, WT + 0.66), (0, 1, 0)),
        "Calendar": ((XO + 0.03, 0, 4.0), (1, 0, 0)),
        "Lamp": (lamp, None),
    }
    return dict(cols=cols, markers=markers)


# =========================================================================================================== buvette
def b_buvette(a):
    X0, X1, YF, YK, WT = -6.6, 6.6, 3.5, -4.5, 8.9
    cols = V.Cols()
    # socle, plancher, poteaux, sablieres
    a.bx(ST, (X0 - 0.65, YK - 0.65, 0), (X1 + 0.65, YF + 1.05, 0.4))
    a.bx(T_, (X0 + 0.2, YK + 0.1, 0.35), (X1 - 0.2, YF + 0.2, 0.5))
    for x in (X0, X1):
        for y in (YK, YF):
            a.bx(T_, (x - 0.5, y - 0.5, 0.35), (x + 0.5, y + 0.5, WT))
    a.bx(T_, (X0 - 0.55, YF - 0.1, WT - 0.7), (X1 + 0.55, YF + 0.55, WT))
    a.bx(T_, (X0 - 0.55, YK - 0.55, WT - 0.7), (X1 + 0.55, YK + 0.1, WT))
    a.bx(T_, (X0 - 0.3, YK, WT - 0.65), (X0 + 0.3, YF, WT + 0.1))
    # murs : fond et droite pleins, muret et tablette a gauche (comptoir lateral, comme l'actuelle)
    a.bx(D_, (X0, YK - 0.25, 0.35), (X1, YK + 0.2, WT))
    a.bx(D_, (X1 - 0.2, YK, 0.35), (X1 + 0.25, YF, WT + 0.1))
    a.bx(D_, (X0 - 0.25, YK, 0.35), (X0 + 0.2, YF, 3.6))
    a.bx(SA, (X0 - 0.85, YK + 0.5, 3.55), (X0 + 0.4, YF - 0.5, 3.95))
    # comptoir et encadrement de la grande baie
    a.bx(L_, (X0 + 0.45, YF + 0.1, 0.35), (X1 - 0.45, YF + 0.9, 3.6))
    a.bx(SA, (X0 + 0.3, YF - 0.2, 3.55), (X1 - 0.3, YF + 1.5, 3.95))
    for s in (-1, 1):
        x0, x1 = sorted((s * 5.74, s * 6.12))
        a.bx(SE, (x0, YF - 0.05, 3.94), (x1, YF + 0.65, WT - 0.7))
    a.bx(SE, (-6.12, YF - 0.05, WT - 1.08), (6.12, YF + 0.65, WT - 0.69))
    # fond : meuble, plan de travail, 2 etageres (bouteilles, tasses), marmite de chocolat, conduit du poele
    a.bx(T_, (X0 + 0.4, YK + 0.15, 0.45), (X1 - 0.4, YK + 1.6, 3.2))
    a.bx(L_, (X0 + 0.3, YK + 0.15, 3.18), (X1 - 0.25, YK + 1.8, 3.5))
    for z in (4.8, 6.6):
        a.bx(L_, (X0 + 0.5, YK + 0.15, z), (2.6, YK + 1.2, z + 0.25))
        for i in range(6):
            x = -5.5 + i * 1.45
            if z < 5:
                a.bx(SA if i % 2 else ST, (x - 0.28, YK + 0.45, z + 0.24), (x + 0.28, YK + 1.0, z + 0.78))       # tasses
            else:
                k = T_ if i % 2 else IR
                a.bx(k, (x - 0.24, YK + 0.45, z + 0.24), (x + 0.24, YK + 0.93, z + 0.95))                       # bouteilles
                a.bx(k, (x - 0.1, YK + 0.59, z + 0.94), (x + 0.1, YK + 0.79, z + 1.25))
    a.cyl(IR, 0.6, 1.5, (3.6, YK + 1.0, 3.48), seg=8, smooth=False)
    a.cyl(ST, 0.64, 0.18, (3.6, YK + 1.0, 4.98), seg=8, smooth=False)
    a.bx(IR, (3.48, YK + 0.88, 5.15), (3.72, YK + 1.12, 5.35))
    px, py = 4.6, YK + 0.9
    a.cyl(IR, 0.32, 14.2 - 3.48, (px, py, 3.48), seg=8, smooth=False)
    a.cyl(IR, 0.55, 0.45, (px, py, 14.18), seg=8, r2=0.12, smooth=False)
    for x in (-3.4, -2.6, 2.4):                                                           # tasses sur le comptoir
        a.bx(ST, (x - 0.24, YF + 0.45, 3.94), (x + 0.24, YF + 0.93, 4.42))
    # toit, pignons, enseigne vierge (6,0 x 1,5 comme la location)
    ov, ya, yb = 0.9, YK - 1.0, YF + 1.2
    un, ridge = gable_roof(a, X1, ov, WT, ya, yb, 0.5, 0.5, 0.7, 0.28, [(YK - 0.2, YK + 0.2), (YF - 0.1, YF + 0.3)])
    a.group = "Sign"
    a.bx(SA, (-3.0, YF + 0.28, WT + 0.3), (3.0, YF + 0.65, WT + 1.8))
    a.group = None
    # petite guirlande sous la planche de rive avant (groupe que le code peut cacher)
    a.group = "Garland"
    for s in (-1, 1):
        for i in range(5):
            x = s * (0.75 + i * 1.5)
            a.box("Light", (0.3, 0.3, 0.36), (x, yb + 0.28 + 0.13, un(x) + 0.16))
    a.group = None
    l2 = block_lantern(a, X1, YF + 0.5, 5.9)
    l1 = block_lantern(a, X0, YF + 0.5, 5.9)
    # cabanon : murs, poteaux, porte et encadrement de la location, appentis enneige sous le debord du grand toit
    S0, S1, SY0, SY1 = X1 + 0.3, X1 + 4.6, YK - 0.2, YK + 5.2
    p = math.tan(R(15.0))

    def su(x):
        return 6.9 - p * (x - S0)
    a.bx(ST, (S0, SY0 - 0.15, 0), (S1 + 0.15, SY1 + 0.15, 0.4))
    a.prism_y(D_, [(S0, 0.35), (S1, 0.35), (S1, su(S1) + 0.02), (S0, su(S0) + 0.02)], SY0, SY1)
    for y in (SY0, SY1):
        a.bx(T_, (S1 - 0.45, y - 0.2, 0.35), (S1 + 0.1, y + 0.2, su(S1)))
    a.bx("Primary", (S0 + 0.95, SY1 - 0.05, 0.4), (S0 + 3.05, SY1 + 0.12, 5.0))
    for (x0, x1, z0, z1) in ((0.65, 0.96, 0.4, 5.3), (3.04, 3.35, 0.4, 5.3), (0.65, 3.35, 4.99, 5.3)):
        a.bx(SE, (S0 + x0, SY1 - 0.05, z0), (S0 + x1, SY1 + 0.25, z1))
    a.bx(IR, (S0 + 1.15, SY1 + 0.1, 2.6), (S0 + 1.38, SY1 + 0.3, 3.15))
    r0, r1 = S0 + 0.2, S1 + 0.6
    a.prism_y(L_, [(r0, su(r0)), (r1, su(r1)), (r1, su(r1) + 0.35), (r0, su(r0) + 0.35)], SY0 - 0.5, SY1 + 0.6)
    a.prism_y("Snow", [(r0, su(r0) + 0.33), (r1 - 0.05, su(r1) + 0.34), (r1 - 0.05, su(r1) + 0.62), (r1 - 0.2, su(r1) + 0.82),
                       (r0, su(r0) + 0.78)], SY0 - 0.46, SY1 + 0.56)
    a.prism_y(T_, [(r0, su(r0) - 0.12), (r1 + 0.04, su(r1) - 0.12), (r1 + 0.04, su(r1) + 0.42), (r0, su(r0) + 0.42)], SY1 + 0.6,
              SY1 + 0.8)
    # 4 tabourets et 2 tonneaux, aux places de l'actuelle
    for k, x in enumerate((-4.2, -1.4, 1.4, 4.2)):
        y = YF + 2.6
        a.bx(SA, (x - 0.6, y - 0.6, 2.5), (x + 0.6, y + 0.6, 2.75))
        for dx in (-0.42, 0.42):
            for dy in (-0.42, 0.42):
                a.bx(T_, (x + dx - 0.1, y + dy - 0.1, 0), (x + dx + 0.1, y + dy + 0.1, 2.52))
        a.bx(T_, (x - 0.42, y - 0.06, 0.9), (x + 0.42, y + 0.06, 1.08))
        cols.add(f"Stool_{k + 1}", (x - 0.65, y - 0.65, 0), (x + 0.65, y + 0.65, 2.8))
    for (x, y, r, h) in ((X0 - 2.0, YF + 0.6, 1.0, 3.1), (X0 - 2.2, YF - 2.0, 0.9, 2.7)):
        D.barrel(a, (x, y, 0), r=r, h=h, wood=L_, hoop=IR)
        a.cyl("Snow", r * 0.78, 0.16, (x, y, h - 0.02), seg=8, r2=r * 0.6, smooth=False)
        cols.add(f"Barrel_{len(cols)}", (x - r, y - r, 0), (x + r, y + r, h))
    for c, sz in (((X0 - 0.5, YK - 0.5, 0), (1.5, 1.0, 0.6)), ((S1 + 0.1, SY0 + 0.6, 0), (0.95, 1.4, 0.55))):
        V.drift(a, c, sz, key="Snow", sub=1)
    # meme boite que l'actuelle (25,39 x 14,63 x 16,79) : pivot, emprise et ligne FinishImport inchanges
    V.anchor(a, (-12.695, -8.395, 0.0), (12.695, 8.395, 14.63))
    cols.add("Deck", (X0 - 0.6, YK - 0.5, 0), (X1 + 0.6, YF + 0.3, 0.5))
    cols.add("Back", (X0 - 0.5, YK - 0.6, 0), (X1 + 0.5, YK + 1.8, 10.0))
    cols.add("SideR", (X1 - 0.5, YK, 0), (X1 + 0.5, YF + 0.5, 10.0))
    cols.add("SideL", (X0 - 0.9, YK, 0), (X0 + 0.5, YF + 0.5, 4.0))
    cols.add("Counter", (X0 + 0.3, YF - 0.2, 0), (X1 - 0.3, YF + 1.5, 3.95))
    cols.add("Shed", (S0, SY0, 0), (S1, SY1, 8.0))
    markers = {"Steam": ((3.6, YK + 1.0, 5.9), None), "Sign": ((0.0, YF + 0.65, WT + 1.05), (0, 1, 0)),
               "Lights_1": (l1, None), "Lights_2": (l2, None), "Smoke_1": ((px, py, 14.984), None),
               "Vendor": ((0.0, YF - 1.6, 0.5), (0, 1, 0))}
    for k, x in enumerate((-4.2, -1.4, 1.4, 4.2)):
        markers[f"Order_{k + 1}"] = ((x, YF + 2.6, 2.75), (0, -1, 0))
    markers["Garland"] = ((0.0, yb + 0.41, ridge), None)
    return dict(cols=cols, markers=markers)


# =========================================================================================================== rendus
def scene_setup(sc):
    K.add_ground(sc, 600 * V.U)
    K.setup_render(sc, res=(1600, 900), samples=48)
    sun = next(o for o in sc.objects if o.type == "LIGHT")
    sun.rotation_euler = (R(-52), 0, R(32))                                              # soleil devant, a gauche
    sun.data.energy = 3.4


def sign_text(coll, text, at, h):
    """Texte du jeu (SurfaceGui creme, contour brun), rendu seulement."""
    out = []
    for dy, off, col in ((0.03, 0.035, "3A2616"), (0.06, 0.0, "F4E9D8")):
        cu = bpy.data.curves.new("SignText", "FONT")
        cu.body, cu.align_x, cu.align_y, cu.size, cu.offset = text, "CENTER", "CENTER", h * V.U, off * V.U
        cu.materials.append(V.simple_mat("M_Txt" + col, col, 1.0))
        o = bpy.data.objects.new("SignText", cu)
        o.matrix_world = Matrix.Translation(Vector((at[0], at[1] + dy, at[2])) * V.U) @ Matrix.Rotation(R(180), 4, "Z") @ Matrix.Rotation(R(90), 4, "X")
        coll.objects.link(o)
        out.append(o)
    return out


def camera(sc, eye, target, lens):
    for o in [o for o in sc.objects if o.type == "CAMERA"]:
        bpy.data.objects.remove(o)
    cd = bpy.data.cameras.new("Cam")
    cd.lens, cd.clip_start, cd.clip_end = lens, 0.02, 500
    cam = bpy.data.objects.new("Cam", cd)
    e, t = Vector(eye) * V.U, Vector(target) * V.U
    cam.location = e
    cam.rotation_euler = (t - e).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam


def render_all(sc, built, out):
    os.makedirs(out, exist_ok=True)
    scene_setup(sc)
    K.PALETTE["Accent"] = ("4A3020", "SmoothPlastic", 0.60, 0.0, True, "planches de rive de la location")
    K.PALETTE.setdefault("Pane", ("CFE3F0", "Glass", 0.05, 0.0, False, "vitre claire"))
    refc = bpy.data.collections.new("Refs")
    sc.collection.children.link(refc)

    def fbx(rel):
        obs = S.import_fbx_piece(root, rel, refc)
        bpy.context.view_layer.update()
        for o in obs:
            if o.name.split(".")[0].endswith("_Pane"):
                o.data.materials[0] = V.simple_mat("M_Pane_prev", "CFE3F0", 0.05, alpha=0.55)
        return obs
    sources = {
        "rental": fbx("assets/models/kit_palier1/rental_l1_look1.fbx"),
        "counter_old": fbx("assets/models/kit_debut/counter_l1.fbx"),
        "buvette_old": fbx("assets/models/debut_place/buvette.fbx"),
        "lea": fbx("assets/models/characters/npc_lea.fbx"),
        "counter": built[0]["objs"], "buvette": built[1]["objs"],
    }
    for obs in sources.values():
        for o in obs:
            o.hide_render = True
    live = []

    def put(key, x=0.0, rotz=0.0):
        live.extend(S.place_copy(sources[key], refc, loc=(x, 0, 0), rotz=rotz))

    def lea(x, y, z):
        live.extend(S.place_copy(sources["lea"], refc, loc=(x, y, z)))

    def avatar(x, y):
        live.extend(V.person(refc, x, y))

    def text(t, at, h):
        live.extend(sign_text(refc, t, at, h))

    def clear():
        for o in live:
            bpy.data.objects.remove(o)
        live.clear()

    def shot(name, eye, target, lens, res):
        camera(sc, eye, target, lens)
        sc.render.resolution_x, sc.render.resolution_y = res
        K.render_to(sc, os.path.join(out, name + ".png"))

    def setup(key, x=0.0):
        """Batiment, texte d'enseigne, personnel et client a x."""
        put(key, x)
        if key == "rental":
            text("Location", (x, 4.85, 9.4), 1.35)
            avatar(x + 2.75, 7.2)
        elif key.startswith("counter"):
            new = key == "counter"
            text("Billets", (x, 1.55 if new else 1.4, 7.86 if new else 7.02), 0.95 if new else 0.85)
            lea(x, -2.375, 0.2)                                                           # repere Staff exact
            avatar(x - 2.5, 4.6)
        else:
            new = key == "buvette"
            if new:
                text("Buvette", (x, 4.15, 9.95), 1.35)
            avatar(x - 6.6, 8.2)
    # 1. les trois cote a cote, memes lumiere et echelle, a hauteur de joueur (vue de face, +X a gauche)
    for key, x in (("rental", 22.5), ("counter", 5.0), ("buvette", -15.0)):
        setup(key, x)
    shot("trio", (18.0, 88.0, 9.0), (3.0, 0.0, 6.6), 46, (2400, 780))
    clear()
    # 2. et 3. vue 3/4 et face de chacun ; 4. avant
    q = dict(rental=((17, 25, 7.0), (0, 0, 5.8)), counter=((12, 18.5, 6.5), (0, 0, 4.9)), buvette=((-20, 30, 7.5), (0.6, 0, 6.2)))
    fr = dict(rental=((0, 34, 6.0), (0, 0, 6.0)), counter=((0, 25, 5.4), (0, 0, 5.0)), buvette=((1.5, 43, 6.5), (1.5, 0, 6.6)))
    for key in ("rental", "counter", "buvette"):
        setup(key)
        shot("q_" + key, *q[key], 38, (1000, 800))
        shot("f_" + key, *fr[key], 45, (1000, 800))
        clear()
    for key in ("counter", "buvette"):
        setup(key + "_old")
        shot("old_" + key, *q[key], 38, (1000, 800))
        clear()
    # controles : arriere du guichet (joueur sur le tapis), vue du tampon (Config StampView), dos et cabanon de la buvette
    put("counter"); lea(0, -2.375, 0.2)
    shot("c_back", (5, -20, 8.5), (0, 0, 4.2), 38, (1000, 800))
    shot("c_side", (-18, 6, 6), (0, -1, 4.8), 38, (1000, 800))
    shot("c_calendar", (18, -4, 6), (0, -1, 4.8), 38, (1000, 800))
    clear()
    put("counter"); avatar(0, 4.5)
    hide = ("Counter_L1_Pane", "Counter_L1_BlockTimber", "Counter_L1_BlockDark", "Counter_L1_Snow", "Counter_L1_Sign_BlockLight")
    for o in live:
        if o.name.split(".")[0].endswith(hide):
            o.hide_render = True
    e = Vector((0.1, -1.35, 5.2))
    shot("c_stamp", e, e + Vector((0, math.cos(R(24)), -math.sin(R(24)))), 18 / (math.tan(R(28)) * 16 / 9), (1280, 720))
    clear()
    put("buvette"); avatar(0, 1.9)
    shot("b_back", (20, -28, 11), (0.6, 0, 5.8), 38, (1000, 800))
    shot("b_shed", (22, 26, 9), (2, 0, 5.8), 38, (1000, 800))
    shot("b_in", (1.5, 17, 7.5), (0, -2, 5.6), 32, (1000, 800))
    clear()


# =========================================================================================================== lot
SPECS = [dict(name="MET_Building_Counter_L1", folder="Buildings", builder=b_counter, budget=2500, file="guichet_location"),
         dict(name="MET_Place_Buvette_A", folder="Place", builder=b_buvette, budget=5000, file="buvette_location")]

sc = K.reset_scene()
top = bpy.data.collections.new("MET_" + CAT)
sc.collection.children.link(top)
built = []
for s in SPECS:
    b = V.make(s["name"], s["builder"], top)
    b["spec"] = s
    for o in b["objs"]:
        if o.name in OVERRIDE:
            o.data.materials[0] = K.material(OVERRIDE[o.name])
        o.hide_render = o.name.endswith("_Anchor")
    vis = [o for o in b["objs"] if not o.name.endswith("_Anchor")]
    mn, mx = V.bbox_studs(vis)
    b["vis"] = (tuple(round(c, 2) for c in mn), tuple(round(c, 2) for c in mx))
    V.export_fbx(b["objs"], os.path.join(root, "assets", "models", CAT, s["file"] + ".fbx"))
    built.append(b)
V.save_blend(os.path.join(root, "assets", "blender", CAT, "guichet_buvette_location.blend"))
if TILES:
    render_all(sc, built, TILES)

models = []
for b in built:
    s, info = b["spec"], b["info"]
    path = os.path.join(root, "assets", "models", CAT, s["file"] + ".fbx")
    rr = V.reread(path)
    ok = rr["triangles"] == b["tris"] <= s["budget"] and not rr["below_ground"]
    print(f"FBX_REREAD {s['name']} tris={rr['triangles']} parts={len(rr['parts'])} size_studio={rr['size_studio']} "
          f"visible_blender={b['vis']} budget={s['budget']} ok={ok}", flush=True)
    models.append(dict(name=s["name"], folder=s["folder"], size=rr["size_studio"], parts=len(rr["parts"]), cols=info["cols"],
                       markers=info["markers"]))
    with open(path[:-4] + "_parts.json", "w", encoding="utf-8") as f:
        json.dump(dict(name=s["name"], triangles=rr["triangles"], parts=rr["parts"], size_studio=rr["size_studio"],
                       markers={k: [round(c, 3) for c in V.rb(p)] for k, (p, _) in info["markers"].items()},
                       colliders=[c["name"] for c in info["cols"]], date=DATE), f, indent=1, ensure_ascii=False)

# script de finition : celui du kit, plus les pieces dont la couleur ne suit pas le nom
fin = os.path.join(root, "tools", "blender", "finish_guichet_buvette_location_studio.luau")
V.write_finish(fin, "guichet et buvette, style de la location", models, "model_guichet_buvette_location.py")
txt = open(fin, encoding="utf-8").read()
old = "local extra = EXTRA[key]"
assert txt.count(old) == 1, "write_finish a change : table OVERRIDE a rebrancher"
txt = txt.replace(old, "local extra = EXTRA[OVERRIDE[part.Name] or key]")
txt = txt.replace("type Box = {", "-- Couleur différente de la clé du nom (enseigne sable comme la location ; le nom est celui que le code cherche)\n"
                  "local OVERRIDE: { [string]: string } = {\n" + "".join(f"\t{k} = \"{v}\",\n" for k, v in OVERRIDE.items()) + "}\n\ntype Box = {", 1)
open(fin, "w", encoding="utf-8", newline="\n").write(txt)
print("GUICHET_BUVETTE_DONE", flush=True)
