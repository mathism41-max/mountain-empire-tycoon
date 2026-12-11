# model_debut_arche.py : arche d'entree du nouveau debut (DEC-137, DEC-139), `MET_Landmark_WelcomeArch_B`.
# Proprietaire : art-blender-artist.
# MODELE : planche technique du createur 228 (`assets/references/canva/228_arche-belle-techniques.jpg`, vues de face, de
# cote, de dessus et enseigne) : charpente a deux pans et croisillons, poutre-enseigne galbee (montagne et flocons sculptes),
# 2 piliers en pierre prolonges par des murets bas, jambes de force inclinees, 2 lanternes sur potence. Etats de la
# planche 214 (case 9 au depart, case 10 au niveau 10).
# DIMENSIONS : plan precis du Lead (`docs/design/NOUVEAU_DEBUT_PLAN_PRECIS.md` §2 et §5.1) : piliers 2 x 2 m aux x = ±7,5 m
# de l'axe, passage libre 13 m (32,5 studs), couches `ArchLayer` du contrat `src/shared/Types/NewStart.luau`.
# L'ancienne arche `MET_Landmark_WelcomeArch_A` est gardee (rien n'est supprime ni remplace).
# UN SEUL modele : base `Case9` (6 MeshParts) + 8 couches cachees par la finition et montrees par le code (14 MeshParts).
# Couches sans piece : `PillarLanterns` (vitres `_Glass` allumees), `StopShelter` (abri, autre modele), `NightGlow` (code).
# Aucun texte, aucune marque (DEC-050).
# Usage : blender --background --factory-startup --python tools/blender/model_debut_arche.py -- <racine> [--no-render]
# Repere (studs) : origine au sol au centre du passage ; facade (cote navette, lanternes) vers +Y Blender = -Z Roblox.
# Le joueur qui arrive regarde vers -Y Blender (vers la montagne) : sa GAUCHE = +X (= +X Roblox, comme le plan), sa
# DROITE = -X (plaque skieurs, panneau « Forfait famille »).
import bpy, sys, os, math
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import debut_common as D

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
NAME = "MET_Landmark_WelcomeArch_B"

# ------------------------------------------------------------------------------------------------ dimensions (studs)
PX = 18.75                      # axe des piliers (7,5 m)
PH = 2.5                        # demi-cote du pilier (2 x 2 m)
P_TOP = 7.6                     # haut de la maconnerie
CAP = 8.3                       # dessus du chaperon (pied des poteaux)
WALL_X = 25.25                  # bout des murets bas (1,6 m de muret de chaque cote)
WALL_H = 4.2
STRUT_X = 27.4                  # pied des jambes de force (sabot de fer)
YT = 1.6                        # plans des fermes (avant +YT, arriere -YT)
POST = 1.1                      # demi-section des poteaux (2,2 studs = 62 cm, bois epais de la planche 228)
TIE = (17.0, 18.6)              # poutre basse (porte l'enseigne) : passage libre 17 studs (4,8 m) de haut
ENT = (22.0, 23.4)              # entrait haut (pied de la charpente)
Z_PLATE = 23.6                  # sous-face des voliges au droit des poteaux
PITCH = 27.0
SNOW = 2.0                      # epaisseur de la neige du toit
TANP = math.tan(R(PITCH))
XE = 23.4                       # bord des voliges (horizontal)
YB = 5.6                        # demi-profondeur des voliges
YS = 6.2                        # demi-profondeur de la neige du toit (= limite de la boite du modele en Y)
SX = 13.5                       # demi-largeur de la poutre-enseigne
SZ0, SZ1, SZA = TIE[1], 22.9, 25.0   # enseigne : bas, haut des epaules, sommet du galbe
SY0, SY1 = 2.15, 2.75           # epaisseur de l'enseigne (devant la ferme avant)
PL_Y = (2.9, 5.3)               # bacs a sapin devant les piliers
FLAG_X = 25.0                   # mats des drapeaux des partenaires (sur le bout des murets)

# couches (`ArchLayer`) qui ont une MeshPart cachee par la finition
GROUPS = ["Poster", "Speaker", "PotFirs", "FamilySign", "Garlands", "LitSign", "DecoratedFirs", "PartnerFlags"]
# niveau visible -> couches (plan precis §5.1) ; lumieres ajoutees (budget 8 : 7 ici + 1 dans l'abri)
LEVELS = [
    (0, ["Case9"], 0, "Arche de la case 9 (planche 228) : charpente, toit enneigé, piliers et murets en pierre, "
                      "poutre-enseigne sculptée, jambes de force, 2 lanternes sur potence **éteintes**, bacs vides pleins de neige."),
    (1, ["PillarLanterns"], 2, "Lanternes allumées : vitres `_Glass` en Neon chaud (attribut `GlowColor`) + 2 PointLight "
                               "aux repères `Lantern_Left` / `Lantern_Right` ; flamme douce."),
    (2, ["Poster"], 0, "Grande affiche suspendue sous la poutre basse (`…_Poster_WoodLight`) ; image posée par le jeu en "
                       "SurfaceGui au repère `Poster` (aucun texte modélisé)."),
    (3, ["Speaker", "PotFirs"], 0, "Haut-parleur en bois sur le poteau gauche (`…_Speaker_WoodDark`, radio douce au repère "
                                   "`Speaker`) et 2 petits sapins dans les bacs (`…_PotFirs_Fir`)."),
    (4, [], 0, "La navette devient un car (modèle de la navette, hors de l'arche)."),
    (5, ["FamilySign"], 0, "Panneau « Forfait famille » à droite, devant le muret (`…_FamilySign_WoodLight`) ; affiche en "
                           "SurfaceGui au repère `FamilySign`."),
    (6, ["Garlands"], 2, "Guirlandes lumineuses sur la charpente : 4 rives du toit et poutre basse (`…_Garlands_Light`) ; "
                         "2 PointLight faibles aux repères `Garland_Left` / `Garland_Right` ; scintillement."),
    (7, ["StopShelter"], 1, "Abri de l'arrêt décoré (modèle `MET_Place_ShuttleShelter_A`, couche `Decor` : "
                            "lanterne, guirlande, petits sapins) ; sa lumière est dans l'abri."),
    (8, ["LitSign"], 1, "Enseigne éclairée par en dessous : 3 projecteurs et réglette sous l'enseigne (`…_LitSign_Light`) "
                        "+ 1 SpotLight vers le haut au repère `SignUp`."),
    (9, ["DecoratedFirs"], 1, "Sapins en pot décorés : guirlande, boules lumineuses, étoile (`…_DecoratedFirs_Light`) ; "
                              "1 PointLight au repère `Firs` ; la navette devient le petit train ; scintillement."),
    (10, ["PartnerFlags", "NightGlow"], 1, "Drapeaux des partenaires (vierges) sur les murets (`…_PartnerFlags_Fabric`), "
                                          "qui ondulent ; ambiance de nuit de la case 10 : halo chaud au sol (`Glow`), "
                                          "neige qui scintille (`SnowFx`)."),
]
LAYER_LEVEL = {g: lv for lv, gs, _, _ in LEVELS for g in gs}


def ZU(ax):
    """Sous-face des voliges a la distance horizontale ax de l'axe."""
    return Z_PLATE + (PX - ax) * TANP


def bxs(a, key, x0, y0, z0, x1, y1, z1, **kw):
    mn = (min(x0, x1), min(y0, y1), min(z0, z1))
    mx = (max(x0, x1), max(y0, y1), max(z0, z1))
    return a.bx(key, mn, mx, **kw)


def slope_box(a, key, s, x_from, x_to, y_half, thick, lift, bevel=0.0, smooth=False):
    """Planche inclinee sur le versant s, de x_from a x_to (horizontal), posee sur la sous-face + lift."""
    p = R(PITCH)
    xc = s * (x_from + x_to) / 2
    L = (x_to - x_from) / math.cos(p)
    n = Vector((s * math.sin(p), 0, math.cos(p)))
    c = Vector((xc, 0.0, ZU(abs(xc)))) + n * (lift + thick / 2)
    return a.box(key, (L, 2 * y_half, thick), tuple(c), rot=(0, s * p, 0), bevel=bevel, smooth=smooth,
                 grain=(s * math.cos(p), 0, -math.sin(p)))


def sign_profile():
    """Contour de la poutre-enseigne galbee (x, z), sens trigonometrique : epaules plates, galbe central (planche 228)."""
    pts = [(-SX, SZ0), (SX, SZ0), (SX, SZ1)]
    n = 14
    for i in range(n + 1):
        x = SX - 2 * SX * i / n
        u = abs(x) / (SX * 0.72)
        bump = (math.cos(min(u, 1.0) * math.pi) + 1) / 2 if u < 1.0 else 0.0
        pts.append((x, SZ1 + (SZA - SZ1) * bump))
    return pts[:-1] + [(-SX, SZ1)]


# ------------------------------------------------------------------------------------------------ construction
def build(a):
    cols, markers = V.Cols(), {}
    # === piliers en pierre (assise, chaperon, neige) et murets bas ===
    for s in (-1, 1):
        x = s * PX
        side = "Left" if s > 0 else "Right"
        bxs(a, "Stone", x - PH - 0.25, -PH - 0.25, 0, x + PH + 0.25, PH + 0.25, 1.0, bevel=0.05)
        bxs(a, "Stone", x - PH, -PH, 1.0, x + PH, PH, P_TOP)
        bxs(a, "Stone", x - PH - 0.3, -PH - 0.3, P_TOP, x + PH + 0.3, PH + 0.3, CAP, bevel=0.08)
        bxs(a, "Snow", x - PH - 0.2, -PH - 0.2, CAP, x + PH + 0.2, PH + 0.2, CAP + 0.6, bevel=0.24, smooth=True)
        bxs(a, "Stone", s * (PX + PH), -1.5, 0, s * WALL_X, 1.5, WALL_H)
        bxs(a, "Stone", s * (PX + PH - 0.1), -1.7, WALL_H, s * (WALL_X + 0.15), 1.7, WALL_H + 0.35, bevel=0.06)
        bxs(a, "Snow", s * (PX + PH), -1.6, WALL_H + 0.35, s * WALL_X, 1.6, WALL_H + 0.85, bevel=0.22, smooth=True)
        cols.add(f"Pillar_{side}", (x - PH - 0.3, -PH - 0.3, 0), (x + PH + 0.3, PH + 0.3, CAP + 0.6))
        cols.add(f"Wall_{side}", (s * (PX + PH), -1.7, 0), (s * (WALL_X + 0.15), 1.7, WALL_H + 0.85))
        cols.add(f"Posts_{side}", (x - POST, -YT - POST, CAP + 0.6), (x + POST, YT + POST, ENT[1]))

    # === charpente (bois clair `rough_wood`) : poteaux, aisseliers galbes, poutre basse, entrait, fermes a croisillons ===
    for yc in (YT, -YT):
        y0, y1 = yc - 0.55, yc + 0.55
        for s in (-1, 1):
            bxs(a, "WoodLight", s * (PX - POST), yc - POST, CAP, s * (PX + POST), yc + POST, ENT[0], grain=(0, 0, 1))
            # aisselier galbe (2 troncons) sous la poutre basse
            p0 = (s * (PX - POST + 0.1), yc, 12.6)
            p1 = (s * (PX - 2.6), yc, 15.9)
            p2 = (s * (PX - 5.6), yc, TIE[0] + 0.25)
            a.beam("WoodLight", p0, p1, 0.85, 0.85)
            a.beam("WoodLight", p1, p2, 0.85, 0.85)
            # montants entre poutre basse et entrait, de part et d'autre de l'enseigne
            bxs(a, "WoodLight", s * (SX + 0.6), y0, TIE[1], s * (SX + 1.5), y1, ENT[0], grain=(0, 0, 1))
            # arbaletrier, aiguilles (poincons secondaires) et croisillons
            a.beam("WoodLight", (s * (PX + 1.2), yc, ZU(PX + 1.2) - 0.65), (0, yc, ZU(0) - 0.65), 1.1, 1.1)
            qx = 7.2
            bxs(a, "WoodLight", s * (qx - 0.45), y0, ENT[1], s * (qx + 0.45), y1, ZU(qx) - 0.9, grain=(0, 0, 1))
            a.beam("WoodLight", (s * 0.5, yc, ENT[1] + 0.6), (s * (qx - 0.4), yc, ZU(qx) - 1.3), 0.75, 0.75)
            a.beam("WoodLight", (s * (qx - 0.4), yc, ENT[1] + 0.5), (s * 0.5, yc, ZU(0.5) - 2.6), 0.75, 0.75)
            a.beam("WoodLight", (s * (qx + 0.4), yc, ENT[1] + 0.5), (s * (PX - 1.0), yc, ZU(PX - 1.0) - 1.0), 0.75, 0.75)
        bxs(a, "WoodLight", -(PX + 2.2), y0, TIE[0], PX + 2.2, y1, TIE[1])                                    # poutre basse
        bxs(a, "WoodLight", -(PX + 1.3), y0, ENT[0], PX + 1.3, y1, ENT[1])                                    # entrait
        bxs(a, "WoodLight", -0.55, y0, ENT[1], 0.55, y1, ZU(0) - 1.0, grain=(0, 0, 1))                        # poincon
    for s in (-1, 1):
        bxs(a, "WoodLight", s * (PX - 0.7), -YB + 0.2, ENT[0], s * (PX + 0.7), YB - 0.2, Z_PLATE, grain=(0, 1, 0))  # sabliere
        for px_ in (7.2, 13.6):
            bxs(a, "WoodLight", s * (px_ - 0.5), -YB, ZU(px_) - 0.9, s * (px_ + 0.5), YB, ZU(px_) + 0.05,
                grain=(0, 1, 0))                                                                              # pannes
        # jambe de force inclinee (du poteau vers le sol, au-dela du muret) et sabot de fer
        for yc in (YT, -YT):
            top = (s * (PX + POST - 0.1), yc, 20.6)
            foot = (s * STRUT_X, yc, 0.35)
            a.beam("WoodLight", top, foot, 1.05, 1.05)
            bxs(a, "Iron", s * (STRUT_X - 0.75), yc - 0.7, 0, s * (STRUT_X + 0.75), yc + 0.7, 0.55)
        cols.add(f"Strut_{'Left' if s > 0 else 'Right'}", (s * (STRUT_X - 1.0), -YT - 0.8, 0),
                 (s * (STRUT_X + 0.8), YT + 0.8, 2.5))
    bxs(a, "WoodLight", -0.6, -YB, ZU(0) - 1.25, 0.6, YB, ZU(0.6) - 0.02, grain=(0, 1, 0))               # faitage

    # === toit : voliges (`wood_plank_wall`), neige epaisse, corniches, faitiere, rives, abouts, glacons ===
    p = R(PITCH)
    for s in (-1, 1):
        slope_box(a, "WoodDark", s, 0.0, XE, YB, 0.45, 0.0)
        slope_box(a, "Snow", s, 0.0, XE + 0.5, YS, SNOW, 0.42, bevel=0.45, smooth=True)
        for yy in (YS - SNOW * 0.55, -YS + SNOW * 0.55):                                                                   # bourrelet des rives
            xc = s * (XE + 0.4) / 2
            n_ = Vector((s * math.sin(p), 0, math.cos(p)))
            c_ = Vector((xc, yy, ZU(abs(xc)))) + n_ * (0.42 + SNOW * 0.55)
            Lr = (XE + 0.4) / math.cos(p)
            a.cyl("Snow", SNOW * 0.55, Lr, tuple(c_ - Vector((s * math.cos(p), 0, -math.sin(p))) * (Lr / 2)),
                  rot=(0, s * (R(90) + p), 0), seg=8)
        zc = ZU(XE + 0.35) + 1.1
        a.cyl("Snow", 0.75, 2 * YS - 0.3, (s * (XE + 0.32), -YS + 0.15, zc), rot=(R(-90), 0, 0), seg=9)
        for yy in (YB + 0.2, -YB - 0.2):                                                                      # rives
            xc = s * (XE + 0.1) / 2
            a.box("WoodLight", ((XE + 0.1) / math.cos(p), 0.45, 1.15), (xc, yy, ZU(abs(xc)) - 0.12), rot=(0, s * p, 0),
                  grain=(1, 0, 0))
        for i in range(7):                                                                                    # glacons
            t = (i + 0.5) / 7
            h = 1.0 + 0.8 * abs(math.sin(4.1 * i + s))
            a.cone("Snow", 0.16, h, (s * (XE - 0.1), -YB + 2 * YB * t, ZU(XE - 0.1) - 0.05), rot=(R(180), 0, 0), seg=5)
    zr = ZU(0) + (0.45 + SNOW) / math.cos(p) - 0.75
    a.cyl("Snow", 1.05, 2 * YS - 0.1, (0, -YS + 0.05, zr), rot=(R(-90), 0, 0), seg=10)
    for yy in (YB + 0.2, -YB - 0.2):                                                                          # epis
        bxs(a, "WoodLight", -0.35, yy - 0.3, ZU(0) - 2.6, 0.35, yy + 0.3, ZU(0) + 0.7, grain=(0, 0, 1))
        a.cone("WoodLight", 0.38, 0.55, (0, yy, ZU(0) - 2.6), rot=(R(180), 0, 0), seg=4, twist=R(45), smooth=False)

    # === poutre-enseigne galbee (planche 228) : panneau sombre, bord en relief, montagne et flocons sculptes ===
    prof = sign_profile()
    vs = a.prism_y("WoodDark", prof, SY0, SY1)
    a.tag("WoodDark", vs, Vector((1, 0, 0)))
    ry0, ry1 = SY0 - 0.16, SY1 + 0.16
    for (q0, q1) in zip(prof, prof[1:] + prof[:1]):                                                          # bord en relief
        a.beam("WoodDark", (q0[0], (ry0 + ry1) / 2, q0[1]), (q1[0], (ry0 + ry1) / 2, q1[1]), ry1 - ry0, 0.5)
    peaks = [((-7.6, 19.4), (-2.0, 19.4), (-4.6, 22.0)), ((-4.4, 19.4), (4.6, 19.4), (0.1, 24.1)),
             ((2.0, 19.4), (7.6, 19.4), (4.8, 22.2))]
    for tri in peaks:
        D.tri_prism_y(a, "WoodLight", tri, ry0, ry1)
        bl, br, pk = (Vector(v) for v in tri)
        cap = [tuple(pk), tuple(pk.lerp(br, 0.3)), tuple(pk.lerp(bl, 0.3))]
        D.tri_prism_y(a, "Snow", cap, ry0 - 0.06, ry1 + 0.06)
    for s in (-1, 1):
        D.snowflake(a, "WoodLight", (s * 10.4, 0, 20.8), 1.35, ry0, ry1, bar=0.2)
    bxs(a, "Snow", -SX * 0.7, SY0 - 0.2, SZA - 0.15, SX * 0.7, SY1 + 0.2, SZA + 0.25, bevel=0.15, smooth=True)
    markers["SignFront"] = ((0.0, SY1 + 0.25, (SZ0 + SZ1) / 2), (0, 1, 0))
    markers["SignUp"] = ((0.0, SY1 + 1.2, TIE[0] - 0.4), (0, 0, 1))

    # === lanternes sur potence (face avant des poteaux avant ; vitres `_Glass`, eteintes au depart) ===
    for s in (-1, 1):
        fx, fy = s * PX, YT + POST
        a.beam("Iron", (fx, fy, 15.8), (fx, fy + 2.2, 15.8), 0.2, 0.2)
        a.beam("Iron", (fx, fy, 14.3), (fx, fy + 1.5, 15.8), 0.14, 0.14)
        bxs(a, "Iron", fx - 0.4, fy, 14.0, fx + 0.4, fy + 0.14, 16.1)
        c = V.lantern(a, (fx, fy + 1.95, 12.5), s=2.0, light_key="Glass")
        markers["Lantern_" + ("Left" if s > 0 else "Right")] = (c, None)

    # === ferrures aux assemblages, devant et derriere ===
    for yc, f in ((YT + 0.55, 1), (-YT - 0.55, -1)):
        for (bx_, bz) in ((PX, 17.8), (-PX, 17.8), (PX, 22.7), (-PX, 22.7), (SX + 1.05, 17.8), (-SX - 1.05, 17.8),
                          (SX + 1.05, 22.7), (-SX - 1.05, 22.7), (0.0, 24.0), (7.2, 24.0), (-7.2, 24.0)):
            bxs(a, "Iron", bx_ - 0.25, yc, bz - 0.25, bx_ + 0.25, yc + f * 0.12, bz + 0.25)

    # === bacs a sapin devant les piliers (vides, neige ; sapins = couche PotFirs) ===
    fy_ = (PL_Y[0] + PL_Y[1]) / 2
    for s in (-1, 1):
        x = s * PX
        bxs(a, "WoodDark", x - 1.5, PL_Y[0], 0, x + 1.5, PL_Y[1], 2.2, bevel=0.05, grain=(1, 0, 0))
        for zb in (0.35, 1.75):
            bxs(a, "Iron", x - 1.53, PL_Y[1], zb, x + 1.53, PL_Y[1] + 0.07, zb + 0.18)
        bxs(a, "Snow", x - 1.38, PL_Y[0] + 0.12, 2.1, x + 1.38, PL_Y[1] - 0.12, 2.55, bevel=0.15, smooth=True)
        cols.add(f"Planter_{'Left' if s > 0 else 'Right'}", (x - 1.5, PL_Y[0], 0), (x + 1.5, PL_Y[1], 2.6))
    for c, sz in (((PX, -3.3, 0.0), (2.3, 0.9, 0.65)), ((-PX, -3.3, 0.0), (2.0, 0.85, 0.6)),
                  ((WALL_X - 1.0, 2.1, 0.0), (1.6, 0.7, 0.55))):
        V.drift(a, c, sz, key="Snow", sub=1)

    # ================================================================================== couches (cachees au depart)
    # --- niveau 2 : grande affiche suspendue sous la poutre basse (image = SurfaceGui du jeu)
    a.group = "Poster"
    px0, px1, pz0, pz1 = -6.5, 6.5, 13.6, 16.4
    bxs(a, "WoodLight", px0, YT + 0.6, pz0, px1, YT + 0.85, pz1, grain=(1, 0, 0))
    for (ax0, az0, ax1, az1) in ((px0 - 0.25, pz1, px1 + 0.25, pz1 + 0.3), (px0 - 0.25, pz0 - 0.3, px1 + 0.25, pz0),
                                 (px0 - 0.25, pz0, px0, pz1), (px1, pz0, px1 + 0.25, pz1)):
        bxs(a, "WoodLight", ax0, YT + 0.5, az0, ax1, YT + 1.0, az1)
    for xx in (px0 + 1.2, px1 - 1.2):
        bxs(a, "WoodLight", xx - 0.15, YT + 0.62, pz1 + 0.3, xx + 0.15, YT + 0.82, TIE[0] + 0.1)
    markers["Poster"] = ((0.0, YT + 0.88, (pz0 + pz1) / 2), (0, 1, 0))
    # --- niveau 3 : haut-parleur en bois (poteau avant gauche) et petits sapins dans les bacs
    a.group = "Speaker"
    sx_, sy_ = PX - POST - 0.05, YT + 0.2
    bxs(a, "WoodDark", sx_ - 1.1, sy_ - 0.6, 18.9, sx_, sy_ + 0.6, 20.1)
    a.cyl("WoodDark", 0.45, 1.0, (sx_ - 1.1, sy_, 19.5), rot=(0, R(-90), 0), seg=8, r2=0.85)
    markers["Speaker"] = ((sx_ - 2.2, sy_, 19.5), (-1, 0, 0))
    a.group = "PotFirs"
    for s in (-1, 1):
        D.fir_tiers(a, "Fir", (s * PX, fy_, 2.3), 9.2, 1.8, tiers=7, seg=12, star_k=0.2, seed=0.4 * s)
    # --- niveau 5 : panneau « Forfait famille » (devant le muret droit, -X)
    a.group = "FamilySign"
    bx = -(PX + PH + 2.0)
    b0, b1 = bx - 1.55, bx + 1.55
    for xx in (b0 + 0.15, b1 - 0.15):
        bxs(a, "WoodLight", xx - 0.22, 2.35, 0, xx + 0.22, 2.8, 7.1, grain=(0, 0, 1))
    bxs(a, "WoodLight", b0 + 0.35, 2.4, 2.4, b1 - 0.35, 2.7, 6.4, grain=(0, 0, 1))
    for (ax0, az0, ax1, az1) in ((b0 + 0.3, 6.25, b1 - 0.3, 6.55), (b0 + 0.3, 2.25, b1 - 0.3, 2.55),
                                 (b0 + 0.3, 2.25, b0 + 0.6, 6.55), (b1 - 0.6, 2.25, b1 - 0.3, 6.55)):
        bxs(a, "WoodLight", ax0, 2.7, az0, ax1, 2.9, az1)
    for s in (-1, 1):
        a.box("WoodLight", (1.85 / math.cos(R(30)), 1.2, 0.18), (bx + s * 0.92, 2.57, 7.8), rot=(0, s * R(30), 0),
              grain=(1, 0, 0))
    markers["FamilySign"] = ((bx, 2.95, 4.4), (0, 1, 0))
    cols.add("Opt_FamilySign", (b0, 2.3, 0), (b1, 2.95, 8.2))
    # --- niveau 6 : guirlandes lumineuses sur la charpente (4 rives + poutre basse, devant et derriere)
    a.group = "Garlands"
    for yy in (YB + 0.22, -YB - 0.22):
        for s in (-1, 1):
            e = (s * (XE - 0.3), yy, ZU(XE - 0.3) - 0.95)
            t = (s * 0.6, yy, ZU(0.6) - 0.95)
            D.bulbs_on(a, D.scallops(e, t, 6, 3, 0.4), r=0.22)
    for yy in (YT + 1.25, -YT - 0.75):
        D.bulbs_on(a, D.scallops((-(PX - 1.0), yy, TIE[0] - 0.05), (PX - 1.0, yy, TIE[0] - 0.05), 7, 4, 0.7), r=0.22)
    markers["Garland_Left"] = ((PX * 0.55, 0.0, 26.0), None)
    markers["Garland_Right"] = ((-PX * 0.55, 0.0, 26.0), None)
    # --- niveau 8 : enseigne eclairee par en dessous (3 projecteurs et reglette)
    a.group = "LitSign"
    for xx in (-8.0, 0.0, 8.0):
        a.beam("Light", (xx, YT + 0.6, TIE[1] - 0.2), (xx, SY1 + 0.9, TIE[1] - 0.2), 0.14, 0.14)
        a.cone("Light", 0.32, 0.55, (xx, SY1 + 0.9, TIE[1] - 0.25), rot=(R(-25), 0, 0), seg=6, rtop=0.42)
    bxs(a, "Light", -SX + 0.6, SY1 + 0.02, SZ0 + 0.05, SX - 0.6, SY1 + 0.14, SZ0 + 0.22)
    # --- niveau 9 : sapins en pot decores (guirlande, boules lumineuses, etoile)
    a.group = "DecoratedFirs"
    for k, s in enumerate((-1, 1)):
        base = (s * PX, fy_, 2.6)
        D.bulbs_on(a, D.spiral_points(base, 8.2, 1.75, 18, turns=3.2, phase=0.7 * k, inset=0.97), r=0.16)
        D.bulbs_on(a, D.spiral_points(base, 7.4, 1.75, 7, turns=1.3, phase=2.0 + k, inset=0.9), r=0.26)
        D.star(a, "Light", (s * PX, fy_, 11.95), 0.78, 0.32, 0.24)
    markers["Firs"] = ((0.0, fy_, 8.0), None)
    # --- niveau 10 : drapeaux des partenaires (vierges), sur le bout des murets
    a.group = "PartnerFlags"
    for s in (-1, 1):
        fx = s * FLAG_X
        a.cyl("Fabric", 0.14, 12.6, (fx, 0.0, WALL_H + 0.35), seg=6)
        a.uvsphere("Fabric", 0.28, (fx, 0.0, WALL_H + 13.05), seg=6, rings=4)
        for k in range(3):                                                                    # toile en 3 pans ondules
            xa, xb = fx + s * (0.15 + 1.1 * k), fx + s * (0.15 + 1.1 * (k + 1))
            dy = 0.18 * (1 if k % 2 == 0 else -1)
            a.faces("Fabric", [(xa, 0.0 + (dy if k else 0), WALL_H + 12.5), (xb, -dy, WALL_H + 12.5),
                               (xb, -dy + 0.06, WALL_H + 9.9), (xa, (dy if k else 0) + 0.06, WALL_H + 9.9),
                               (xa, (dy if k else 0) - 0.06, WALL_H + 9.9), (xb, -dy - 0.06, WALL_H + 9.9)],
                    [(0, 1, 2, 3), (0, 4, 5, 1)])
        markers["Flag_" + ("Left" if s > 0 else "Right")] = ((fx + s * 1.8, 0.0, WALL_H + 11.2), None)
    a.group = None

    # === reperes ===
    markers["Pass_In"] = ((7.0, 0.0, 0.0), (0, -1, 0))        # voie d'entree (x = 23,5 m), regard vers la place
    markers["Pass_Out"] = ((-7.0, 0.0, 0.0), (0, 1, 0))       # voie de sortie (x = 16,5 m), regard vers la navette
    markers["Glow"] = ((0.0, 0.0, 0.6), None)
    markers["SnowFx"] = ((0.0, 0.0, 38.0), None)
    attrs = {"MET_Layers": "\"" + ";".join(f"{lv}:{','.join(gs)}" for lv, gs, _, _ in LEVELS if gs) + "\""}
    return dict(cols=cols, markers=markers, hidden_groups=list(GROUPS), sleep_glass=True, attrs=attrs,
                expect=(None, None, 2 * YS),
                groups_doc=[f"Niveau {lv} — " + ", ".join(f"`{g}`" for g in gs) + (f" ({n} lumière{'s' if n > 1 else ''})"
                            if n else "") + " : " + txt for lv, gs, n, txt in LEVELS])


# ------------------------------------------------------------------------------------------------ rendus
def render(sc, built, mdir):
    objs = built[0]["objs"]
    V.apply_preview_materials(root, objs)
    dark = V.simple_mat("M_GlassDark_preview", "2B3A4F", 0.1)
    lit = K.material("Glass")
    glass = [o for o in objs if o.name.endswith("_Glass")]
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, 7.0, 10.0)
    V.person(extra, -7.0, -0.5)

    def state(level):
        for o in objs:
            g = next((g for g in GROUPS if f"_{g}_" in o.name), None)
            if g:
                o.hide_render = level < LAYER_LEVEL[g]
        for o in glass:
            o.data.materials[0] = lit if level >= 1 else dark

    tmp = os.path.join(mdir, "arche_tmp")
    box_mn, box_mx = (-28.5, -YS, 0), (28.5, YS, 37)
    rel = []
    # 1. planche 228 (vue de face) / rendu de face, case 9 (214) / niveau 0, case 10 / niveau 10 au soir
    state(0)
    pf = V.render_views(root, sc, box_mn, box_mx, [("face", (0.0, 1.0, 0.06), 50)], tmp, res=(1000, 760), zoom=1.0)[0]
    p9 = V.render_views(root, sc, box_mn, box_mx, [("base", (0.22, 1.0, 0.1), 45)], tmp, res=(760, 900), zoom=1.0)[0]
    state(10)
    D.night(sc, True)
    lamps = D.warm_points(sc, [(PX, YT + 3.3, 13.6), (-PX, YT + 3.3, 13.6), (0, 5.0, 20.5), (0, 7, 4)], energy=60)
    p10 = V.render_views(root, sc, box_mn, box_mx, [("final", (0.22, 1.0, 0.1), 45)], tmp, res=(760, 900), zoom=1.0)[0]
    r228 = D.load_np(os.path.join(root, "assets", "references", "canva", "228_arche-belle-techniques.jpg"))
    r214 = D.load_np(os.path.join(root, "assets", "references", "canva", "214_arche-10-niveaux.jpg"))
    c228 = D.crop_frac(r228, 0.03, 0.05, 0.48, 0.57)
    c9 = D.crop_frac(r214, 0.606, 0.515, 0.784, 0.950)
    c10 = D.crop_frac(r214, 0.800, 0.515, 0.978, 0.950)
    D.grid([[c228, D.load_np(pf)], [c9, D.load_np(p9), c10, D.load_np(p10)]], os.path.join(mdir, "arche_planche.png"),
           H=760)
    rel.append("assets/models/debut_place/arche_planche.png")
    # 2. les 11 etats (niveau 0 a 10)
    paths = []
    for lv in range(0, 11):
        state(lv)
        D.night(sc, lv == 10)
        for o in lamps:
            o.hide_render = lv != 10
        paths.append(V.render_views(root, sc, box_mn, box_mx, [(f"n{lv}", (0.25, 1.0, 0.14), 45)], tmp, res=(560, 520),
                                    zoom=1.05)[0])
    imgs = [D.load_np(p) for p in paths]
    D.grid([imgs[:4], imgs[4:8], imgs[8:]], os.path.join(mdir, "arche_niveaux.png"))
    rel.append("assets/models/debut_place/arche_niveaux.png")
    # 3. vues de controle (niveau 10, jour) : cote (comme la planche 228), arriere (cote place), dessus
    state(10)
    D.night(sc, False)
    for o in lamps:
        o.hide_render = True
    v = V.render_views(root, sc, box_mn, box_mx, [("cote", (1.0, 0.0, 0.08), 50), ("arriere", (-0.5, -1.0, 0.3), 45),
                                                  ("dessus", (0.0, 0.02, 1.0), 45)], tmp, res=(760, 760), zoom=1.05)
    D.grid([[D.load_np(q) for q in v]], os.path.join(mdir, "arche_vues.png"))
    rel.append("assets/models/debut_place/arche_vues.png")
    for q in paths + v + [p9, p10, pf]:
        try:
            os.remove(q)
        except OSError:
            pass
    state(0)
    return rel


# ------------------------------------------------------------------------------------------------ fiche
FICHE = dict(
    intro=["Commande : nouveau début (DEC-137, **DEC-139** : l'arche est belle dès le début), lot 2 du chiffrage. **Modèle : "
           "planche technique 228** (face, côté, dessus, enseigne) ; états de la planche 214 (case 9 au départ, case 10 au "
           "niveau 10). **Dimensions et couches : plan précis du Lead** (`docs/design/NOUVEAU_DEBUT_PLAN_PRECIS.md` §2 et "
           "§5.1 ; couches `ArchLayer` de `src/shared/Types/NewStart.luau`).",
           "",
           "Planches de contrôle : `arche_planche.png` (en haut : planche 228 et rendu de face au niveau 0 ; en bas : case 9 / "
           "niveau 0, case 10 / niveau 10 au soir), `arche_niveaux.png` (niveaux 0 à 10), `arche_vues.png` (côté, arrière "
           "côté place, dessus) ; silhouettes rouges = avatar de 5 studs (une dans la voie d'entrée, une dans la voie de "
           "sortie). Aucun texte, aucune marque : montagne et flocons sculptés en relief des deux côtés.",
           "",
           "**Un seul modèle** : base `Case9` (6 MeshParts) + **8 couches** (1 MeshPart chacune) que la finition **cache** "
           "(Transparency 1) et que le code montre : **14 MeshParts**. Pivot = milieu du passage, au sol (boîte "
           "symétrique). L'ancienne `MET_Landmark_WelcomeArch_A` est gardée."],
    sections=[
        ("Niveau → couche (plan précis §5.1 ; Welcome1 à Welcome10, mêmes prix et gains)", [
            "| Niveau | Couches (`ArchLayer`) | MeshPart | Lumières | Ce qui change |", "|---|---|---|---|---|"] + [
            f"| {lv} | {', '.join('`' + g + '`' for g in gs) or '—'} | "
            f"{', '.join('`…_' + g + '_*`' for g in gs if g in GROUPS) or ('vitres `_Glass`' if 'PillarLanterns' in gs else '—')} "
            f"| {n} | {txt} |" for lv, gs, n, txt in LEVELS] + [
            "",
            "Total des lumières : **7 dans l'arche + 1 dans l'abri = 8** (`maxLights` = 8).",
            "Attribut `MET_Layers` posé sur le Model (niveau:couches). Montrer une couche : `Transparency = 0` sur la "
            "MeshPart `…_<Couche>_<Clé>`. `Colliders.Opt_FamilySign` est créé **solide** par la finition : le code le met à "
            "`CanCollide = false` tant que le panneau est caché. `PillarLanterns` : vitres `_Glass` (éteintes par la "
            "finition, couleur chaude rangée dans l'attribut `GlowColor`)."]),
        ("Emprise réelle et écarts avec le plan précis (à arbitrer par le Lead)", [
            "- **Piliers** 5 × 5 studs (2 × 2 m) centrés à x = ±18,75 studs (±7,5 m) : **passage libre 32,5 studs = 13 m** "
            "(voies d'entrée et de sortie aux repères `Pass_In` x = +7, `Pass_Out` x = −7 studs). Hauteur libre sous la "
            "poutre basse : 17 studs (4,8 m) ; sous l'affiche (niveau 2) : 13,3 studs.",
            "- **Au sol**, la planche 228 ajoute de chaque côté un **muret bas** (4 studs, jusqu'à x = ±25,25) et le pied "
            "des **jambes de force** (sabot de fer à x = ±27,4) : emprise au sol **≈ 56,4 × 5,6 studs (22,6 × 2,2 m)**, "
            "plus large que la réserve de 17 × 3 m. Le muret et le sabot côté −X passent à ≈ 0,5 m de la plaque "
            "skieurs (8,5 ; −79) en z (pas de chevauchement, mais moins que l'écart de 1 m).",
            "- **Proportions** : la planche 228 a un passage d'environ 7 m ; le plan précis en demande 13 m. Le modèle garde "
            "les éléments et l'épaisseur des bois de la planche, élargis à 13 m (toit plus large, hauteur 36 studs = 10 m).",
            "- Proposition : réserve de l'arche portée à **23 × 3 m** et plaque skieurs décalée de 1 m vers −X ; ou bien, si "
            "la réserve doit rester à 17 m, retirer les murets et poser les jambes de force sur les piliers (à demander à "
            "l'Art)."]),
        ("Pour le code (Lead) : effets du monde vivant (DEC-103)", [
            "- **Scène de croissance** (~2 s, DEC-137 point 5) : la couche passe de Transparency 1 à 0 en fondu, petit nuage "
            "de neige (ParticleEmitter, 12 particules) au centre de la couche ; rien en « réduire les mouvements ».",
            "- **Mouvements** (`ArchMotion`) : flamme douce des lanternes (`Flicker`), scintillement des guirlandes et des "
            "sapins (`Twinkle` : variation lente de la Transparency entre 0 et 0,15), drapeaux qui ondulent (`Sway` : "
            "rotation de ±4° autour du mât, repères `Flag_*`) ; tout est fixe en « réduire les mouvements ».",
            "- **Niveau 10** : neige légère à `SnowFx`, halo chaud au sol (`Glow`, Range 18, Brightness 0,6).",
            "- **Haut-parleur** : son d'ambiance (radio douce) au repère `Speaker`, volume faible, rayon 30 studs."]),
        ("Budget", [
            "- Triangles ≤ **6 000** (mesurés ci-dessus sur le FBX relu) ; MeshParts : **14**.",
            "- Textures : aucune nouvelle image. SurfaceAppearance déjà envoyées : `rough_wood` (charpente, relief, "
            "affiches), `wood_plank_wall` (voliges, enseigne, bacs, haut-parleur), `rustic_stone_wall_02` (piliers, murets).",
            "- Collisions : 11 boîtes (piliers, poteaux, murets, pieds des jambes de force, bacs, panneau)."])],
    limits=["Rien n'est importé ni envoyé ; aucune capture Studio (qualités haute et basse, éclairage Realistic, à faire "
            "à l'import, après le « oui » du créateur pour ce lot).",
            "L'emprise au sol dépasse la réserve du plan précis (voir la section « Emprise réelle »).",
            "Les drapeaux des partenaires sont rouges (une seule matière par MeshPart) et vierges.",
            "Le rendu du soir ajoute 4 lampes de rendu seulement : dans le jeu, la lueur vient des lumières du code.",
            "Occlusion ambiante non cuite ; neige et glaçons en matière Snow (pas de texture)."])


models = V.run_pipeline(root, "model_debut_arche.py", "debut_arche", "Arche d'entrée du nouveau début (`MET_Landmark_WelcomeArch_B`)",
                        [dict(name=NAME, builder=build, folder="Landmarks", budget=6000, file="arche")],
                        render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="arche d'entrée du nouveau début",
                        category="debut_place", fiche_prefix="import", finish_prefix="finish")
m = models[0]
print(f"ARCH_CHECK tris={m['rr']['triangles']} (<= 6000 : {m['rr']['triangles'] <= 6000}) meshparts={len(m['rr']['parts'])} "
      f"(<= 14 : {len(m['rr']['parts']) <= 14}) min={m['rr']['min_studs']} max={m['rr']['max_studs']}", flush=True)
for pn, t in sorted(m["rr"]["parts"].items()):
    print(f"PART {pn} {t}", flush=True)
