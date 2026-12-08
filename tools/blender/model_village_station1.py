# model_village_station1.py : gare du village, etape 1/3 « quai et abri » (docs/design/VILLAGE.md §3.1 plaque 2, §9).
# Proprietaire : art-blender-artist. Inspiration : assets/references/objets/48_gare-petit-train.jpg (rien de copie, aucun
# texte : l'enseigne « Gare » est posee par le jeu en SurfaceGui sur le panneau vierge `_Sign_WoodLight`).
# Usage (headless) :
#   blender --background --factory-startup --python tools/blender/model_village_station1.py -- <racine> [--no-render]
# Produit : assets/blender/village/station_1.blend, assets/models/village/station_1.fbx (+ _parts.json),
#   assets/models/village/station_1_sheet.png, tools/blender/finish_village_station_1_studio.luau,
#   docs/reports/import-village-station-1-<date>.md
#
# Repere COMMUN des 3 etapes de la gare (studs, Blender) : origine = centre de l'emprise 64 x 28, au sol ;
#   facade (cote rue) vers +Y Blender = -Z Roblox ; le QUAI et la voie sont du cote -Y Blender (+Z Roblox).
#   Boite commune 64 x 32 x 28 (Roblox X, Y, Z) portee par le repere `_Anchor` : FinishImport x = 64, y = 32, z = 28
#   donne le meme pivot aux etapes 1, 2 et 3.
# Volumes reserves (studs, Blender) : etape 2 (batiment voyageurs) X [-12 ; 12], Y [-2 ; 12], plancher a 2, haut <= 32 ;
#   etape 3 (verriere au-dessus du quai) X [-12 ; 12], Y [-13 ; -2], Z [9 ; 15] + horloge sur le pignon de l'etape 2.
import bpy, sys, os, math
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv

PH = 2.0                 # hauteur du quai (dessus des bordures)
Y_EDGE = -14.0           # bord du quai cote voie
Y_BACK = -2.0            # bord du quai cote rue
TRACK_GAP = 6.4          # bord du quai -> axe de la voie (train 10,4 de large, gabarit 12)
BOX = ((-32.0, -14.0, 0.0), (32.0, 14.0, 32.0))
SH = dict(x0=-31.0, x1=-22.0, y0=-11.4, y1=-5.0)   # abri
STAIRS = (-21.0, -15.0)
RAMP = (17.0, 25.0, 8.0)  # x0, x1, pied de la rampe (Y)
LAMPS = (-13.5, 13.5)


def platform(a, cols):
    # muret de pierre (faces vues : cote voie, cote rue, bouts), dalle et bordures de pierre taillee
    a.bx("Stone", (-31.7, -13.4, 0), (31.7, -2.4, 1.66))
    a.bx("Concrete", (-32.0, Y_EDGE, 1.6), (32.0, -12.7, 2.04), bevel=0.06)          # bordure cote voie (nez de quai)
    a.bx("Concrete", (-32.0, -2.8, 1.6), (32.0, Y_BACK, 2.04), bevel=0.06)           # bordure cote rue
    a.bx("Concrete", (-31.85, -12.75, 1.6), (31.85, -2.75, 1.98))                    # dalle
    for x in (-32.0, 31.6):                                                           # bordures des bouts
        a.bx("Concrete", (x, -12.7, 1.6), (x + 0.4, -2.8, 2.04), bevel=0.05)
    a.bx("White", (-31.6, -12.55, 1.98), (31.6, -12.2, 2.0))                         # ligne de securite
    cols.add("Platform", (-32, Y_EDGE, 0), (32, Y_BACK, PH))
    # escalier de pierre (cote gauche, hors de l'etape 2)
    x0, x1 = STAIRS
    a.bx("Concrete", (x0, -2.0, 0), (x1, -0.8, 1.36), bevel=0.04)
    a.bx("Concrete", (x0, -0.8, 0), (x1, 0.4, 0.7), bevel=0.04)
    for cx in (x0 - 0.8, x1):
        a.bx("Stone", (cx, -2.0, 0), (cx + 0.8, 0.8, 1.2))
        a.bx("Concrete", (cx - 0.05, -2.0, 1.2), (cx + 0.85, 0.85, 1.5), bevel=0.05)
        a.bx("Snow", (cx, -1.9, 1.5), (cx + 0.8, 0.75, 1.75), bevel=0.1, smooth=True)
    cols.add("Step1", (x0, -2.0, 0), (x1, -0.8, 1.36))
    cols.add("Step2", (x0, -0.8, 0), (x1, 0.4, 0.7))
    cols.add("CheekL", (x0 - 0.8, -2.0, 0), (x0, 0.85, 1.75))
    cols.add("CheekR", (x1, -2.0, 0), (x1 + 0.8, 0.85, 1.75))
    # rampe (bagages, poussettes) a droite, pente 11 deg, garde-corps en bois des deux cotes
    rx0, rx1, ry = RAMP
    a.prism_x("Stone", [(Y_BACK, 0), (ry, 0), (Y_BACK, PH)], rx0, rx1)
    a.prism_x("Concrete", [(Y_BACK, PH - 0.02), (ry, -0.02), (ry, 0.06), (Y_BACK, PH + 0.06)], rx0 + 0.05, rx1 - 0.05)
    ang = math.atan2(PH, ry - Y_BACK)
    L = math.hypot(PH, ry - Y_BACK)
    nrm = Vector((0, math.sin(ang), math.cos(ang)))
    cols.add_c("Ramp", Vector(((rx0 + rx1) / 2, (Y_BACK + ry) / 2, PH / 2)) - nrm * 0.5, (rx1 - rx0, L, 1.0), rotx=-ang)
    for x in (rx0 + 0.25, rx1 - 0.25):
        for i in range(5):
            y = Y_BACK + 0.3 + (ry - Y_BACK - 0.6) * i / 4
            z = PH * (ry - y) / (ry - Y_BACK)
            a.bx("Timber", (x - 0.2, y - 0.2, z), (x + 0.2, y + 0.2, z + 3.2))
        a.beam("WoodLight", (x, Y_BACK - 0.2, PH + 3.1), (x, ry + 0.2, 3.1), 0.3, 0.22)
        a.beam("WoodLight", (x, Y_BACK - 0.2, PH + 1.6), (x, ry + 0.2, 1.6), 0.18, 0.16)
        a.beam("Snow", (x, Y_BACK - 0.1, PH + 3.3), (x, ry + 0.1, 3.3), 0.36, 0.14)
        mid = Vector((x, (Y_BACK + ry) / 2, PH / 2 + 1.6))
        cols.add_c(f"RampRail{'L' if x < 20 else 'R'}", mid, (0.4, L, 3.2), rotx=-ang)
    # garde-corps des bouts du quai
    for s, x in ((-1, -31.75), (1, 31.75)):
        for y in (-12.2, -7.6, -3.1):
            a.bx("Timber", (x - 0.18, y - 0.18, PH), (x + 0.18, y + 0.18, PH + 3.4))
            a.bx("Snow", (x - 0.24, y - 0.24, PH + 3.4), (x + 0.24, y + 0.24, PH + 3.62))
        a.bx("WoodLight", (x - 0.12, -12.4, PH + 3.0), (x + 0.12, -2.9, PH + 3.3))
        a.bx("WoodLight", (x - 0.1, -12.4, PH + 1.6), (x + 0.1, -2.9, PH + 1.85))
        cols.add(f"EndRail{'L' if s < 0 else 'R'}", (x - 0.2, -12.4, PH), (x + 0.2, -2.9, PH + 3.4))


def shelter(a, cols, markers):
    x0, x1, y0, y1 = SH["x0"], SH["x1"], SH["y0"], SH["y1"]
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    top = PH + 7.4
    for x in (x0 + 0.35, x1 - 0.35):
        for y in (y0 + 0.35, y1 - 0.35):
            a.bx("Timber", (x - 0.35, y - 0.35, PH), (x + 0.35, y + 0.35, top))
        # jambes de force sous la sabliere cote voie
        dx = 1.0 if x < cx else -1.0
        a.beam("Timber", (x, y0 + 0.35, top - 2.2), (x + dx * 1.6, y0 + 0.35, top - 0.5), 0.3, 0.3)
    for y in (y0 + 0.35, y1 - 0.35):
        a.bx("Timber", (x0, y - 0.38, top - 0.5), (x1, y + 0.38, top))                 # sablieres
    # mur du fond (cote rue) en planches, soubassement de pierre ; joues a mi-hauteur
    a.bx("Stone", (x0 + 0.7, y1 - 0.55, PH), (x1 - 0.7, y1 - 0.05, PH + 0.9))
    a.bx("WoodDark", (x0 + 0.7, y1 - 0.5, PH + 0.9), (x1 - 0.7, y1 - 0.1, top - 0.5))
    a.bx("Timber", (x0 + 0.7, y1 - 0.62, PH + 4.2), (x1 - 0.7, y1 + 0.02, PH + 4.55))     # lisse
    for x in (x0 + 0.1, x1 - 0.5):
        a.bx("WoodDark", (x, y0 + 0.7, PH), (x + 0.4, y1 - 0.7, PH + 3.6))
        a.bx("Timber", (x - 0.06, y0 + 0.7, PH + 3.6), (x + 0.46, y1 - 0.7, PH + 3.85))
    # banc (assise a 2 studs du sol de l'abri)
    a.bx("WoodLight", (x0 + 1.4, y1 - 2.0, PH + 1.8), (x1 - 1.4, y1 - 0.8, PH + 2.05), grain=(1, 0, 0))
    a.bx("WoodLight", (x0 + 1.4, y1 - 0.75, PH + 2.5), (x1 - 1.4, y1 - 0.55, PH + 3.4), grain=(1, 0, 0))
    for x in (x0 + 2.0, cx, x1 - 2.0):
        a.bx("Iron", (x - 0.12, y1 - 1.9, PH), (x + 0.12, y1 - 1.7, PH + 1.8))
        a.bx("Iron", (x - 0.12, y1 - 0.9, PH), (x + 0.12, y1 - 0.7, PH + 3.3))
    # toit a deux pans (faitage selon X), neige, glacons cote voie
    ridge = a.gable_roof(x1 - x0, y1 - y0, top, 32.0, overhang=1.0, thick=0.45, snow=0.65, ridge_axis="X", cx=cx, cy=cy,
                         roof_key="Roof", snow_key="Snow", gable_key="WoodLight")
    eave = top - math.tan(R(32)) * 1.0
    V.icicles(a, x0 - 0.6, x1 + 0.6, y0 - 0.75, eave + 0.1, 9, hmax=1.3)
    # lanterne suspendue sous le faitage
    a.bx("Iron", (cx - 0.05, cy - 0.05, top - 0.7), (cx + 0.05, cy + 0.05, top + 1.2))
    bulb = V.lantern(a, (cx, cy, top - 2.2), s=1.0)
    markers["Lights_1"] = (bulb, None)
    # enseigne (panneau vierge) sur le mur du fond, face a la rue
    sc = V.sign_board(a, (cx, y1 - 0.1 + 0.13, PH + 6.0), 6.0, 1.5)
    markers["Sign"] = (sc, (0, 1, 0))
    # neige au pied de l'abri
    V.drift(a, (x0 + 1.5, y1 + 0.3, PH), (1.4, 0.9, 0.5))
    cols.add("ShelterBack", (x0, y1 - 0.62, PH), (x1, y1, top))
    cols.add("ShelterSideL", (x0, y0, PH), (x0 + 0.7, y1, PH + 3.85))
    cols.add("ShelterSideR", (x1 - 0.7, y0, PH), (x1, y1, PH + 3.85))
    cols.add("ShelterPostL", (x0, y0, PH), (x0 + 0.7, y0 + 0.7, top))
    cols.add("ShelterPostR", (x1 - 0.7, y0, PH), (x1, y0 + 0.7, top))
    cols.add("ShelterBench", (x0 + 1.4, y1 - 2.0, PH), (x1 - 1.4, y1 - 0.55, PH + 2.05))
    return ridge


def lamp(a, x, y, i, cols, markers):
    a.cyl("Iron", 0.55, 0.5, (x, y, PH), seg=8, smooth=False)
    a.cyl("Iron", 0.24, 7.6, (x, y, PH + 0.5), seg=8, r2=0.17)
    # potence vers le quai (cote voie) et lanterne pendue
    a.beam("Iron", (x, y, PH + 7.7), (x, y - 1.6, PH + 7.7), 0.14, 0.14)
    a.beam("Iron", (x, y - 0.1, PH + 6.9), (x, y - 1.2, PH + 7.65), 0.1, 0.1)
    a.cone("Iron", 0.3, 0.6, (x, y, PH + 8.1), seg=8)
    bulb = V.lantern(a, (x, y - 1.6, PH + 6.0), s=1.0)
    a.bx("Iron", (x - 0.05, y - 1.65, PH + 7.5), (x + 0.05, y - 1.55, PH + 7.7))
    a.bx("Snow", (x - 0.22, y - 1.6, PH + 7.78), (x + 0.22, y + 0.1, PH + 7.92), bevel=0.05, smooth=True)
    markers[f"Lights_{i}"] = (bulb, None)
    cols.add(f"Lamp{i}", (x - 0.55, y - 0.55, PH), (x + 0.55, y + 0.55, PH + 8.0))


def bench(a, x, y, cols, name):
    """Banc de quai (assise a 2 studs), dos a la rue, face a la voie."""
    a.bx("WoodLight", (x - 3.0, y - 1.25, PH + 1.8), (x + 3.0, y - 0.05, PH + 2.05), grain=(1, 0, 0))
    a.bx("WoodLight", (x - 3.0, y - 0.05, PH + 2.5), (x + 3.0, y + 0.2, PH + 3.5), grain=(1, 0, 0))
    for sx in (-2.5, 2.5):
        a.bx("Iron", (x + sx - 0.12, y - 1.15, PH), (x + sx + 0.12, y - 0.95, PH + 1.8))
        a.bx("Iron", (x + sx - 0.12, y, PH), (x + sx + 0.12, y + 0.2, PH + 3.4))
    a.bx("Snow", (x - 2.9, y - 1.2, PH + 2.05), (x + 1.4, y - 0.1, PH + 2.2), bevel=0.06, smooth=True)
    cols.add(name, (x - 3.0, y - 1.25, PH), (x + 3.0, y + 0.2, PH + 2.05))


def cart(a, x, y, cols):
    """Chariot a bagages : plateau de bois, roues, malles et valises, une paire de skis en bois."""
    z = PH + 1.1
    a.bx("WoodLight", (x - 2.4, y - 1.2, z), (x + 2.4, y + 1.2, z + 0.25), grain=(1, 0, 0))
    a.bx("Iron", (x - 2.5, y - 1.3, z - 0.25), (x + 2.5, y + 1.3, z))
    for sx in (-1.7, 1.7):
        for sy in (-1.15, 1.15):
            a.cyl("Rubber", 0.5, 0.3, (x + sx, y + sy - 0.15, PH + 0.5), rot=(R(-90), 0, 0), seg=8)
    a.beam("Iron", (x + 2.5, y - 1.0, z), (x + 3.4, y - 1.0, z + 2.0), 0.12, 0.12)
    a.beam("Iron", (x + 2.5, y + 1.0, z), (x + 3.4, y + 1.0, z + 2.0), 0.12, 0.12)
    a.beam("Iron", (x + 3.4, y - 1.1, z + 2.0), (x + 3.4, y + 1.1, z + 2.0), 0.14, 0.14)
    zt = z + 0.25
    a.bx("WoodLight", (x - 2.2, y - 1.0, zt), (x - 0.1, y + 1.0, zt + 1.3), bevel=0.05)            # malle
    for sx in (-1.6, -0.6):
        a.bx("Iron", (x + sx - 0.08, y - 1.04, zt), (x + sx + 0.08, y + 1.04, zt + 1.34))
    a.bx("Leather", (x + 0.1, y - 0.9, zt), (x + 2.2, y + 0.3, zt + 1.0), bevel=0.08)               # valises
    a.bx("Leather", (x - 1.9, y - 0.7, zt + 1.3), (x - 0.4, y + 0.6, zt + 2.0), bevel=0.08)
    a.bx("FabricCream", (x + 0.3, y + 0.35, zt), (x + 2.0, y + 1.0, zt + 0.7), bevel=0.1, smooth=True)  # sac
    for sx in (-0.2, 0.25):   # skis anciens en bois poses contre le chariot
        a.beam("WoodLight", (x - 2.55 + sx * 0.4, y + 1.3 + sx, PH), (x - 2.0 + sx * 0.4, y + 1.0 + sx, PH + 6.0), 0.35, 0.08)
    cols.add("Cart", (x - 2.5, y - 1.3, PH), (x + 2.5, y + 1.3, zt + 1.3))


def snow(a):
    for c, s in (((-26.0, -1.6, 0), (4.5, 1.3, 0.9)), ((-4.0, -1.5, 0), (7.0, 1.2, 0.8)), ((-31.0, -8.0, 0), (0.95, 4.5, 1.1)), ((31.0, -6.0, 0), (0.95, 5.0, 1.0))):
        V.drift(a, c, s)
    # neige poussee au bout des quais et le long de la bordure cote rue
    a.bx("Snow", (27.2, -12.3, 1.9), (31.5, -9.0, 2.3), bevel=0.15, smooth=True)
    a.bx("Snow", (-21.6, -12.3, 1.9), (-19.0, -10.4, 2.25), bevel=0.12, smooth=True)
    a.bx("SnowShade", (-31.5, -3.4, 1.9), (-22.2, -2.6, 2.35), bevel=0.15, smooth=True)
    a.bx("SnowShade", (26.0, -3.4, 1.9), (31.5, -2.6, 2.3), bevel=0.15, smooth=True)


def build(a):
    cols, markers = V.Cols(), {}
    platform(a, cols)
    shelter(a, cols, markers)
    for i, x in enumerate(LAMPS, start=2):
        lamp(a, x, -4.0, i, cols, markers)
    bench(a, 6.5, -4.0, cols, "Bench")
    cart(a, -7.0, -7.4, cols)
    snow(a)
    V.anchor(a, *BOX)
    # reperes pour le code (voyageurs, voie)
    markers["TrackAxis"] = ((0.0, Y_EDGE - TRACK_GAP, 0.0), (1, 0, 0))
    for i, x in enumerate((-4.0, 0.0, 4.0), start=1):
        markers[f"Alight_{i}"] = ((x, -10.5, PH), (0, 1, 0))
    markers["Exit_Stairs"] = ((sum(STAIRS) / 2, 1.5, 0.0), (0, 1, 0))
    markers["Exit_Ramp"] = (((RAMP[0] + RAMP[1]) / 2, RAMP[2] + 1.0, 0.0), (0, 1, 0))
    return dict(cols=cols, markers=markers, expect=(64.0, 32.0, 28.0),
                attrs={"Stage": "1", "CommonBox": "Vector3.new(64, 32, 28)"},
                groups_doc=["`MET_Village_Station_1_Sign_WoodLight` : panneau vierge de l'enseigne « Gare » (6 × 1,5 studs), "
                            "face vers −Z ; SurfaceGui `Face = Front`.",
                            "`_Light` : ampoules (Neon #FFB65C) de l'abri et des 2 lampadaires ; les PointLight se posent sur "
                            "`Lights_1` à `Lights_3`.",
                            "`_Anchor` : repère de la boîte commune des 3 étapes (rendu invisible par la finition)."])


def render(sc, built, mdir):
    objs = built[0]["objs"]
    V.apply_preview_materials(root, objs)
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, -9.5, -9.0)
    V.person(extra, -17.0, 3.0)
    ghost2 = V.simple_mat("M_Ghost_Stage2", "2F6FD6", 0.8, alpha=0.18)
    ghost3 = V.simple_mat("M_Ghost_Stage3", "E8772E", 0.8, alpha=0.18)
    train = V.simple_mat("M_Ghost_Train", "C8282E", 0.6, alpha=0.35)
    vols = [V.ghost_box(extra, "Volume_Etape2", (-12, -2, PH), (12, 12, 26), ghost2),
            V.ghost_box(extra, "Volume_Etape3", (-12, -13, 9), (12, -2, 15), ghost3)]
    ty = Y_EDGE - TRACK_GAP
    vols.append(V.ghost_box(extra, "Gabarit_Train", (-22, ty - 5.2, 0.4), (18, ty + 5.2, 13.6), train))
    rail = V.simple_mat("M_Rail", "2A2D33", 0.5)
    for s in (-2.0, 2.0):
        V.ghost_box(extra, f"Rail_{s}", (-40, ty + s - 0.15, 0), (40, ty + s + 0.15, 0.2), rail)
    paths = []
    for tag, d, lens, mn, mx, show, zoom in (("street", (0.5, 1.0, 0.42), 50, (-33, -15, 0), (33, 9, 12), False, 1.9),
                                             ("track", (-0.55, -1.0, 0.4), 50, (-33, -22, 0), (33, 2, 12), False, 1.9),
                                             ("volumes", (0.35, 1.0, 1.1), 50, (-33, -26, 0), (33, 13, 26), True, 1.5)):
        for o in vols:
            o.hide_render = not show
        paths += V.render_views(root, sc, mn, mx, [(tag, d, lens)], os.path.join(mdir, "station_1_tmp"), res=(760, 560),
                                zoom=zoom)
    out = os.path.join(mdir, "station_1_sheet.png")
    V.composite_row(paths, out)
    return ["assets/models/village/station_1_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Station_1`, 64 × 28, 3 000 triangles) et §3.1 plaque 2 "
           "(« Gare : quai et abri », 400 €). Inspiration : planche 48 (gare et petit train) ; aucun texte ni marque modélisés.",
           "",
           "Contenu : quai de pierre (64 × 12 studs, dessus à 2 studs, nez de quai en pierre taillée, ligne de sécurité blanche), "
           "escalier de pierre à gauche, rampe à 11° à droite avec garde-corps en bois, abri en bois sur soubassement de pierre "
           "(toit enneigé, glaçons, banc, lanterne), 2 lampadaires en fer forgé, banc de quai, chariot à bagages (malle, valises, "
           "vieux skis en bois), congères."],
    sections=[("Repère commun des 3 étapes de la gare", [
        "- Origine = **centre de l'emprise 64 × 28, au sol**, façade (côté rue) vers **−Z Roblox** ; le quai et la voie sont "
        "du côté **+Z** du modèle. Avec le cran 12 de `V_Station_A/B` (façade vers +Z de la vallée), le quai regarde la voie (z = −358 m).",
        "- Boîte commune **64 × 32 × 28 studs** (X × Y × Z) portée par le repère `_Anchor` (2 micro-tétraèdres aux coins "
        "(−32 ; 0 ; 14) et (32 ; 32 ; −14)) : les étapes 2 et 3 porteront le même repère, donc `FinishImport` avec "
        "x = 64, y = 32, z = 28 donne le même pivot aux trois étapes. Le code pose les 3 étapes au même CFrame.",
        "- Volumes réservés (repère Roblox du pivot) : **étape 2** (bâtiment voyageurs) x de −12 à 12, z de −12 à 2, plancher à "
        "y = 2, haut ≤ 32 ; **étape 3** (verrière au-dessus du quai) x de −12 à 12, z de 2 à 13, y de 9 à 15, plus l'horloge "
        "sur le pignon de l'étape 2. L'escalier (x de −21 à −15), la rampe (x de 17 à 25) et l'abri (x de −31 à −22) "
        "restent en dehors : les étapes s'ajoutent sans rien remplacer.",
        "- **Voie** : axe du rail à **z = +20,4** du pivot (bord du quai à z = +14, train de 10,4 studs de large : 1,2 stud de jeu ; "
        "gabarit 12 : 0,4). Repère `TrackAxis`. Avec la gare centrée à z = −342 m et la voie à z = −358 m (VILLAGE.md §2.3, "
        "provisoire), l'écart est de 40 studs (à 2,5 studs/m) : **proposition au Lead** de centrer la gare à **z ≈ −349,8 m** "
        "(358 − 20,4/2,5) pour que le quai longe la voie, ou de garder −342 m et d'ajouter un parvis (19,6 studs de vide).",
        "- Rail : sommet à y = 0 (niveau du pivot, comme le portail de tunnel) ; écartement du train : roues à x = ±2 studs "
        "de l'axe (voir la fiche du train)."]),
              ("Ce que le code utilise (plaque 2 : « le petit train s'arrête, 3 voyageurs descendent »)", [
        "- `TrackAxis` : point de l'axe de la voie au droit du milieu du quai ; arrêter le pivot de la locomotive à "
        "`TrackAxis` ± la demi-longueur du train pour centrer le train sur le quai.",
        "- `Alight_1` à `Alight_3` : points d'apparition des voyageurs sur le quai (dessus du quai, y = 2), tournés vers la rue ; "
        "`Exit_Stairs` et `Exit_Ramp` : bas de l'escalier et de la rampe, côté rue (chemin vers la Grand-Rue).",
        "- `Sign` : centre de la face avant du panneau vierge (enseigne « Gare »).",
        "- `Lights_1` à `Lights_3` : PointLight chaudes #FFB65C (≤ 16 studs, sans ombre, budget de 24 par village)."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` (la dalle et la pierre taillée = matière Concrete de "
            "Roblox) ; occlusion ambiante non cuite.",
            "La planche montre en transparence les volumes réservés aux étapes 2 (bleu) et 3 (orange) et le gabarit du train "
            "(rouge) : ce ne sont pas des modèles.",
            "La position de la gare par rapport à la voie (§2.3) reste à caler par le Lead (voir le repère commun)."])


V.run_pipeline(root, "model_village_station1.py", "station_1", "Gare du village, étape 1/3 : quai et abri (`MET_Village_Station_1`)",
               [dict(name="MET_Village_Station_1", builder=build, folder="Village", budget=3200, file="station_1")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="gare du village, étape 1")
