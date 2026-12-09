# model_kit_skigear.py : KIT EQUIPEMENT DE SKI (planche 151b) : seulement ce qui manquait au projet.
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main, rien telecharge.
# Usage : blender --background --factory-startup --python tools/blender/model_kit_skigear.py -- <racine> [--no-render]
# Produit : assets/blender/kit_skigear/kit_skigear.blend, assets/models/kit_skigear/<objet>.fbx (+ _parts.json),
#   planche assets/models/kit_skigear/kit_skigear_sheet.png, tools/blender/finish_kit_skigear_studio.luau,
#   docs/reports/import-kit-skigear-<date>.md
#
# Deja au projet (NON refait) : ratelier a skis (kit_shop SkiRack 3 paliers, decor/ski_rack), etabli de fartage
# (kit_interior WaxBench), etagere a casques (kit_interior HelmetShelf, tree/helmet_shelf), ratelier a chaussures
# (BootRack), skis anciens au mur (Skis_Wall). Ratelier a snowboards : NON fait (pas de snowboard au lancement) ; le
# snowboard pose contre le banc de la planche est retire pour la meme raison.
# Interdits (DEC-050) : aucun logo, aucun nom, aucun motif de marque sur les skis et les casques : skis unis a chevrons
# blancs generiques, casques unis. Le titre « ALPIKA » de la planche n'est pas le nom du jeu.
# Construction en studs (1 stud = 0,28 m), avant = +Y Blender (-Z Roblox), pivot au sol au centre (micro-tetraedres _Anchor).
import bpy, sys, os, math
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import kit_lot_common as L

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "kit_skigear"
PFX = "MET_KitSki_"


# =========================================================================================================
# Elements
def planted_ski(a, key, x, y, z0=-0.7, L_=5.8, w=0.3, t=0.09, rx=0.0, ry=0.0, rz=0.0, chevrons=3, bind="Rubber"):
    """Ski debout, talon enfonce sous la neige a (x, y, z0) ; dessus (top sheet) vers +Y, spatule recourbee vers +Y.
    Fixation (butee, talonniere, plaque) et chevrons blancs generiques sur le dessus. Tourne autour du point au sol."""
    Lb = L_ - 0.5
    Rc = 0.6
    C = (y + Rc, z0 + Lb)
    prof = [(y, z0), (y + t, z0)]
    for ph in (0.0, 25.0, 50.0):
        p = R(ph)
        prof.append((C[0] - (Rc - t) * math.cos(p), C[1] + (Rc - t) * math.sin(p)))
    for ph in (50.0, 25.0, 0.0):
        p = R(ph)
        prof.append((C[0] - Rc * math.cos(p), C[1] + Rc * math.sin(p)))
    vs = list(a.prism_x(key, prof, x - w / 2, x + w / 2))
    M = S.about((x, y, 0.0), rx=rx, ry=ry, rz=rz)
    S.xform(vs, M)
    if bind:
        yt = y + t
        zb = z0 + 2.45
        bv = a.box(bind, (w - 0.06, 0.05, 1.3), (x, yt + 0.025, zb))                  # plaque
        bv += a.box(bind, (w + 0.04, 0.17, 0.34), (x, yt + 0.1, zb + 0.62))           # butee
        bv += a.box(bind, (w + 0.04, 0.2, 0.46), (x, yt + 0.11, zb - 0.6))             # talonniere
        bv += a.box(bind, (w + 0.16, 0.05, 0.06), (x, yt + 0.06, zb - 0.98))           # stop-ski
        S.xform(bv, M)
    toward = tuple(M.to_3x3() @ Vector((0, 1, 0)))
    for k in range(chevrons):
        zc = z0 + 3.55 + 0.42 * k
        yy = y + t + 0.006
        for s in (-1, 1):
            pts = [(x, yy, zc + 0.16), (x + s * w / 2, yy, zc), (x + s * w / 2, yy, zc - 0.11), (x, yy, zc + 0.05)]
            S.quad(a, "White", [tuple(M @ Vector(p)) for p in pts], toward)


def planted_pole(a, p_ground, p_top, grip="Rubber", shaft="Steel"):
    """Baton plante : pointe sous la neige, rondelle a 0,3 stud au-dessus de la neige, poignee en haut."""
    p0, p1 = Vector(p_ground), Vector(p_top)
    d = (p1 - p0).normalized()
    start = p0 - d * 0.4
    S.rod(a, shaft, start, p1 - d * 0.5, 0.045, seg=6)
    S.rod(a, grip, p1 - d * 0.55, p1, 0.085, seg=6)
    S.rod(a, grip, p1 - d * 0.02, p1 + d * 0.06, 0.11, seg=6)                     # pommeau
    b0 = p0 + d * 0.3
    S.rod(a, grip, b0, b0 + d * 0.04, 0.2, seg=8)                                  # rondelle


def snow_mound(a, c, sx, sy, sz, key="Snow"):
    a.ico(key, 1.0, c, scale=(sx, sy, sz), sub=1)


# 1. Skis et batons plantes, variante A (paire depareillee bleue et orange, batons croises en X, planche 151b n° 3)
def b_planted_a(a):
    planted_ski(a, "PisteBlue", -0.95, -0.05, rx=R(-4), ry=R(-5), rz=R(-6))
    planted_ski(a, "Orange", -0.15, 0.0, rx=R(-3), ry=R(4), rz=R(5))
    snow_mound(a, (-0.55, 0.0, -0.15), 1.25, 0.8, 0.55)
    planted_pole(a, (0.75, 0.1, 0.0), (1.85, 0.0, 4.15))
    planted_pole(a, (1.75, -0.1, 0.0), (0.7, 0.1, 4.15))
    for x in (0.75, 1.75):
        snow_mound(a, (x, 0.0, -0.08), 0.35, 0.35, 0.22)
    S.center_box(a)
    cols = V.Cols()
    cols.add("Skis", (-1.45, -0.5, 0), (2.0, 0.6, 5.0))
    return dict(cols=cols, markers={"Front": ((0, 0.8, 0), (0, 1, 0))}, groups_doc=[
        "Deux skis plantés **dépareillés** (bleu `PisteBlue`, orange `Orange`), légèrement écartés en V, fixations sombres "
        "(`Rubber`), **3 chevrons blancs génériques** par ski (aucun logo, aucun motif de marque) ; deux bâtons croisés en X "
        "(tube `Steel`, poignées et rondelles `Rubber`) ; petits tas de neige au pied (`Snow`).",
        "Recoloration possible dans Studio : chaque couleur de ski est sa propre MeshPart (`_PisteBlue`, `_Orange`) ; changer "
        "leur `Color` donne d'autres paires sans nouveau maillage. Collision : une boîte `Skis` (on ne traverse pas les skis)."])


# 2. Skis et batons plantes, variante B (paire assortie serree, batons poses contre les skis)
def b_planted_b(a):
    planted_ski(a, "Red", -0.18, 0.0, rx=R(-6), ry=R(-1.5))
    planted_ski(a, "Red", 0.18, 0.0, rx=R(-6), ry=R(1.5))
    snow_mound(a, (0.0, 0.05, -0.15), 0.95, 0.75, 0.5)
    planted_pole(a, (-0.7, 0.75, 0.0), (-0.12, 0.25, 4.1))
    planted_pole(a, (0.7, 0.75, 0.0), (0.12, 0.25, 4.1))
    for x in (-0.7, 0.7):
        snow_mound(a, (x, 0.75, -0.08), 0.3, 0.3, 0.2)
    S.center_box(a)
    cols = V.Cols()
    cols.add("Skis", (-0.9, -0.6, 0), (0.9, 1.0, 5.0))
    return dict(cols=cols, markers={"Front": ((0, 1.2, 0), (0, 1, 0))}, groups_doc=[
        "Paire de skis **assortis rouges** (`Red`, recolorable) plantés côte à côte, spatules qui se touchent presque ; deux "
        "bâtons plantés devant, appuyés contre les skis. Même ski que la variante A (même construction, autre pose)."])


# 3. Banc et chaussures de ski (planche 151b n° 4 ; sans le snowboard)
def boot(a, key, x, y, z, rz=0.0, sole="Rubber", buckle="Iron"):
    """Chaussure de ski (coque, tige avec inclinaison avant, semelle, 2 boucles). Pointe vers +Y, pose a (x, y, z)."""
    def ring(yc, ry, rx, zz, n=10, flat_back=0.0):
        pts = []
        for k in range(n):
            t = 2 * math.pi * k / n
            yy = yc + ry * math.sin(t)
            if flat_back and yy < yc:
                yy = yc + max(ry * math.sin(t), -ry * (1 - flat_back * (1 - abs(math.cos(t)))))
            pts.append((rx * math.cos(t), yy, zz))
        return pts
    vs = []
    vs += a.hull(sole, ring(0.03, 0.6, 0.22, 0.0) + ring(0.03, 0.6, 0.22, 0.13), smooth=False)
    shell = ring(0.02, 0.57, 0.21, 0.13) + ring(-0.03, 0.5, 0.21, 0.42) + [(0.0, 0.52, 0.34), (0.0, 0.3, 0.58)]
    shell += ring(-0.18, 0.33, 0.2, 0.7, n=8)
    vs += a.hull(key, shell, smooth=True)
    cuff = ring(-0.2, 0.34, 0.215, 0.55, n=8) + ring(-0.12, 0.33, 0.225, 1.3, n=8)
    vs += a.hull(key, cuff, smooth=True)
    vs += a.box(sole, (0.3, 0.12, 0.22), (0.0, 0.2, 1.33))                            # languette (chausson)
    for zb, yb in ((1.0, -0.02), (0.72, 0.08), (0.45, 0.25)):                        # leviers de boucle (cote externe)
        vs += a.box(buckle, (0.06, 0.3, 0.08), (0.215, yb, zb), rot=(R(-10), 0, 0))
    vs += a.box(sole, (0.46, 0.12, 0.1), (0.0, -0.32, 1.18))                         # sangle haute (power strap)
    S.xform(vs, Matrix.Translation(Vector((x, y, z))) @ Matrix.Rotation(rz, 4, "Z"))


def b_boot_bench(a):
    Lh, D, H = 4.0, 0.72, 1.65
    for s in (-1, 1):                                                                    # pieds en tretaux
        x = s * (Lh - 0.75)
        for sy in (-1, 1):
            a.beam("Timber", (x, sy * 0.15, H - 0.2), (x, sy * (D - 0.02), 0.0), 0.24, 0.24)
        a.bx("Timber", (x - 0.12, -D + 0.1, H - 0.38), (x + 0.12, D - 0.1, H - 0.2))
    a.bx("Timber", (-Lh + 0.75, -0.1, 0.55), (Lh - 0.75, 0.1, 0.75))                    # entretoise
    for sy in (-1, 1):                                                                   # assise : 2 planches
        a.bx("WoodLight", (-Lh, sy * 0.03 if sy > 0 else -D, H - 0.2), (Lh, D if sy > 0 else -0.03, H), bevel=0.03,
             grain=(1, 0, 0))
    a.bx("Snow", (-Lh + 0.02, -D + 0.05, H), (-Lh + 0.7, D - 0.05, H + 0.06), bevel=0.03, smooth=True)
    a.bx("Snow", (Lh - 0.5, -D + 0.05, H), (Lh - 0.02, D - 0.05, H + 0.05), bevel=0.02, smooth=True)
    # sur l'assise : paire bleue, paire orange ; au sol : paire sombre, paire bleue
    for x, rz in ((-2.75, R(4)), (-2.2, R(-3))):
        boot(a, "PisteBlue", x, 0.05, H, rz)
    for x, rz in ((-1.15, R(-6)), (-0.6, R(2))):
        boot(a, "Orange", x, -0.05, H, rz)
    for x, rz in ((-2.1, R(8)), (-1.55, R(-4))):
        boot(a, "Rubber", x, 0.45, 0.0, rz, sole="Iron")
    for x, rz in ((1.0, R(-10)), (1.6, R(5))):
        boot(a, "PisteBlue", x, 0.5, 0.0, rz)
    S.center_box(a)
    cols = V.Cols()
    cols.add("Bench", (-Lh, -D, 0), (Lh, D, H))
    return dict(cols=cols, markers={"Seat_1": ((2.4, 0.0, H), (0, 1, 0)), "Seat_2": ((0.9, 0.0, H), (0, 1, 0))},
                groups_doc=[
        "Banc de bois (2 planches `WoodLight` sur tréteaux `Timber`, entretoise), un peu de neige aux deux bouts. "
        "**8 chaussures de ski** : sur l'assise une paire bleue (`PisteBlue`) et une paire orange (`Orange`), au sol une paire "
        "sombre (`Rubber`) et une paire bleue ; coque, tige inclinée vers l'avant, semelle, languette, 2 boucles (`Iron`).",
        "Le snowboard de la planche est **retiré** (pas de snowboard au lancement). Repères `Seat_1` (bout libre de "
        "l'assise) et `Seat_2` (à côté des chaussures, un visiteur peut s'y asseoir pour se chausser). Collision : `Bench`."])


# 4. Presentoir de casques et masques en panneau a lattes (planche 151b n° 5)
def helmet(a, key, x, y, z, s=1.0, visor=None):
    """Casque de ski accroche, face vers +Y ; (x, y, z) = centre du bord. Bord releve devant (front), bas sur les cotes
    (oreillettes) et derriere (nuque). visor = (monture, ecran) : masque porte sur le front du casque."""
    pts = []
    for lv, (dz, rx, ry) in enumerate(((0.0, 0.5, 0.6), (0.3, 0.49, 0.58), (0.52, 0.4, 0.48), (0.67, 0.22, 0.27))):
        for k in range(12):
            t = 2 * math.pi * k / 12
            st, ct = math.sin(t), math.cos(t)
            zb = (-0.14 * ct * ct + (0.12 if st > 0 else -0.17) * st * st) if lv == 0 else 0.0
            pts.append((x + s * rx * ct, y + s * ry * st, z + s * (dz + zb)))
    pts.append((x, y - s * 0.05, z + s * 0.73))
    a.hull(key, pts, smooth=True)
    if visor:
        fr_, ln = visor
        band, lens = [], []
        for k in range(7):
            t = R(30 + 20 * k)
            for zz in (0.2, 0.46):
                band += [(x + s * 0.53 * math.cos(t), y + s * 0.63 * math.sin(t), z + s * zz)]
                band += [(x + s * 0.4 * math.cos(t), y + s * 0.5 * math.sin(t), z + s * zz)]
            if 1 <= k <= 5:
                for zz in (0.24, 0.42):
                    lens += [(x + s * 0.56 * math.cos(t), y + s * 0.665 * math.sin(t), z + s * zz)]
                    lens += [(x + s * 0.45 * math.cos(t), y + s * 0.55 * math.sin(t), z + s * zz)]
        a.hull(fr_, band, smooth=True)
        a.hull(ln, lens, smooth=True)


def goggle(a, frame, lens, x, y, z, tilt=R(-14), w=0.95, h=0.4):
    """Masque pose sur une tablette, appuye contre le panneau (y = face du panneau) ; ecran vers +Y. Monture galbee plus
    haute au centre qu'aux tempes, ecran en retrait dans la monture."""
    pf, pl = [], []
    for k in range(7):
        u = -1 + k / 3
        xx = u * w / 2
        yy = -0.1 * u * u
        hh = h * (1 - 0.28 * u * u)
        z0 = h * 0.14 * u * u
        for zz in (z0, z0 + hh):
            pf += [(xx, yy, zz), (xx, yy + 0.12, zz)]
        if abs(u) < 0.99:
            for zz in (z0 + hh * 0.16, z0 + hh * 0.84):
                pl += [(xx * 0.9, yy + 0.12, zz), (xx * 0.9, yy + 0.16, zz)]
    M = Matrix.Translation(Vector((x, y + 0.12, z))) @ Matrix.Rotation(tilt, 4, "X")
    S.xform(a.hull(frame, pf), M)
    S.xform(a.hull(lens, pl, smooth=True), M)
    S.xform(a.box(frame, (w * 0.55, 0.04, 0.12), (0, -0.06, h * 0.5)), M)          # sangle repliee derriere


def b_helmet_board(a):
    W, Ht = 2.95, 7.3
    for s in (-1, 1):                                                                      # montants et pieds en A
        x = s * W
        a.bx("Timber", (x - 0.18, -0.18, 0.2), (x + 0.18, 0.18, Ht))
        a.bx("Timber", (x - 0.2, -1.3, 0.0), (x + 0.2, 1.3, 0.28))
        for sy in (-1, 1):
            a.beam("Timber", (x, sy * 1.15, 0.2), (x, sy * 0.12, 1.75), 0.2, 0.2)
    a.bx("Timber", (-W - 0.22, -0.22, Ht), (W + 0.22, 0.22, Ht + 0.3))                     # traverse haute
    a.bx("Snow", (-W - 0.15, -0.2, Ht + 0.3), (W + 0.15, 0.2, Ht + 0.4), bevel=0.04, smooth=True)
    z = 1.1
    while z + 0.72 <= Ht + 0.01:                                                           # lattes (jour de 0,1)
        a.bx("WoodDark", (-W + 0.18, 0.18, z), (W - 0.18, 0.32, z + 0.72), grain=(1, 0, 0))
        z += 0.82
    yf = 0.32
    rows = (5.95, 4.3, 2.65)
    hk = (("PisteBlue", "Orange"), ("White", "PisteBlue"), ("Orange", "White"))
    for ri, zr in enumerate(rows):
        for ci, xh in enumerate((1.95, 0.75)):                                             # casques sur crochets
            S.rod(a, "Rubber", (xh, yf, zr + 0.55), (xh, yf + 0.55, zr + 0.62), 0.05, seg=6)
            vis = ("Rubber", "Lens" if ri != 1 else "Orange") if (ri + ci) % 2 == 0 else None
            helmet(a, hk[ri][ci], xh, yf + 0.62, zr, visor=vis)
        zs = zr - 0.55                                                                     # tablette a masques
        a.bx("Timber", (-2.55, yf, zs - 0.14), (-0.15, yf + 0.55, zs))
        a.bx("Timber", (-2.55, yf + 0.45, zs), (-0.15, yf + 0.55, zs + 0.08))
        for ci, xg in enumerate((-1.9, -0.8)):
            goggle(a, "Rubber", "Lens" if (ri + ci) % 2 == 0 else "Orange", xg, yf, zs)
    S.center_box(a)
    cols = V.Cols()
    cols.add("Board", (-W - 0.22, -1.3, 0), (W + 0.22, 1.3, Ht + 0.3))
    return dict(cols=cols, markers={"Front": ((0, 1.9, 0), (0, -1, 0))}, groups_doc=[
        "Présentoir autoportant : montants et pieds en A (`Timber`), **panneau à lattes** horizontales (`WoodDark`, jour de "
        "0,1 stud), neige sur la traverse. À gauche (vu de face) **6 casques unis** (bleu, orange, blanc ; bord relevé devant, oreillettes, 3 portent "
        "un masque sur le front) sur crochets (`Rubber`) ; à droite **3 tablettes** portant **6 masques** (monture `Rubber`, écran bleu nuit `Lens` ou orange miroir `Orange`).",
        "Aucun logo ni motif de marque sur les casques et les masques. Repère `Front` : place du client devant le "
        "présentoir, tourné vers lui. Collision : `Board`. Dos du panneau sans finition (à poser contre un mur ou une façade)."])


SPECS = [
    dict(name=PFX + "SkisPlanted_A", builder=b_planted_a, folder="KitSki", budget=800, file="skis_planted_a",
         short="Skis plantés A"),
    dict(name=PFX + "SkisPlanted_B", builder=b_planted_b, folder="KitSki", budget=800, file="skis_planted_b",
         short="Skis plantés B"),
    dict(name=PFX + "BootBench_A", builder=b_boot_bench, folder="KitSki", budget=1800, file="boot_bench_a",
         short="Banc et chaussures"),
    dict(name=PFX + "HelmetBoard_A", builder=b_helmet_board, folder="KitSki", budget=1800, file="helmet_board_a",
         short="Présentoir casques et masques"),
]
ROLE = {PFX + "SkisPlanted_A": "Skis dépareillés et bâtons croisés plantés dans la neige",
        PFX + "SkisPlanted_B": "Paire assortie plantée, bâtons appuyés",
        PFX + "BootBench_A": "Banc de bois et 8 chaussures de ski (sans snowboard)",
        PFX + "HelmetBoard_A": "Présentoir à lattes : 6 casques, 6 masques"}
INTRO = ["Planche 151b « Kit équipement de ski et râteliers » : **seulement ce qui manquait** au projet.",
         "**Déjà au projet, non refait** : râtelier à skis (`MET_KitShop_SkiRack` 3 paliers, `decor/ski_rack`), établi de "
         "fartage (`kit_interior` `WaxBench`), étagère à casques (`HelmetShelf`, `MET_Tree_HelmetShelf`), râtelier à "
         "chaussures (`BootRack`), skis anciens au mur (`Skis_Wall`).",
         "**Non fait** : râtelier à snowboards et snowboard posé contre le banc (pas de snowboard au lancement).",
         "**Aucun logo, nom ni motif de marque** (DEC-050) : skis unis à 3 chevrons blancs génériques, casques et masques unis ; "
         "« ALPIKA » n'est pas le nom du jeu.",
         "**Réemploi** : un seul ski (`planted_ski`) sert aux deux variantes ; les couleurs de ski sont des MeshParts "
         "séparées, recolorables dans Studio pour obtenir d'autres paires sans nouveau maillage (DEC-084)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Pas de variante palier 1 « blocs » (DEC-077) : ces objets sont du décor de la location et de l'école (palier 2 "
          "et 3) ; à demander si un palier 1 en a besoin.",
          "Chevrons blancs en faces simples (2 triangles, un seul côté visible : le dessus du ski)."]


if __name__ == "__main__":
    def render(sc, built, mdir):
        return [f"assets/models/{CAT}/" + L.render_sheet(root, sc, built, mdir, "ksg_tmp", "kit_skigear_sheet.png",
                                                         "Les 4 objets · avatar de 5 studs", cols_n=3,
                                                         extra_alpha={})]
    models = V.run_pipeline(root, "model_kit_skigear.py", "kit_skigear", "Kit équipement de ski (planche 151b)", SPECS,
                            render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                            finish_title="kit équipement de ski", category=CAT, fiche_prefix="import",
                            finish_prefix="finish")
    d = dict(title="Kit équipement de ski (planche 151b)", script="model_kit_skigear.py",
             blend=f"assets/blender/{CAT}/kit_skigear.blend", models=models,
             renders=[f"assets/models/{CAT}/kit_skigear_sheet.png"] if DO_RENDER else [],
             finish="finish_kit_skigear_studio.luau", intro=INTRO,
             sections=[("Synthèse (mesurée sur les FBX relus)", L.summary_rows(models, ROLE))], limits=LIMITS)
    V.write_fiche(os.path.join(root, "docs", "reports", f"import-kit-skigear-{V.TODAY}.md"), d)
    print(f"SKIGEAR_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
