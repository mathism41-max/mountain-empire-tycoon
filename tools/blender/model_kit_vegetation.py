# model_kit_vegetation.py : KIT VEGETATION D'HIVER, complements (planche 161 v2) : seulement ce qui manquait.
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main, rien telecharge.
# Usage : blender --background --factory-startup --python tools/blender/model_kit_vegetation.py -- <racine> [--no-render]
# Produit : assets/blender/kit_vegetation/kit_vegetation.blend, assets/models/kit_vegetation/<objet>.fbx (+ _parts.json),
#   planche assets/models/kit_vegetation/kit_vegetation_sheet.png, tools/blender/finish_kit_vegetation_studio.luau,
#   docs/reports/import-kit-vegetation-<date>.md
#
# Deja au projet (NON refait) : sapins enneiges S 3 m, M 5 m, L 8 m (MET_Tree_Fir_*, assets_p1.fir), sapin tres enneige
# 4,5 m et jeune sapin a demi enfoui (assets_p2), sapin de limite des arbres, buissons, tronc couche et souche (kit_forest).
# Fait ici : sapin enneige TRES PETIT (1,5 m) et TRES GRAND (12 m) avec le MEME generateur que S, M, L (assets_p1.fir,
# meme style, la serie fait 5 tailles) ; melezes d'hiver dores en 3 tailles ; herbes seches en 2 touffes.
# Pieces repetees en grand nombre : le plus leger possible (sapin <= 1 500 triangles, herbes <= 300), 1 ou 2 MeshParts.
# Pas de micro-tetraedres _Anchor (une MeshPart de moins) : le pivot de FinishImport est le centre de la boite, au sol ;
# les formes sont tirees presque symetriques autour du tronc (ecart mesure dans la fiche).
import bpy, sys, os, math, random
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import kit_lot_common as L
import assets_p1 as P1

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "kit_vegetation"
PFX = "MET_KitVeg_"

KEYS = {
    "Larch": ("C8963E", "Grass", 0.90, 0.0, False, "aiguilles dorees des melezes d'hiver (planche 161 v2)"),
    "DryGrass": ("C9A96B", "Grass", 0.95, 0.0, False, "herbes seches blondes qui depassent de la neige"),
}
S.register_keys(KEYS)


def metres_to_studs(a):
    """Les generateurs de assets_p1 travaillent en metres ; le pipeline du village construit en studs."""
    for b in a.bms.values():
        for v in b.verts:
            v.co = v.co / U


# =========================================================================================================
# 1-2. Sapins enneiges tres petit et tres grand (meme generateur que MET_Tree_Fir_S/M/L)
def b_fir_xs(a):
    P1.fir(a, 1.5, 3, 91, rmul=0.34)
    # tronc fondu dans la cle Fir (cache sous l'etage du bas) : 2 MeshParts seulement
    tr = a.bms.pop("Bark")
    tr.free()
    a.cyl("Fir", 0.05, 0.4, (0, 0, 0), seg=5, r2=0.03)
    metres_to_studs(a)
    return dict(cols=V.Cols(), groups_doc=[
        "Sapin enneigé **très petit** (1,5 m, jeune pousse) : 3 étages dentelés `Fir` et leur neige `Snow`, généré par le "
        "**même générateur** que `MET_Tree_Fir_S/M/L` (`assets_p1.fir`) : la série compte 5 tailles. Tronc caché sous "
        "l'étage du bas, fondu dans `Fir` (2 MeshParts). Sans collision (on le traverse comme un buisson)."])


def b_fir_xl(a):
    P1.fir(a, 12.0, 9, 97, rmul=0.24)
    for ang, z, ln in ((R(30), 1.6, 0.9), (R(160), 2.1, 0.7), (R(260), 1.3, 0.6)):    # 3 chicots secs au pied
        p0 = Vector((0.3 * math.cos(ang), 0.3 * math.sin(ang), z))
        p1 = p0 + Vector((ln * math.cos(ang), ln * math.sin(ang), -0.25))
        S.rod(a, "Bark", p0, p1, 0.05, seg=4)
    metres_to_studs(a)
    cols = V.Cols()
    cols.add("Trunk", (-1.5, -1.5, 0), (1.5, 1.5, 14.0))
    return dict(cols=cols, groups_doc=[
        "Sapin enneigé **très grand** (12 m ≈ 43 studs, arbre géant) : 9 étages dentelés, neige sur chaque étage, tronc "
        "`Bark` visible au pied avec 3 chicots secs. Même générateur que `MET_Tree_Fir_S/M/L`. 3 MeshParts (le tronc brun "
        "se voit sous la couronne, comme les sapins S, M, L) ; collision : le tronc seulement (`Trunk`, 3 × 14 studs)."])


# =========================================================================================================
# 3-5. Melezes d'hiver dores : tronc fin jusqu'a la pointe, verticilles de touffes dorees tombantes, tronc visible entre
def tuft(a, key, base, ang, length, width, droop, thick):
    """Touffe de rameaux : fuseau aplati qui part du tronc et retombe ; ~12 triangles."""
    d = Vector((math.cos(ang), math.sin(ang), 0.0))
    side = Vector((-d.y, d.x, 0.0))
    b = Vector(base)
    mid = b + d * length * 0.55 + Vector((0, 0, -droop * 0.35))
    tip = b + d * length + Vector((0, 0, -droop))
    pts = [b + Vector((0, 0, thick * 0.5)), b - Vector((0, 0, thick * 0.5)),
           mid + side * width * 0.5, mid - side * width * 0.5, mid + Vector((0, 0, thick)), mid - Vector((0, 0, thick)),
           tip + side * width * 0.3, tip - side * width * 0.3, tip + Vector((0, 0, thick * 0.5))]
    a.hull(key, [tuple(p) for p in pts], smooth=True)


def larch(a, h, seed, whorls, per=5, rmul=0.22):
    """h en studs. Couronne conique etroite, branches basses plus longues et plus tombantes."""
    rnd = random.Random(seed)
    a.cyl("Bark", h * 0.022, h * 0.97, (0, 0, 0), seg=6, r2=h * 0.004)
    z0 = h * 0.2
    for i in range(whorls):
        t = i / max(1, whorls - 1)
        z = z0 + (h * 0.93 - z0) * t
        ln = h * rmul * (1 - 0.82 * t) * rnd.uniform(0.85, 1.1) + 0.35
        n = per if t < 0.7 else max(3, per - 2)
        a0 = rnd.uniform(0, 2 * math.pi)
        for k in range(n):
            ang = a0 + 2 * math.pi * k / n + rnd.uniform(-0.25, 0.25)
            tuft(a, "Larch", (0, 0, z + rnd.uniform(-0.3, 0.3)), ang, ln * rnd.uniform(0.85, 1.1), ln * 0.62,
                 ln * (0.3 - 0.15 * t), 0.25 + 0.25 * (1 - t))
    a.cone("Larch", h * 0.03 + 0.25, h * 0.09, (0, 0, h * 0.9), seg=5)                # pointe
    for k in range(2):                                                                     # 2 branches mortes au pied
        ang = rnd.uniform(0, 2 * math.pi)
        z = h * (0.1 + 0.05 * k)
        p0 = Vector((0.0, 0.0, z))
        S.rod(a, "Bark", p0, p0 + Vector((math.cos(ang), math.sin(ang), -0.15)) * h * 0.06, h * 0.006 + 0.03, seg=4)


def larch_info(h, label, tris_hint):
    cols = V.Cols()
    cols.add("Trunk", (-0.6, -0.6, 0), (0.6, 0.6, h * 0.6))
    return dict(cols=cols, groups_doc=[
        f"Mélèze d'hiver **{label}** ({V.fr(h * U, 1)} m ≈ {V.fr(h, 0)} studs) : tronc fin `Bark` jusqu'à la pointe, "
        "verticilles de **touffes dorées tombantes** (`Larch` #C8963E, matière Grass) qui laissent voir le tronc, 2 branches "
        "mortes au pied. **2 MeshParts**. Sans neige sur les aiguilles (le mélèze les perd en hiver : couleur dorée de "
        "la planche). Collision : le tronc seulement (`Trunk`)."])


def b_larch_s(a):
    larch(a, 18.0, 301, 7, per=5)
    return larch_info(18.0, "petit", 0)


def b_larch_m(a):
    larch(a, 28.0, 302, 9, per=5)
    return larch_info(28.0, "moyen", 0)


def b_larch_l(a):
    larch(a, 39.0, 303, 11, per=6, rmul=0.2)
    return larch_info(39.0, "grand", 0)


# =========================================================================================================
# 6-7. Herbes seches : brins en tetraedres effiles (visibles des deux cotes), epis, petit tas de neige
def blade(a, key, base, ang, h, lean, w=0.09, rnd=None):
    b = Vector(base)
    d = Vector((math.cos(ang), math.sin(ang), 0.0))
    tip = b + d * lean * h + Vector((0, 0, h))
    side = Vector((-d.y, d.x, 0.0)) * w
    p = [b + side, b - side, b + d * w * 0.8, tip]
    a.faces(key, [tuple(q) for q in p], [(0, 1, 3), (1, 2, 3), (2, 0, 3)])


def grass(a, seed, n, hmin, hmax, rad, heads=0, mound=(1.2, 1.0, 0.35)):
    rnd = random.Random(seed)
    for i in range(n):
        r = rad * math.sqrt(rnd.random())
        th = rnd.uniform(0, 2 * math.pi)
        base = (r * math.cos(th), r * math.sin(th), -0.05)
        h = rnd.uniform(hmin, hmax)
        blade(a, "DryGrass", base, th + rnd.uniform(-0.6, 0.6), h, rnd.uniform(0.15, 0.45))
    for i in range(heads):
        r = rad * 0.6 * math.sqrt(rnd.random())
        th = rnd.uniform(0, 2 * math.pi)
        h = hmax * rnd.uniform(1.0, 1.2)
        lean = rnd.uniform(0.05, 0.2)
        b = Vector((r * math.cos(th), r * math.sin(th), -0.05))
        d = Vector((math.cos(th), math.sin(th), 0.0))
        top = b + d * lean * h + Vector((0, 0, h))
        blade(a, "DryGrass", tuple(b), th, h * 0.82, lean, w=0.035)
        c = b + d * lean * h * 0.9 + Vector((0, 0, h * 0.9))
        a.hull("DryGrass", [tuple(c + Vector((0, 0, -0.35))), tuple(top), tuple(c + Vector((0.07, 0, 0))),
                            tuple(c + Vector((-0.07, 0, 0))), tuple(c + Vector((0, 0.07, 0))), tuple(c + Vector((0, -0.07, 0)))],
               smooth=True)                                                                  # epi
    a.ico("Snow", 1.0, (0, 0, -0.12), scale=mound, sub=1)


def b_grass_a(a):
    grass(a, 401, 38, 0.9, 2.0, 1.1, heads=0, mound=(1.3, 1.1, 0.3))
    a.keep_normals.add("DryGrass")
    return dict(cols=V.Cols(), groups_doc=[
        "Touffe d'**herbes sèches** basse et large (2 studs) : 38 brins blonds effilés (`DryGrass`, faces visibles des deux "
        "côtés, couchés par le vent dans tous les sens) sur un petit tas de neige (`Snow`). 2 MeshParts, sans collision. "
        "Se sème par dizaines en lisière, au bord des pistes et des chemins."])


def b_grass_b(a):
    grass(a, 402, 30, 1.4, 3.0, 0.9, heads=7, mound=(1.1, 1.0, 0.3))
    a.keep_normals.add("DryGrass")
    return dict(cols=V.Cols(), groups_doc=[
        "Touffe d'**herbes sèches hautes à épis** (3,5 studs) : 30 brins et 7 tiges à épi (plumet), même clé `DryGrass`, "
        "petit tas de neige. 2 MeshParts, sans collision. Variante haute de la touffe A (mélanger les deux, tourner, "
        "mettre à l'échelle 0,7 à 1,3)."])


SPECS = [
    dict(name=PFX + "FirSnow_XS", builder=b_fir_xs, folder="KitVegetation", budget=600, file="fir_snow_xs",
         short="Sapin très petit (1,5 m)"),
    dict(name=PFX + "FirSnow_XL", builder=b_fir_xl, folder="KitVegetation", budget=1500, file="fir_snow_xl",
         short="Sapin très grand (12 m)"),
    dict(name=PFX + "Larch_S", builder=b_larch_s, folder="KitVegetation", budget=1000, file="larch_s",
         short="Mélèze petit"),
    dict(name=PFX + "Larch_M", builder=b_larch_m, folder="KitVegetation", budget=1200, file="larch_m",
         short="Mélèze moyen"),
    dict(name=PFX + "Larch_L", builder=b_larch_l, folder="KitVegetation", budget=1500, file="larch_l",
         short="Mélèze grand"),
    dict(name=PFX + "DryGrass_A", builder=b_grass_a, folder="KitVegetation", budget=300, file="dry_grass_a",
         short="Herbes sèches A"),
    dict(name=PFX + "DryGrass_B", builder=b_grass_b, folder="KitVegetation", budget=300, file="dry_grass_b",
         short="Herbes sèches B"),
]
ROLE = {PFX + "FirSnow_XS": "Sapin enneigé très petit (5 tailles avec Fir_S/M/L)",
        PFX + "FirSnow_XL": "Sapin enneigé très grand, arbre géant",
        PFX + "Larch_S": "Mélèze d'hiver doré, petit",
        PFX + "Larch_M": "Mélèze d'hiver doré, moyen",
        PFX + "Larch_L": "Mélèze d'hiver doré, grand",
        PFX + "DryGrass_A": "Touffe d'herbes sèches basse",
        PFX + "DryGrass_B": "Touffe d'herbes sèches haute à épis"}
INTRO = ["Planche 161 v2 « Kit végétation d'hiver » : **seulement ce qui manquait** au projet.",
         "**Déjà au projet, non refait** : sapins enneigés `MET_Tree_Fir_S` (3 m), `_M` (5 m), `_L` (8 m), `MET_Tree_FirSnow_A/B`, "
         "`MET_Tree_FirTreeline_A` (`assets/models/vegetation/`), buissons, tronc couché et souche (`kit_forest`).",
         "**Série des 5 tailles de sapins enneigés** : `FirSnow_XS` (1,5 m) · `Fir_S` (3 m) · `Fir_M` (5 m) · `Fir_L` (8 m) · "
         "`FirSnow_XL` (12 m) ; XS et XL sortent du **même générateur** (`assets_p1.fir`) pour garder le même style.",
         "Pièces faites pour être répétées en grand nombre : **2 MeshParts** par objet (3 pour le sapin géant, dont le "
         "tronc brun se voit), pas de micro-tétraèdres `_Anchor`, triangles au plus bas (mesurés ci-dessous)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Sans `_Anchor` : FinishImport pose le pivot au centre de la boîte au sol ; le tronc peut en être décalé de quelques "
          "dixièmes de stud (sans conséquence pour de la végétation semée).",
          "Brins d'herbe en faces fines : rendu à vérifier en qualité basse (ils peuvent scintiller de loin ; prévoir une "
          "distance d'affichage courte côté code, ou les réserver au premier plan).",
          "Non demandés, non faits : sapins sans neige et nouveaux buissons de la planche (les buissons du kit forêt font "
          "533 à 948 triangles : une version ≤ 300 est possible si besoin)."]


if __name__ == "__main__":
    def render(sc, built, mdir):
        return [f"assets/models/{CAT}/" + L.render_sheet(root, sc, built, mdir, "kveg_tmp", "kit_vegetation_sheet.png",
                                                         "Les 7 pièces · avatar de 5 studs", cols_n=4, gap=4.0,
                                                         line_dir=(0.3, 1.0, 0.3), line_zoom=1.1)]
    models = V.run_pipeline(root, "model_kit_vegetation.py", "kit_vegetation", "Kit végétation d'hiver (planche 161 v2)",
                            SPECS, render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                            finish_title="kit végétation d'hiver", category=CAT, fiche_prefix="import",
                            finish_prefix="finish")
    d = dict(title="Kit végétation d'hiver (planche 161 v2)", script="model_kit_vegetation.py",
             blend=f"assets/blender/{CAT}/kit_vegetation.blend", models=models,
             renders=[f"assets/models/{CAT}/kit_vegetation_sheet.png"] if DO_RENDER else [],
             finish="finish_kit_vegetation_studio.luau", intro=INTRO,
             sections=[("Synthèse (mesurée sur les FBX relus)", L.summary_rows(models, ROLE))], limits=LIMITS)
    V.write_fiche(os.path.join(root, "docs", "reports", f"import-kit-vegetation-{V.TODAY}.md"), d)
    print(f"VEGETATION_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
