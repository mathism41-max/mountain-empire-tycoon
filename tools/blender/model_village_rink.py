# model_village_rink.py : patinoire du village, etape 1/2 « glace et bordures » et 2/2 « chalet des patins, guirlandes »
# (docs/design/VILLAGE.md §3.1 plaques 9 et 21, §9). Proprietaire : art-blender-artist. Inspiration : patinoires de
# village en plein air (bordures de bois, neige deblayee, guirlandes) ; rien de copie. Aucun texte : l'enseigne
# « Patinoire » est posee par le jeu sur le panneau vierge `_Sign` du chalet.
# Usage : blender --background --factory-startup --python tools/blender/model_village_rink.py -- <racine> [--no-render]
# Repere COMMUN aux 2 etapes (studs, Blender) : origine = centre de l'emprise 72 x 48, au sol ; cote rue vers +Y Blender
#   = -Z Roblox. Boite commune 72 x 14 x 48 portee par `_Anchor` (meme FinishImport, meme pivot).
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

BOX = ((-36.0, -24.0, 0.0), (36.0, 24.0, 14.0))
ICE = (-13.0, 33.0, -19.0, 19.0, 7.0)      # x0, x1, y0, y1, rayon des angles
BOARD_H, ICE_Z = 2.6, 0.25
GATE_Y = (-3.0, 3.0)                       # ouverture des bordures cote chalet (x = x0)
CHALET = (-34.5, -19.0, -11.0, 7.0)        # x0, x1, y0, y1


def outline(inset=0.0, seg=4):
    x0, x1, y0, y1, r = ICE
    x0, x1, y0, y1, r = x0 + inset, x1 - inset, y0 + inset, y1 - inset, max(r - inset, 0.5)
    pts = []
    for cx, cy, a0 in ((x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180), (x1 - r, y0 + r, 270)):
        for i in range(seg + 1):
            t = R(a0 + 90 * i / seg)
            pts.append(Vector((cx + r * math.cos(t), cy + r * math.sin(t), 0)))
    return pts


# ------------------------------------------------------------------------------------------------ etape 1
def build_rink1(a):
    cols, markers = V.Cols(), {}
    # glace : dalle a angles arrondis (dessus + chants), bord de neige tassee
    top = [p + Vector((0, 0, ICE_Z)) for p in outline(0.0, 5)]
    n = len(top)
    verts = [tuple(p) for p in top] + [tuple(p - Vector((0, 0, ICE_Z))) for p in top]
    faces = [tuple(range(n))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]
    a.faces("Ice", verts, faces)
    for i in range(3):                                                                         # lignes peintes
        x = (ICE[0] + ICE[1]) / 2 + (i - 1) * 12
        a.bx("Red" if i == 1 else "PisteBlue", (x - 0.2, ICE[2] + 1.2, ICE_Z), (x + 0.2, ICE[3] - 1.2, ICE_Z + 0.02))
    a.cyl("PisteBlue", 3.0, 0.02, ((ICE[0] + ICE[1]) / 2, 0, ICE_Z), seg=16, caps=True, base=True)
    a.cyl("Ice", 2.8, 0.03, ((ICE[0] + ICE[1]) / 2, 0, ICE_Z), seg=16)
    # bordures : planches de bois clair, lisse et poteaux sombres, ouverture face au chalet
    ring = outline(-0.2, 3)
    m = len(ring)
    for i in range(m):
        p, q = ring[i], ring[(i + 1) % m]
        mid = (p + q) / 2
        if abs(mid.x - (ICE[0] - 0.2)) < 0.5 and GATE_Y[0] - 0.5 < mid.y < GATE_Y[1] + 0.5:
            continue
        if abs(p.x - q.x) < 0.01 and abs(p.x - (ICE[0] - 0.2)) < 0.1:                           # cote chalet : laisser la porte
            ya, yb = sorted((p.y, q.y))
            for s0, s1 in ((ya, min(yb, GATE_Y[0])), (max(ya, GATE_Y[1]), yb)):
                if s1 - s0 > 0.3:
                    a.beam("WoodLight", (p.x, s0, BOARD_H / 2), (p.x, s1, BOARD_H / 2), 0.3, BOARD_H)
                    a.beam("Timber", (p.x, s0, BOARD_H + 0.1), (p.x, s1, BOARD_H + 0.1), 0.5, 0.2)
            continue
        a.beam("WoodLight", (p.x, p.y, BOARD_H / 2), (q.x, q.y, BOARD_H / 2), 0.3, BOARD_H)
        a.beam("Timber", (p.x, p.y, BOARD_H + 0.1), (q.x, q.y, BOARD_H + 0.1), 0.5, 0.2)
    for p in ring[::2]:
        a.bx("Timber", (p.x - 0.25, p.y - 0.25, 0), (p.x + 0.25, p.y + 0.25, BOARD_H + 0.3))
    for y in GATE_Y:
        a.bx("Timber", (ICE[0] - 0.5, y - 0.25, 0), (ICE[0] + 0.1, y + 0.25, BOARD_H + 0.6))
    # neige deblayee en bourrelets le long des grands cotes, bancs pour chausser les patins
    for y in (ICE[2] - 2.2, ICE[3] + 2.2):
        for x in (-2.0, 13.0, 26.0):
            V.drift(a, (x, y, 0), (6.5, 1.6, 1.2), sub=1)
    V.drift(a, (ICE[1] + 1.6, 0, 0), (1.2, 8.0, 1.1), sub=1)
    for y in (-8.0, 8.0):
        a.bx("WoodLight", (ICE[0] - 4.6, y - 2.5, 1.55), (ICE[0] - 3.4, y + 2.5, 1.8), grain=(0, 1, 0))
        for yy in (y - 2.0, y + 2.0):
            a.bx("Timber", (ICE[0] - 4.5, yy - 0.2, 0), (ICE[0] - 3.5, yy + 0.2, 1.55))
        cols.add_c(f"Bench_{'N' if y > 0 else 'S'}", (ICE[0] - 4.0, y, 0.9), (1.2, 5.0, 1.8))
    # collisions : glace (Part a matiere Ice : glisse), bordures droites et angles
    x0, x1, y0, y1, r = ICE
    cols.add("Ice", (x0, y0, 0), (x1, y1, ICE_Z))
    cols.add("BoardS", (x0 + r, y0 - 0.5, 0), (x1 - r, y0, BOARD_H + 0.2))
    cols.add("BoardN", (x0 + r, y1, 0), (x1 - r, y1 + 0.5, BOARD_H + 0.2))
    cols.add("BoardE", (x1, y0 + r, 0), (x1 + 0.5, y1 - r, BOARD_H + 0.2))
    cols.add("BoardW1", (x0 - 0.5, y0 + r, 0), (x0, GATE_Y[0], BOARD_H + 0.2))
    cols.add("BoardW2", (x0 - 0.5, GATE_Y[1], 0), (x0, y1 - r, BOARD_H + 0.2))
    for i, (cx, cy) in enumerate(((x1 - r, y1 - r), (x0 + r, y1 - r), (x0 + r, y0 + r), (x1 - r, y0 + r))):
        t = R(45 + 90 * i)
        c = Vector((cx + (r + 0.25) * math.cos(t) * 0.93, cy + (r + 0.25) * math.sin(t) * 0.93, (BOARD_H + 0.2) / 2))
        cols.add_c(f"Corner_{i + 1}", tuple(c), (2 * r * math.sin(R(45)) + 0.6, 0.5, BOARD_H + 0.2), rotz=t + R(90))
    cx = (x0 + x1) / 2
    for i, (x, y) in enumerate(((cx - 10, -8), (cx + 10, 8), (cx + 4, -10), (cx - 6, 9)), start=1):
        markers[f"Skate_{i}"] = ((x, y, ICE_Z), (1, 0, 0) if i % 2 else (-1, 0, 0))
    markers["Entry"] = ((x0 - 1.5, 0.0, 0.0), (1, 0, 0))
    markers["Center"] = ((cx, 0.0, ICE_Z), None)
    V.anchor(a, *BOX)
    return dict(cols=cols, markers=markers, expect=(72.0, 14.0, 48.0), attrs={"Stage": 1},
                groups_doc=["Glace `MET_Village_Rink_1_Ice` (clé `Ice`, posée par la finition) : 46 × 38 studs, angles arrondis, "
                            "0,25 stud d'épaisseur ; lignes peintes et rond central. « La glace se forme en un balayage » : le "
                            "code peut faire passer la pièce de Transparency 1 à 0 d'un bout à l'autre (ou la faire glisser).",
                            "**Collision `Ice`** : Part invisible de 0,25 stud. Pour que les patineurs glissent, le Lead peut "
                            "lui donner `Material = Ice` (frottement faible) : la finition crée une Part simple, matière "
                            "Plastic par défaut.",
                            "`Skate_1` à `Skate_4` : points de départ des patineurs sur la glace ; `Entry` : ouverture des "
                            "bordures face au chalet ; `Center` : rond central."])


# ------------------------------------------------------------------------------------------------ etape 2
def build_rink2(a):
    cols, markers = V.Cols(), {}
    x0, x1, y0, y1 = CHALET
    bx0, bx1, by0, by1 = x0 + 0.5, x1 - 0.5, y0 + 2.0, y1 - 2.0
    eave = 7.6
    # chalet des patins : madriers sur soubassement de pierre, toit a deux pans (faitage selon Y)
    a.bx("Stone", (bx0 - 0.1, by0 - 0.1, 0), (bx1 + 0.1, by1 + 0.1, 1.0))
    a.bx("WoodDark", (bx0, by0, 1.0), (bx1, by1, eave))
    for x in (bx0, bx1):
        for y in (by0, by1):
            a.bx("Timber", (x - 0.35, y - 0.35, 1.0), (x + 0.35, y + 0.35, eave), grain=(0, 0, 1))
    cx, cy = (bx0 + bx1) / 2, (by0 + by1) / 2
    w = bx1 - bx0
    a.gable_roof(w, by1 - by0, eave, 35.0, overhang=1.0, thick=0.45, snow=0.8, ridge_axis="Y", cx=cx, cy=cy,
                 roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    ez = eave - math.tan(R(35)) * 1.0
    for s in (-1, 1):
        V.icicles_y(a, by0 - 0.6, by1 + 0.6, cx + s * (w / 2 + 0.75), ez + 0.12, 6, hmax=1.1, seed=s)
    # comptoir de location cote rue (+Y), porte cote glace (+X), enseigne vierge, lanterne
    V.window(a, "F", by1, cx - 1.6, 3.2, 5.0, 2.6, frame="WoodLight", sill="WoodLight", cross=False)
    a.bx("WoodLight", (cx - 4.4, by1, 2.9), (cx + 1.2, by1 + 1.1, 3.2))                                 # tablette
    a.bx("Roof", (cx - 4.6, by1, 6.3), (cx + 1.4, by1 + 1.6, 6.55))
    a.bx("Snow", (cx - 4.55, by1 + 0.05, 6.55), (cx + 1.35, by1 + 1.55, 6.85), bevel=0.08, smooth=True)
    # patins exposes sur la tablette (paires simples) et etagere de patins contre le mur
    for i in range(3):
        x = cx - 3.6 + i * 1.6
        for dy in (0.0, 0.45):
            a.bx("Leather", (x - 0.25, by1 + 0.25 + dy, 3.2), (x + 0.25, by1 + 0.6 + dy, 3.8))
            a.bx("Steel", (x - 0.35, by1 + 0.35 + dy, 3.2), (x + 0.35, by1 + 0.5 + dy, 3.25))
    V.door(a, "R", bx1, 1.0, 3.0, 6.6, z0=0.0, leaf="Timber", frame="WoodLight", step=False)
    V.window(a, "R", bx1, -3.2, 3.0, 2.2, 2.6, frame="WoodLight", shutters=(None, True))
    sc = V.sign_board(a, (cx - 1.6, by1 + 0.3, 7.5), 5.6, 1.0, t=0.22, snow=False)
    markers["Sign"] = (sc, (0, 1, 0))
    markers["Lights_1"] = (V.wall_lantern(a, "F", by1, cx + 2.6, 4.2), None)
    markers["Counter"] = ((cx - 1.6, by1 + 2.0, 0.0), (0, -1, 0))
    markers["Door"] = ((bx1 + 2.0, 1.0, 0.0), (1, 0, 0))
    smoke = V.chimney(a, cx - 1.8, by0 + 2.5, eave + math.tan(R(35)) * 1.8 - 1.0, 12.3, w=1.5)
    markers["Smoke_1"] = (smoke, None)
    V.firewood(a, cx, by0 - 0.75, 0.0, length=5.0, rows=2, axis="X")
    cols.add("Chalet", (bx0, by0, 0), (bx1, by1, eave))
    cols.add("Firewood", (cx - 2.5, by0 - 1.5, 0), (cx + 2.5, by0, 1.6))
    # guirlandes au-dessus de la glace : 6 mats, 3 portees le long de la glace, 2 en travers
    ix0, ix1, iy0, iy1, _ = ICE
    masts = [(ix0 + 4.0, iy0 - 1.2), (10.0, iy0 - 1.2), (ix1 - 4.0, iy0 - 1.2), (ix0 + 4.0, iy1 + 1.2), (10.0, iy1 + 1.2),
             (ix1 - 4.0, iy1 + 1.2)]
    H = 11.0
    for i, (x, y) in enumerate(masts, start=1):
        a.bx("Concrete", (x - 0.4, y - 0.4, 0), (x + 0.4, y + 0.4, 0.5))
        a.cyl("Timber", 0.2, H - 0.5, (x, y, 0.5), seg=6)
        a.cone("Snow", 0.3, 0.35, (x, y, H), seg=6)
        cols.add_c(f"Mast_{i}", (x, y, H / 2), (0.6, 0.6, H))
    gid = 1
    spans = [(masts[0], masts[1]), (masts[1], masts[2]), (masts[3], masts[4]), (masts[4], masts[5]),
             (masts[0], masts[4]), (masts[4], masts[2]), (masts[3], masts[1]), (masts[1], masts[5])]
    for (xa, ya), (xb, yb) in spans:
        L = math.hypot(xb - xa, yb - ya)
        V.garland(a, (xa, ya, H - 0.4), (xb, yb, H - 0.4), max(5, int(L / 3.6)), sag=1.6 if L < 30 else 2.4, group="Garland")
        gid += 1
    markers["Lights_2"] = ((10.0, -6.0, 7.5), None)
    markers["Lights_3"] = ((10.0, 6.0, 7.5), None)
    for i, (x, y) in enumerate(((0.0, -6.0), (20.0, 6.0)), start=5):
        markers[f"Skate_{i}"] = ((x, y, ICE_Z), (1, 0, 0) if i % 2 else (-1, 0, 0))
    V.anchor(a, *BOX)
    return dict(cols=cols, markers=markers, expect=(72.0, 14.0, 48.0), attrs={"Stage": 2},
                groups_doc=["Chalet des patins (13,5 × 14 studs) à l'ouest de la glace : comptoir de location côté rue (`Counter`), "
                            "porte côté glace (`Door`), enseigne vierge `MET_Village_Rink_2_Sign_WoodLight` (5,6 × 1 studs, "
                            "face vers −Z, « Patinoire » posée par le jeu), lanterne `Lights_1`, cheminée `Smoke_1`.",
                            "Guirlandes : `MET_Village_Rink_2_Garland_Light` (une pièce, toutes les ampoules : allumage d'un "
                            "coup), 8 portées sur 6 mâts de 11 studs ; `Lights_2`, `Lights_3` au-dessus de la glace.",
                            "`Skate_5`, `Skate_6` : deux patineurs de plus (« plus de patineurs », plaque 21)."])


def render(sc, built, mdir):
    s1, s2 = built[0]["objs"], built[1]["objs"]
    V.apply_preview_materials(root, s1 + s2)
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, -17.0, 0.0)
    V.person(extra, 4.0, -6.0)
    paths = []
    for tag, show2 in (("etape1", False), ("etape2", True)):
        for o in s2:
            o.hide_render = not show2
        paths += V.render_views(root, sc, (-36, -24, 0), (36, 24, 12), [(tag, (0.35, 1.0, 0.7), 40)],
                                os.path.join(mdir, "rink_tmp"), res=(900, 620), zoom=1.45)
    paths += V.render_views(root, sc, (-36, -12, 0), (-14, 9, 13), [("chalet", (0.6, 1.0, 0.35), 45)],
                            os.path.join(mdir, "rink_tmp"), res=(900, 620), zoom=1.2)
    V.composite_row(paths, os.path.join(mdir, "rink_sheet.png"))
    return ["assets/models/village/rink_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Rink_1` glace et bordures 2 500 triangles, `MET_Village_Rink_2` "
           "chalet des patins et guirlandes 3 500 triangles, emprise 72 × 48) et §3.1 plaques 9 (« La glace se forme en un "
           "balayage, deux patineurs entrent ») et 21 (« Chalet des patins, guirlandes au-dessus de la glace, plus de "
           "patineurs »). Positions `V_Rink_A` (−95 ; −215) cran 18 / `V_Rink_B` (95 ; −215) cran 6.", "",
           "Les deux étapes partagent la boîte `_Anchor` (72 × 14 × 48 studs) : même `FinishImport`, même pivot. La planche "
           "montre les deux états sous le même angle, puis le chalet."],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Glace en couleur plate (matière Roblox Ice, clé `Ice` posée par la finition) ; à vérifier en qualité basse.",
            "Les guirlandes forment une seule pièce `Light` : pas d'allumage ampoule par ampoule (possible en séparant les "
            "portées en groupes si le Lead le demande)."])


V.run_pipeline(root, "model_village_rink.py", "rink", "Patinoire du village (`MET_Village_Rink_1`, `_2`)",
               [dict(name="MET_Village_Rink_1", builder=build_rink1, folder="Village", budget=2500, file="rink_1"),
                dict(name="MET_Village_Rink_2", builder=build_rink2, folder="Village", budget=3500, file="rink_2")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="patinoire du village")
