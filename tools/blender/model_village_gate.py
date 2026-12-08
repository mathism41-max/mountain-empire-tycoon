# model_village_gate.py : porte du village, arche en bois et pierre sur la Grand-Rue (docs/design/VILLAGE.md §3.1 plaque 1,
# §9). Proprietaire : art-blender-artist. Inspiration : planche 77 (place du village : bois chaud, pierre, lanternes) et le
# portail de tunnel deja importe (meme pierre rustic_stone_wall_02, pierre de taille claire, lanterne de fer forge).
# Aucun texte : le nom (« Village » ou celui que proposera le Narrative) est pose par le jeu sur le panneau vierge `_Sign`.
# Usage : blender --background --factory-startup --python tools/blender/model_village_gate.py -- <racine> [--no-render]
# Repere (studs, Blender) : origine = centre de l'emprise 32 x 8, au sol, sur l'axe de la Grand-Rue ; facade vers +Y Blender
# = -Z Roblox (cran 0 : vers la gare) ; la rue passe sous l'arche selon Y.
import bpy, sys, os, math

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv

PX = (15.3, 17.7)        # pile de pierre (|x|) : 36 studs hors tout, rue de 30 entierement libre (decision du Studio Director, lot 2)
PY = 1.4                 # demi-epaisseur des piles
CAP = (6.6, 7.2)         # chapiteau de pierre taillee
POST = 1.0               # poteaux de bois
BEAM = (9.6, 10.6)       # poutre maitresse (= haut des « murs » du toit)
PITCH = 38.0
ARCH = dict(h=15.9, spring=7.4, crown=9.0, th=0.75, n=10)   # arc en bois sous la poutre (intrados)


def arch_z(x, extra=0.0):
    h, r = ARCH["h"], ARCH["crown"] - ARCH["spring"]
    rad = (h * h + r * r) / (2 * r)
    zc = ARCH["crown"] - rad
    return zc + math.sqrt(max((rad + extra) ** 2 - x * x, 0.0))


def pier(a, s, cols):
    x0, x1 = PX
    xa, xb = (s * x0, s * x1) if s > 0 else (s * x1, s * x0)
    a.bx("Concrete", (xa - 0.3, -PY - 0.3, 0), (xb + 0.3, PY + 0.3, 0.8), bevel=0.06)               # socle
    a.bx("Stone", (xa, -PY, 0.8), (xb, PY, CAP[0]))
    # chaines d'angle (harpage long / court), pierre de taille claire
    nq = 3
    for k in range(nq):
        z0 = 0.8 + k * (CAP[0] - 0.8) / nq
        z1 = z0 + (CAP[0] - 0.8) / nq - 0.1
        for cx, dx in ((xa, 1), (xb, -1)):
            for cy, dy in ((-PY, 1), (PY, -1)):
                # harpage : un bloc d'angle sur deux est long sur la face avant, l'autre sur le cote
                lx, ly = (0.62, 0.4) if k % 2 == 0 else (0.4, 0.62)
                a.bx("Concrete", (min(cx - dx * 0.07, cx + dx * lx), min(cy - dy * 0.07, cy + dy * ly), z0),
                     (max(cx - dx * 0.07, cx + dx * lx), max(cy - dy * 0.07, cy + dy * ly), z1))
    a.hull("Concrete", [(x, y, z) for x in (xa - 0.3, xb + 0.3) for y in (-PY - 0.3, PY + 0.3) for z in (CAP[0] + 0.25, CAP[1])]
           + [(x, y, CAP[0]) for x in (xa - 0.05, xb + 0.05) for y in (-PY - 0.05, PY + 0.05)])               # chapiteau chanfreine
    cx = (xa + xb) / 2
    a.bx("Snow", (xa - 0.2, -PY - 0.2, CAP[1]), (xb + 0.2, PY + 0.2, CAP[1] + 0.45), bevel=0.18, smooth=True)
    # poteau de bois, console sous la poutre
    a.bx("Timber", (cx - POST / 2, -POST / 2, CAP[1]), (cx + POST / 2, POST / 2, BEAM[0]), bevel=0.05)
    a.bx("Timber", (cx - 1.1, -0.6, BEAM[0] - 0.5), (cx + 1.1, 0.6, BEAM[0]), bevel=0.05)
    cols.add(f"Pier{'R' if s > 0 else 'L'}", (xa - 0.3, -PY - 0.3, 0), (xb + 0.3, PY + 0.3, BEAM[1]))
    # congeres au pied, des deux cotes
    for y in (-1, 1):
        V.drift(a, (cx, y * (PY + 0.5), 0), (1.6, 1.0, 0.75))


def build(a):
    cols, markers = V.Cols(), {}
    for s in (-1, 1):
        pier(a, s, cols)
    # poutre maitresse et arc en bois clair (segmentaire) qui donne son nom a la porte
    a.bx("Timber", (-PX[1], -0.6, BEAM[0]), (PX[1], 0.6, BEAM[1]), bevel=0.05, grain=(1, 0, 0))
    h, n = ARCH["h"], ARCH["n"]
    xs = [-h + 2 * h * i / n for i in range(n + 1)]
    prof = [(x, arch_z(x)) for x in xs] + [(x, arch_z(x, ARCH["th"])) for x in reversed(xs)]
    verts = a.prism_y("WoodLight", prof, -0.42, 0.42)
    a.tag("WoodLight", verts, V.Vector((1, 0, 0)))
    for x in (-7.6, 0.0, 7.6):                                                                  # potelets arc -> poutre
        a.bx("Timber", (x - 0.25, -0.3, arch_z(x) + 0.3), (x + 0.25, 0.3, BEAM[0]), grain=(0, 0, 1))
    # toit a deux pans (faitage selon X), neige, glacons sur les deux faces
    ridge = a.gable_roof(2 * PX[1] - 0.3, 5.8, BEAM[1], PITCH, overhang=0.45, thick=0.35, snow=0.5, ridge_axis="X",
                         roof_key="Roof", snow_key="Snow", gable_key="WoodLight")
    eave = BEAM[1] - math.tan(R(PITCH)) * 0.45
    for sy in (-1, 1):
        V.icicles(a, -17.6, 17.6, sy * 3.15, eave + 0.05, 10, hmax=1.1, seed=sy)
    # panneau vierge suspendu sous la cle de l'arc (chaines), face vers la gare
    sz = 7.85
    for x in (-3.6, 3.6):
        a.bx("Iron", (x - 0.05, -0.05, sz + 0.75), (x + 0.05, 0.05, arch_z(x) + 0.1))
    sc = V.sign_board(a, (0.0, 0.0, sz), 9.0, 1.6, t=0.3)
    markers["Sign"] = (sc, (0, 1, 0))
    # lanternes pendues sous l'arc, pres des piles
    for i, s in enumerate((-1, 1), start=1):
        x = s * 11.6
        top = arch_z(x)
        a.beam("Iron", (x, 0, top + 0.1), (x, 0, top - 0.45), 0.08, 0.08)
        bulb = V.lantern(a, (x, 0.0, top - 0.45 - 1.7), s=1.1)
        markers[f"Lights_{i}"] = (bulb, None)
    # houx / sapin : deux petits sapins en bac au pied des piles, cote village (accueil chaud)
    for s in (-1, 1):
        x = s * 16.6
        a.bx("WoodDark", (x - 0.8, 2.0, 0), (x + 0.8, 3.6, 1.2), bevel=0.05)
        a.bx("Snow", (x - 0.75, 2.05, 1.2), (x + 0.75, 3.55, 1.3), bevel=0.05, smooth=True)
        for k, (r, h, z) in enumerate(((1.1, 1.9, 1.2), (0.85, 1.6, 2.2), (0.6, 1.3, 3.1))):
            a.cone("Fir", r, h, (x, 2.8, z), seg=10, star=0.25, twist=k * 0.3)
        a.cone("Snow", 0.35, 0.5, (x, 2.8, 4.1), seg=8)
        cols.add(f"Planter{'R' if s > 0 else 'L'}", (x - 0.8, 2.0, 0), (x + 0.8, 3.6, 1.3))
    return dict(cols=cols, markers=markers,
                groups_doc=["`MET_Village_Gate_Sign_WoodLight` : panneau vierge suspendu (9 × 1,6 studs), face vers −Z (vers la "
                            "gare) ; SurfaceGui `Face = Front`. Dégagement sous le panneau : 6,9 studs.",
                            "`_Light` : ampoules des 2 lanternes (Neon #FFB65C) ; PointLight sur `Lights_1` et `Lights_2`.",
                            f"Passage libre entre les piles : **{V.fr(2 * (PX[0] - 0.3))} studs** (rue de 30) ; hauteur libre "
                            f"sous les lanternes {V.fr(arch_z(11.6) - 2.15)} studs, sous la clé de l'arc {V.fr(ARCH['crown'])} studs."],
                ridge=ridge)


def render(sc, built, mdir):
    objs = built[0]["objs"]
    V.apply_preview_materials(root, objs)
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, 2.0, 4.5)
    road = V.simple_mat("M_Road", "C9D6EA", 0.9)
    V.ghost_box(extra, "Rue_30_studs", (-15, -30, 0), (15, 30, 0.03), road)
    paths = V.render_views(root, sc, (-19, -5, 0), (19, 6, 14.5),
                           [("front", (0.35, 1.0, 0.3), 35), ("back", (-0.6, -1.0, 0.45), 35)],
                           os.path.join(mdir, "gate_tmp"), res=(1000, 700), zoom=1.35)
    V.composite_row(paths, os.path.join(mdir, "gate_sheet.png"))
    return ["assets/models/village/gate_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Gate`, arche en bois et pierre sur la rue, lanternes, "
           "32 × 8 × 14 studs, 2 000 triangles ; élargie à 36 studs à la demande du Studio Director pour dégager toute la rue) et §3.1 plaque 1 (« Porte du village », 150 €). Position `V_Gate` (0 ; −130 m), "
           "cran 0.", "",
           "Contenu : deux piles de pierre (`rustic_stone_wall_02`, comme le portail de tunnel) sur socle, chaînes d'angle et "
           "chapiteaux en pierre de taille, poteaux et jambes de force en bois sombre, poutre maîtresse et sous-poutre à "
           "ressauts, toit à deux pans enneigé (glaçons sur les deux faces), panneau vierge suspendu à des chaînes, deux "
           "lanternes de fer forgé, deux petits sapins en bac côté gare, hors de la rue, congères."],
    sections=[("Placement", [
        "- Pivot = centre de l'emprise au sol, sur l'axe de la Grand-Rue ; la rue passe sous l'arche selon l'axe Z du modèle ; "
        "façade (panneau) vers −Z (cran 0 : vers la gare, que voient les clients qui montent).",
        "- Largeur portée à 36 studs (commande : 32) sur décision du Studio Director : les socles des piles s'arrêtent au "
        "bord de la rue de 30 studs, qui passe entièrement libre sous l'arche ; les bacs à sapin sont hors de la rue. "
        "Emprise réelle 36 × 8 studs (14,4 × 3,2 m à 0,4 m/stud) : à reprendre dans le contrôle des emprises (`V_Gate`)."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.",
            "Le dessous du toit est fermé par le pignon plein (comme le kit) : pas de chevrons visibles depuis la rue."])


V.run_pipeline(root, "model_village_gate.py", "gate", "Porte du village (`MET_Village_Gate`)",
               [dict(name="MET_Village_Gate", builder=build, folder="Village", budget=2050, file="gate")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="porte du village")
