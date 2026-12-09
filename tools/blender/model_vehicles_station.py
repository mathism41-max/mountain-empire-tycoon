# model_vehicles_station.py : VEHICULES DE LA STATION (planche 178 ; couvre aussi les planches 02 motoneige et 03 quad).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main, rien telecharge, rien d'importe.
# Usage : blender --background --factory-startup --python tools/blender/model_vehicles_station.py -- <racine> [--no-render]
# Produit : assets/blender/vehicles/vehicles_station.blend, assets/models/vehicles/<objet>.fbx (+ _parts.json),
#   planche assets/models/vehicles/vehicles_station_sheet.png, tools/blender/finish_vehicles_station_studio.luau,
#   docs/reports/import-vehicles-station-<date>.md
# Reemploi : le minibus navette = geometrie de MET_Tree_Minibus (model_tree_lot1.build_minibus) avec galerie, bagages et
# bande bleu nuit (variante) ; la dameuse existe deja (assets/models/vehicles/groomer.fbx + groomer_kit) : pas refaite.
# Interdits (DEC-050) : aucun logo, aucun nom de marque, aucun texte (le logo de la motoneige de la planche ressemble a une
# vraie marque, « ALPIKA » n'est pas le nom du jeu, l'ecusson de la depanneuse est omis) : surfaces vierges.
# Formes generiques inventees ; construction en studs (1 stud = 0,28 m), avant = +Y Blender (-Z Roblox).
import bpy, sys, os, math, importlib
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import chalet_kit as C

TL = importlib.import_module("model_tree_lot1")       # roues, sections, vitres inclinees, minibus

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "vehicles"
S.register_keys({"Amber": ("FFA41C", "Neon", 0.30, 0.0, False, "gyrophares et feux orange de service")})
TRANSP = {"Glass": 0.45}
rsec, raked_glass, side_box, side_poly, wheel, lip = TL.rsec, TL.raked_glass, TL.side_box, TL.side_poly, TL.wheel, TL.lip


def small_info(L2, W, H, seat, light, exhaust, doc):
    cols = V.Cols()
    cols.add("Hull", (-W, -L2, 0.0), (W, L2, H))
    markers = {"Seat": (seat, (0, 1, 0)), "Lights_F": (light, (0, 1, 0)), "Exhaust": (exhaust, (0, -1, 0))}
    return dict(cols=cols, markers=markers, attrs={"HalfLength": V.num(L2)}, transp=TRANSP, groups_doc=doc)


# =========================================================================================================
# 1. Motoneige (3,2 m) : rouge et noir, 2 places, galerie arriere (jerrican rouge, coffre noir)
def b_snowmobile(a):
    for s in (-1, 1):
        x = s * 1.75
        a.beam("Iron", (x, 1.5, 0.12), (x, 4.7, 0.12), 0.45, 0.16)                               # ski
        a.beam("Iron", (x, 4.7, 0.12), (x, 5.5, 0.6), 0.45, 0.16)                                # spatule relevee
        a.beam("Red", (x, 4.75, 0.75), (x, 5.35, 1.25), 0.12, 0.12)                              # poignee rouge
        a.beam("Red", (x, 5.35, 1.25), (x, 4.85, 1.5), 0.12, 0.12)
        a.beam("Iron", (x, 3.1, 0.2), (x, 3.1, 0.75), 0.22, 0.22)                                # fusee de ski
        for y in (2.5, 3.7):
            a.beam("Iron", (x, 3.1, 0.7), (s * 0.7, y, 1.35), 0.14, 0.14)                        # triangles
        a.beam("Red", (x, 3.0, 0.75), (s * 0.8, 2.6, 2.0), 0.16, 0.16)                           # amortisseur
        a.bx("Steel", (min(s * 1.0, s * 1.6), -1.6, 1.0), (max(s * 1.0, s * 1.6), 1.1, 1.1))       # repose-pieds
        for y in (-3.6, -1.8, 0.0):
            a.cyl("Steel", 0.34, 0.12, (s * 0.95 if s < 0 else 0.83, y, 0.48), rot=(0, R(90), 0), seg=10)
    a.bx("Rubber", (-0.85, -5.0, 0.12), (0.85, 0.4, 0.98), bevel=0.1)                             # chenille
    for y in (-5.0, 0.4):
        a.cyl("Rubber", 0.43, 1.7, (-0.85, y, 0.55), rot=(0, R(90), 0), seg=10)
    a.bx("Iron", (-1.0, -5.6, 0.95), (1.0, 1.2, 1.9), bevel=0.1)                                  # tunnel
    a.bx("Rubber", (-0.9, -5.75, 0.25), (0.9, -5.6, 1.0))                                          # bavette
    # capot rouge, carenages noirs, phares, pare-brise
    a.hull("Red", rsec(4.9, 0.7, 1.05, 1.6, 0.3) + rsec(4.2, 1.35, 1.0, 2.3, 0.5) + rsec(2.6, 1.6, 1.0, 2.85, 0.6)
           + rsec(1.3, 1.55, 1.0, 2.8, 0.5), smooth=True)
    a.hull("Iron", rsec(4.7, 0.75, 0.85, 1.25, 0.2) + rsec(1.2, 1.65, 0.85, 1.65, 0.3) + rsec(3.6, 1.5, 0.85, 1.5, 0.3))
    for s in (-1, 1):
        a.bx("Light", (s * 0.45 - 0.28, 4.35, 1.72), (s * 0.45 + 0.28, 4.62, 1.98), bevel=0.05)
        side_poly(a, "Iron", s, 1.6, [(1.3, 1.9), (3.6, 1.75), (2.6, 2.35), (1.3, 2.45)], t=0.06, out=0.0)   # bande laterale
    raked_glass(a, "Glass", 1.05, 2.55, 2.75, 1.55, 4.55, 2.8, 4.5, t=0.06)
    a.beam("Iron", (0, 1.9, 2.7), (0, 1.35, 3.2), 0.2, 0.2)                                       # guidon
    a.beam("Iron", (-1.3, 1.3, 3.2), (1.3, 1.3, 3.2), 0.12, 0.12)
    for s in (-1, 1):
        a.beam("Rubber", (s * 1.0, 1.3, 3.2), (s * 1.35, 1.3, 3.2), 0.18, 0.18)
    a.bx("Rubber", (-0.75, -2.8, 1.9), (0.75, 1.0, 2.55), bevel=0.2)                              # selle 2 places
    a.bx("Rubber", (-0.7, -3.3, 2.3), (0.7, -2.85, 3.3), bevel=0.15)                              # dossier passager
    for s in (-1, 1):                                                                              # galerie arriere
        a.beam("Steel", (s * 0.95, -5.6, 2.05), (s * 0.95, -3.4, 2.05), 0.12, 0.12)
        a.beam("Steel", (s * 0.95, -5.6, 1.9), (s * 0.95, -5.6, 2.6), 0.1, 0.1)
    a.beam("Steel", (-0.95, -5.6, 2.6), (0.95, -5.6, 2.6), 0.1, 0.1)
    a.bx("Red", (-0.95, -5.3, 2.1), (-0.15, -4.35, 3.0), bevel=0.08)                              # jerrican
    a.bx("Iron", (0.0, -5.4, 2.1), (0.95, -3.55, 2.85), bevel=0.1)                                # coffre
    for s in (-1, 1):
        a.bx("Red", (s * 0.75 - 0.15, -5.64, 1.55), (s * 0.75 + 0.15, -5.58, 1.8))                 # feux arriere
    a.cyl("Steel", 0.12, 0.5, (0.6, -5.6, 1.2), rot=(R(90), 0, 0), seg=6)
    S.center_box(a)
    return small_info(5.75, 1.9, 4.6, (0, -0.8, 2.55), (0, 4.6, 1.85), (0.6, -5.9, 1.2), [
        "Motoneige de service 2 places : capot **rouge**, carénages et chenille noirs, 2 skis à **poignées rouges**, "
        "suspensions à triangles, pare-brise teinté (`Glass`, transparence 0,45), selle et dossier passager, galerie arrière "
        "avec **jerrican rouge** et coffre noir. **Aucun logo ni nom** (celui de la planche ressemble à une vraie marque).",
        "Repères : `Seat` (pilote), `Lights_F` (phare), `Exhaust`. Collision : une boîte `Hull`. Remplace le besoin des "
        "planches 02 et 72 (motoneige) ; le traîneau de la planche 02 n'est pas fait (à demander)."])


# 2. Quad a chenilles (2,4 m) : jaune et noir, 4 chenilles triangulaires, porte-bagages, arceau et gyrophare
def track_pod(a, x, y, s):
    pts = []
    for (cy, cz) in ((y - 1.1, 0.35), (y + 1.1, 0.35), (y, 1.75)):
        for k in range(8):
            t = 2 * math.pi * k / 8
            for xx in (x - 0.42, x + 0.42):
                pts.append((xx, cy + 0.35 * math.cos(t), cz + 0.35 * math.sin(t)))
    a.hull("Rubber", pts)
    xo = x + s * 0.44
    for (cy, cz) in ((y - 1.1, 0.35), (y + 1.1, 0.35), (y, 1.75)):
        a.cyl("Steel", 0.27, 0.1, (xo if s < 0 else xo - 0.1, cy, cz), rot=(0, R(90), 0), seg=8)
    a.hull("Iron", [(xo - s * 0.02, y - 0.95, 0.45), (xo - s * 0.02, y + 0.95, 0.45), (xo - s * 0.02, y, 1.55),
                    (xo + s * 0.06, y - 0.95, 0.45), (xo + s * 0.06, y + 0.95, 0.45), (xo + s * 0.06, y, 1.55)])
    a.cyl("Yellow", 0.22, 0.14, (xo + (0.04 if s > 0 else -0.18), y, 1.05), rot=(0, R(90), 0), seg=8)


def b_quad(a):
    for s in (-1, 1):
        for y in (2.5, -2.5):
            track_pod(a, s * 1.85, y, s)
    a.bx("Iron", (-1.0, -2.6, 1.2), (1.0, 2.6, 2.4), bevel=0.15)                                  # chassis et moteur
    for y0, y1 in ((1.3, 3.9), (-3.9, -1.3)):                                                      # garde-boue jaunes
        a.hull("Yellow", rsec(y0, 2.35, 2.05, 2.55, 0.3) + rsec(y1, 2.35, 2.05, 2.55, 0.3)
               + rsec((y0 + y1) / 2, 2.4, 2.1, 2.75, 0.35), smooth=True)
    a.hull("Yellow", rsec(1.2, 0.95, 2.3, 3.2, 0.4) + rsec(3.2, 0.9, 2.3, 2.9, 0.35) + rsec(3.9, 0.8, 2.2, 2.6, 0.25),
           smooth=True)                                                                            # capot avant
    for s in (-1, 1):
        a.bx("Light", (s * 0.55 - 0.25, 3.85, 2.3), (s * 0.55 + 0.25, 4.0, 2.55), bevel=0.04)
        side_box(a, "Iron", s, 2.4, 1.6, 3.6, 2.05, 2.2, t=0.06, out=0.0)                          # filet noir
    a.bx("Rubber", (-0.65, -1.9, 2.4), (0.65, 0.7, 3.05), bevel=0.2)                               # selle
    a.beam("Iron", (0, 1.4, 2.9), (0, 1.15, 3.45), 0.18, 0.18)                                    # guidon
    a.beam("Iron", (-1.25, 1.15, 3.45), (1.25, 1.15, 3.45), 0.1, 0.1)
    for s in (-1, 1):
        a.beam("Rubber", (s * 0.95, 1.15, 3.45), (s * 1.3, 1.15, 3.45), 0.16, 0.16)
        a.beam("Iron", (s * 0.8, 1.15, 3.45), (s * 0.95, 1.4, 3.95), 0.05, 0.05)
        a.bx("Iron", (s * 0.95 - 0.14, 1.35, 3.9), (s * 0.95 + 0.14, 1.45, 4.1))                   # retroviseurs
    for (y0, y1, z) in ((2.3, 3.7, 2.95), (-3.7, -2.1, 2.95)):                                     # porte-bagages
        for x in (-1.3, -0.45, 0.45, 1.3):
            a.beam("Iron", (x, y0, z), (x, y1, z), 0.09, 0.09)
        for y in (y0, y1):
            a.beam("Iron", (-1.3, y, z), (1.3, y, z), 0.09, 0.09)
    a.beam("Iron", (-1.2, 4.05, 1.3), (1.2, 4.05, 1.3), 0.2, 0.2)                                  # pare-buffle et treuil
    for s in (-1, 1):
        a.beam("Iron", (s * 1.2, 4.05, 1.3), (s * 0.8, 3.8, 2.3), 0.16, 0.16)
    a.cyl("Iron", 0.22, 0.9, (-0.45, 4.0, 1.65), rot=(0, R(90), 0), seg=8)
    a.bx("Iron", (-0.95, -3.55, 3.0), (0.95, -2.3, 3.75), bevel=0.1)                               # coffre arriere
    for s in (-1, 1):                                                                              # arceau et gyrophare
        a.beam("Iron", (s * 1.15, -2.1, 2.9), (s * 1.15, -2.1, 4.85), 0.14, 0.14)
    a.beam("Iron", (-1.15, -2.1, 4.85), (1.15, -2.1, 4.85), 0.14, 0.14)
    a.cyl("Amber", 0.2, 0.3, (0.85, -2.1, 4.92), seg=8)
    S.center_box(a)
    return small_info(4.4, 2.4, 5.2, (0, -0.6, 3.05), (0, 4.0, 2.4), (0.8, -4.0, 1.6), [
        "Quad de service **à chenilles** : 4 chenilles triangulaires (caoutchouc, galets d'acier, flasques noirs, moyeu "
        "jaune), garde-boue et capot **jaunes**, châssis noir, selle, guidon et rétroviseurs, **porte-bagages** avant et "
        "arrière, pare-buffle et treuil, coffre arrière, **arceau** et gyrophare orange (`Amber`, Neon). Aucun logo.",
        "Repères : `Seat`, `Lights_F`, `Exhaust`. Collision : une boîte `Hull`. Couvre la planche 03 (quad de service)."])


# 3. Minibus navette : geometrie du minibus de l'arbre (MET_Tree_Minibus) avec galerie et bande bleu nuit
def b_van(a):
    return TL.build_minibus(a, roof="rack", band="CarBlue")


# 4. Depanneuse de neige (pick-up 4x4 jaune a grue, 5,6 m)
def cab_block(a, key, W, yb, yf, z0, ztop, ywin, zwin):
    """Cabine : caisse a coins arrondis, pare-brise incline de (yf, zwin) a (ywin, ztop - 0.3)."""
    a.hull(key, rsec(yb, W, z0, ztop, 0.5) + rsec(ywin - 0.2, W, z0, ztop, 0.5) + rsec(yf, W - 0.1, z0, zwin, 0.3), smooth=True)
    raked_glass(a, "GlassDark", W - 0.4, yf, zwin, ywin - 0.2, ztop, zwin + 0.15, ztop - 0.35)


def b_tow(a):
    W, r, tw, xo = 3.5, 1.35, 1.0, 3.6
    for y in (6.4, -5.2):
        for s in (-1, 1):
            wheel(a, s, y, r, tw, xo)
            lip(a, s, W + 0.05, y, r, gap=0.25, key="Iron")
    a.bx("Iron", (-2.4, -9.6, 1.5), (2.4, 10.0, 2.5))                                              # chassis
    a.bx("Yellow", (-W, 6.2, 2.4), (W, 9.9, 4.7), bevel=0.3)                                       # capot
    a.bx("Iron", (-2.2, 9.85, 2.8), (2.2, 9.95, 4.3))                                              # calandre
    for s in (-1, 1):
        a.bx("Light", (s * 2.7 - 0.45, 9.82, 3.6), (s * 2.7 + 0.45, 9.98, 4.25), bevel=0.05)
    cab_block(a, "Yellow", W, 1.0, 6.3, 2.4, 7.7, 4.6, 4.7)
    for s in (-1, 1):
        side_box(a, "GlassDark", s, W, 1.5, 4.2, 5.0, 7.1)
        side_box(a, "Iron", s, W, 4.35, 4.45, 2.6, 7.0, t=0.06)                                     # joint de porte
        a.bx("Iron", (s * (W + 0.5) - 0.15, 4.4, 5.2), (s * (W + 0.5) + 0.15, 4.8, 6.0))           # retroviseurs
        a.beam("Iron", (s * W, 4.6, 5.4), (s * (W + 0.5), 4.6, 5.6), 0.1, 0.1)
    a.bx("Iron", (-2.6, 2.0, 7.7), (2.6, 2.9, 8.0))                                                # rampe de gyrophares
    for x in (-2.0, -0.7, 0.7, 2.0):
        a.bx("Amber", (x - 0.4, 2.1, 8.0), (x + 0.4, 2.8, 8.4), bevel=0.08)
    # caisse de service (coffres lateraux jaunes, plateau noir), bandes de signalisation rouges
    for s in (-1, 1):
        a.bx("Yellow", (min(s * W, s * 2.0), -9.4, 2.5), (max(s * W, s * 2.0), 0.9, 4.9), bevel=0.15)
        for k in range(6):
            y = -9.0 + 1.6 * k
            a.beam("Red", (s * (W + 0.03), y, 3.0), (s * (W + 0.03), y + 0.8, 4.2), 0.04, 0.35)    # chevrons
    a.bx("Iron", (-2.0, -9.4, 2.5), (2.0, 0.9, 3.0))
    # grue : tourelle, fleche, verin, cable et crochet ; potence de remorquage basse
    a.cyl("Iron", 0.9, 0.8, (0, -2.6, 3.0), seg=10)
    a.beam("Yellow", (0, -2.6, 3.9), (0, -7.6, 9.3), 0.65, 0.75)
    a.beam("Yellow", (0, -7.6, 9.3), (0, -8.8, 8.9), 0.55, 0.6)
    a.beam("Steel", (0, -1.2, 3.4), (0, -5.0, 7.2), 0.28, 0.28)
    a.beam("Iron", (0, -8.8, 8.6), (0, -8.8, 5.2), 0.06, 0.06)
    a.bx("Iron", (-0.25, -9.0, 4.7), (0.25, -8.6, 5.2))
    a.beam("Iron", (0, -9.6, 1.9), (0, -10.6, 1.4), 0.5, 0.4)
    a.beam("Iron", (-1.8, -10.6, 1.4), (1.8, -10.6, 1.4), 0.4, 0.35)
    for x in (-1.8, 1.8):
        a.bx("Red", (x - 0.25, -10.85, 1.2), (x + 0.25, -10.55, 1.6))
    for s in (-1, 1):
        a.bx("Red", (s * 3.0 - 0.25, -9.5, 3.2), (s * 3.0 + 0.25, -9.4, 4.0))                      # feux arriere
    # pare-buffle et treuil avant
    for x in (-2.4, 2.4):
        a.beam("Iron", (x, 10.0, 1.8), (x, 10.6, 3.6), 0.25, 0.25)
    a.beam("Iron", (-2.6, 10.6, 2.0), (2.6, 10.6, 2.0), 0.3, 0.3)
    a.beam("Iron", (-2.6, 10.6, 3.4), (2.6, 10.6, 3.4), 0.25, 0.25)
    a.cyl("Steel", 0.35, 1.4, (-0.7, 10.5, 2.6), rot=(0, R(90), 0), seg=8)
    for x in (-1.6, 1.6):
        a.bx("Red", (x - 0.15, 10.75, 1.9), (x + 0.15, 10.95, 2.2))                                # crochets rouges
    S.center_box(a)
    return TL.veh_info(W, 10.9, 8.4, 3.0, (2.7, 9.95, 3.9), (-2.0, -9.8, 1.6), extra_doc=[
        "Dépanneuse de neige : pick-up 4×4 **jaune**, cabine 2 places, rampe de 4 gyrophares orange (`Amber`), caisse de "
        "service à coffres, **chevrons rouges** sur les flancs, **grue** (tourelle, flèche, vérin, câble, crochet) et potence "
        "de remorquage basse, pare-buffle et treuil. **Aucun écusson ni texte** (celui de la planche est omis).",
        "Le repère `Door_1` est le point au sol devant la portière droite (pas de voyageurs)."])


# 5. Chasse-neige (camion 6x6 orange a benne saleuse et lame biaise, 8,5 m)
def b_plow(a):
    W, r, tw, xo = 4.2, 1.9, 1.4, 4.3
    for y in (8.6, -6.4, -10.5):
        for s in (-1, 1):
            wheel(a, s, y, r, tw, xo)
            lip(a, s, W + 0.05, y, r, gap=0.25, key="Iron")
    a.bx("Iron", (-2.6, -13.8, 2.2), (2.6, 12.4, 3.4))
    a.bx("Orange", (-3.6, 9.6, 3.3), (3.6, 12.6, 6.8), bevel=0.35)                                 # capot court
    a.bx("Iron", (-2.6, 12.55, 3.8), (2.6, 12.7, 6.4))                                             # calandre
    for s in (-1, 1):
        a.bx("Light", (s * 3.0 - 0.45, 12.5, 5.6), (s * 3.0 + 0.45, 12.7, 6.3), bevel=0.05)
    cab_block(a, "Orange", 4.0, 4.4, 9.8, 3.3, 11.4, 8.6, 7.0)
    for s in (-1, 1):
        side_box(a, "GlassDark", s, 4.0, 5.0, 8.2, 7.4, 10.6)
        side_box(a, "Iron", s, 4.0, 8.35, 8.45, 3.5, 10.6, t=0.06)
        a.beam("Iron", (s * 4.0, 8.6, 8.0), (s * 4.7, 8.6, 8.3), 0.12, 0.12)
        a.bx("Iron", (s * 4.7 - 0.18, 8.3, 7.4), (s * 4.7 + 0.18, 8.8, 8.8))
        a.bx("Iron", (min(s * 2.6, s * 3.9), 5.0, 2.6), (max(s * 2.6, s * 3.9), 6.8, 3.9))          # reservoirs
    a.cyl("Steel", 0.28, 8.2, (3.75, 4.0, 3.4), seg=8)                                             # echappement vertical
    a.bx("Iron", (-3.0, 5.6, 11.4), (3.0, 6.6, 11.75))                                             # rampe de gyrophares
    for x in (-2.3, 0.0, 2.3):
        a.bx("Amber", (x - 0.45, 5.7, 11.75), (x + 0.45, 6.5, 12.2), bevel=0.08)
    # benne saleuse : fond, ridelles, renforts, bache grise, epandeur arriere
    a.bx("Orange", (-4.3, -14.6, 3.9), (4.3, 3.8, 4.4))
    for s in (-1, 1):
        a.bx("Orange", (min(s * 4.0, s * 4.3), -14.6, 4.4), (max(s * 4.0, s * 4.3), 3.8, 8.0))
        for y in (-12.0, -8.0, -4.0, 0.0):
            a.bx("Orange", (min(s * 4.3, s * 4.5), y - 0.2, 4.4), (max(s * 4.3, s * 4.5), y + 0.2, 8.0))
        for k in range(5):
            y = -14.2 + 0.9 * k
            a.beam("Red" if k % 2 == 0 else "White", (s * 4.32, y, 3.4), (s * 4.32, y + 0.9, 3.4), 0.05, 0.5)
    a.bx("Orange", (-4.3, 3.4, 4.4), (4.3, 3.8, 9.0))
    a.bx("Orange", (-4.3, -14.6, 4.4), (4.3, -14.2, 8.0))
    a.bx("Steel", (-4.25, -2.0, 8.0), (4.25, 3.7, 8.4), bevel=0.1)                                 # bache
    a.bx("Iron", (-1.2, -15.6, 2.6), (1.2, -14.6, 3.9))                                            # epandeur
    a.cyl("Iron", 0.9, 0.12, (0, -15.6, 2.2), seg=10)
    for s in (-1, 1):
        a.bx("Red", (s * 3.6 - 0.25, -14.7, 4.6), (s * 3.6 + 0.25, -14.62, 5.4))
    # lame biaise (versoir courbe orange, couteau d'acier, chandelles) et son bati
    yaw = R(-18)
    rot = Matrix.Rotation(yaw, 3, "Z")
    base = Vector((0, 15.4, 0))
    prof = [(0.0, 0.25), (0.55, 1.6), (0.75, 3.0), (0.55, 4.3), (0.1, 5.0)]
    for (p0, p1) in zip(prof, prof[1:]):
        pts = []
        for x in (-7.2, 7.2):
            for (fy, fz) in (p0, p1):
                for d in (0.0, 0.18):
                    pts.append(tuple(base + rot @ Vector((x, fy - d, fz))))
        a.hull("Orange", pts)
    pts = [tuple(base + rot @ Vector((x, fy, fz))) for x in (-7.2, 7.2) for fy, fz in ((0.1, 0.0), (0.3, 0.0), (0.1, 0.35), (0.3, 0.35))]
    a.hull("Steel", pts)
    for x in (-7.0, 7.0):
        p = base + rot @ Vector((x, -0.2, 4.6))
        a.beam("Iron", tuple(p), tuple(p + Vector((0, 0, 2.4))), 0.08, 0.08)
        a.bx("Red", (p.x - 0.12, p.y - 0.12, p.z + 2.0), (p.x + 0.12, p.y + 0.12, p.z + 2.6))
    for x in (-2.0, 2.0):
        a.beam("Iron", (x, 12.4, 2.6), tuple(base + rot @ Vector((x, -0.3, 2.2))), 0.45, 0.45)
    a.beam("Steel", (0, 12.6, 4.6), tuple(base + rot @ Vector((0, -0.4, 3.2))), 0.3, 0.3)
    S.center_box(a)
    info = TL.veh_info(W, 15.0, 12.2, 6.0, (3.0, 12.7, 5.9), (3.75, 4.0, 11.6), extra_doc=[
        "Chasse-neige : camion **6×6 orange**, capot court, cabine 2 places, échappement vertical, rampe de 3 gyrophares, "
        "**benne saleuse** à renforts et bâche grise, épandeur arrière, bandes rouges et blanches, **lame biaise** courbe "
        "(versoir orange, couteau d'acier, chandelles de repérage) sur son bâti. Aucun logo ni texte.",
        "Lame : partie fixe du modèle (pas de groupe animable) ; elle dépasse l'avant de 4 studs et déborde de 3 studs à "
        "gauche et à droite : la boîte `Hull` ne couvre que le camion, une 2e boîte `Blade` couvre la lame."])
    info["cols"].add_c("Blade", tuple(base + rot @ Vector((0, 0.3, 2.5))), (14.6, 1.2, 5.0), rotz=yaw)
    return info


SPECS = [dict(name="MET_Vehicle_Snowmobile", builder=b_snowmobile, folder="Vehicles", budget=1500, file="snowmobile",
              short="Motoneige"),
         dict(name="MET_Vehicle_TrackQuad", builder=b_quad, folder="Vehicles", budget=1800, file="track_quad",
              short="Quad à chenilles"),
         dict(name="MET_Vehicle_ShuttleVan", builder=b_van, folder="Vehicles", budget=3400, file="shuttle_van",
              short="Minibus navette"),
         dict(name="MET_Vehicle_TowTruck", builder=b_tow, folder="Vehicles", budget=4000, file="tow_truck",
              short="Dépanneuse de neige"),
         dict(name="MET_Vehicle_SnowPlow", builder=b_plow, folder="Vehicles", budget=5000, file="snow_plow",
              short="Chasse-neige")]
ROLE = {"MET_Vehicle_Snowmobile": "Motoneige de service (planches 178, 02, 72)",
        "MET_Vehicle_TrackQuad": "Quad à chenilles (planches 178, 03)",
        "MET_Vehicle_ShuttleVan": "Minibus navette : géométrie de `MET_Tree_Minibus` + galerie, bande bleu nuit",
        "MET_Vehicle_TowTruck": "Dépanneuse de neige (pick-up à grue)",
        "MET_Vehicle_SnowPlow": "Chasse-neige (camion 6×6, lame et saleuse)"}


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"], extra_alpha={"Glass": 0.5})
        for o in b["objs"]:
            if o.name.split(".")[0].endswith("_Amber"):
                o.data.materials[0] = V.simple_mat("M_Amber_glow", "FFA41C", 0.3, emit=3.0)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "vs_tmp", ref, res=(620, 460), samples=40, zoom=1.0)
    # alignement : les 5 vehicules cote a cote avec l'avatar
    for o in ref:
        o.hide_render = True
    x, offs = 0.0, []
    for b in built:
        mn, mx = b["bbox"]
        w = mx.x - mn.x
        offs.append((b, x - mn.x))
        x += w + 3.0
    tot = x
    for b, dx in offs:
        for o in b["objs"]:
            o.hide_render = o.name.split(".")[0].endswith("_Anchor")
            o.location.x += (dx - tot / 2) * U
    ppl = V.person(prev, -tot / 2 - 2.5, 0.0)
    t.append(C.shot(sc, (-tot / 2 - 4, -16, 0), (tot / 2, 16, 13), os.path.join(mdir, "vs_tmp_line.png"),
                    label="Les 5 véhicules · avatar de 5 studs", res=(620, 460), samples=40,
                    direction=(0.45, 1.0, 0.4), lens=45, zoom=1.2))
    for b, dx in offs:
        for o in b["objs"]:
            o.location.x -= (dx - tot / 2) * U
    for o in ppl:
        bpy.data.objects.remove(o)
    S.save_grid(t, 3, os.path.join(mdir, "vehicles_station_sheet.png"))
    print("SHEET vehicles_station_sheet.png", flush=True)
    return [f"assets/models/{CAT}/vehicles_station_sheet.png"]


INTRO = ["Planche 178 « Véhicules de la station » : motoneige, quad à chenilles, minibus navette, dépanneuse de neige, "
         "chasse-neige. Peinture unie (pas de texture), roues fixes, comme les véhicules de l'arbre (lot 1).",
         "**Réemploi** : le minibus navette reprend la géométrie de `MET_Tree_Minibus` (`build_minibus`, option galerie) ; "
         "la dameuse existe déjà (`assets/models/vehicles/groomer.fbx` et `groomer_kit`) et n'est pas refaite. La motoneige "
         "et le quad couvrent aussi les planches 02, 03 et 72 (encore « à faire » dans l'inventaire).",
         "**Aucun logo, nom ni texte** (DEC-050) : le logo de la motoneige de la planche ressemble à une vraie marque, "
         "« ALPIKA » n'est pas le nom du jeu, l'écusson de la dépanneuse est omis ; formes génériques inventées."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Chaînes à neige, traîneau de la motoneige (planche 02) et bagages détaillés : non faits (à demander si utiles).",
          "Transparence du pare-brise de la motoneige (`Glass`, 0,45) posée par la finition ; gyrophares `Amber` en Neon "
          "(à animer par le code si besoin)."]

if __name__ == "__main__":
    models = V.run_pipeline(root, "model_vehicles_station.py", "vehicles_station", "Véhicules de la station (planche 178)", SPECS,
                            render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                            finish_title="véhicules de la station", category=CAT, fiche_prefix="import", finish_prefix="finish")
    rows = ["| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |", "|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        rows.append(f"| `{m['name']}` | {ROLE[m['name']]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / "
                    f"{m['budget']} | {len(m['rr']['parts'])} |")
    rows += ["", f"Total : {sum(m['rr']['triangles'] for m in models)} triangles. Y = hauteur ; Z = longueur (avant vers −Z)."]
    d = dict(title="Véhicules de la station (planche 178)", script="model_vehicles_station.py",
             blend=f"assets/blender/{CAT}/vehicles_station.blend", models=models,
             renders=[f"assets/models/{CAT}/vehicles_station_sheet.png"] if DO_RENDER else [],
             finish="finish_vehicles_station_studio.luau", intro=INTRO, sections=[("Synthèse (mesurée sur les FBX relus)", rows)],
             limits=LIMITS)
    V.write_fiche(os.path.join(root, "docs", "reports", f"import-vehicles-station-{V.TODAY}.md"), d)
    print(f"VEHICLES_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
