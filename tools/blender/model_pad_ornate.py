# model_pad_ornate.py : PLAQUE D'ACHAT UNIQUE, version sculptee (lot E de l'agent Art permanent, planche 116, DEC-079).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_pad_ornate.py -- <racine> [--no-render]
# Produit : assets/blender/pads/pad_ornate.blend, assets/models/pads/pad_ornate_small.fbx et pad_ornate_work.fbx
#   (+ _parts.json), planche pad_ornate_sheet.png, tools/blender/finish_pad_ornate_studio.luau,
#   docs/reports/import-pad-ornate-<date>.md
#
# DEC-079 : la version du palier 3 de la planche 116 (plaque sculptee, ornements de laiton, lanternes) est utilisee DES LE
# DEBUT, pour toutes les plaques ; les pas au sol (MET_Pad_Footprint_A) et la fleche ne sont PAS touches ; la ligne
# lumineuse de la planche est ignoree. Aucun texte, aucun prix, aucune piece modelises : le prix vient du SurfaceGui pose
# par le jeu sur la face du dessus de `_WoodLight` (DEC-050).
#
# CONTRAT DU CODE (src/shared/Utilities/PadModels.luau, PadRules ; fiche pad_small) REPRIS A L'IDENTIQUE :
#  - pieces `_WoodLight` (dalle centrale, couleur d'etat posee par le client ; CENTREE sur la dalle : PadModels ramene le
#    pivot au centre de `_WoodLight`), `_Ring` (Neon, liseré d'etat), `_Light` (4 verres de lanternes, Neon allume /
#    Glass eteint) ;
#  - pivot = centre du dessous, bas du modele 0,25 stud sous la neige (PadModels.Sink) ; avant = +Y Blender = -Z Roblox ;
#  - 2 tailles : `Small` dalle 6 x 6 (MET_Pad_Small) et `Work` dalle 8 x 8 (MET_Pad_Work).
import bpy, sys, os, math, json
from mathutils import Vector, Matrix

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
U = V.U
CAT = "pads"
SLUG = "pad_ornate"
PFX = "MET_Pad_Ornate_"

S.register_keys({"Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton : cadre, volutes, etoiles de la plaque (planche 116)")})

Z_STONE, Z_WOOD, Z_BRASS, Z_RING = 0.55, 0.60, 0.66, 0.57


def spiral_xy(a, key, c, r0, r1, a0, turns, w=0.09, h=0.05, z=0.0, seg=10):
    pts = []
    for i in range(seg + 1):
        t = i / seg
        ang = a0 + t * turns * 2 * math.pi
        r = r0 + (r1 - r0) * t
        pts.append(Vector((c[0] + r * math.cos(ang), c[1] + r * math.sin(ang), z)))
    for i in range(seg):
        a.beam(key, tuple(pts[i]), tuple(pts[i + 1]), w, h)


def star(a, key, c, r, z, h=0.05, rot=0.0):
    pts = []
    for i in range(10):
        rr = r if i % 2 == 0 else r * 0.45
        t = rot + math.pi / 2 + i * math.pi / 5
        pts.append((c[0] + rr * math.cos(t), c[1] + rr * math.sin(t)))
    n = len(pts)
    vs = [(x, y, z) for x, y in pts] + [(x, y, z + h) for x, y in pts]
    faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    a.faces(key, vs, faces)


def build_pad(a, side):
    h = side / 2
    b_in = h - 0.6              # bord interieur de la pierre
    ring_in = b_in - 0.15
    fr_in = ring_in - 0.15      # bord interieur du cadre de laiton = bord du bois
    # bordure de pierre taillee (4 barres, angles pleins)
    a.bx("Stone", (-h, -h, 0), (h, -b_in, Z_STONE))
    a.bx("Stone", (-h, b_in, 0), (h, h, Z_STONE))
    a.bx("Stone", (-h, -b_in, 0), (-b_in, b_in, Z_STONE))
    a.bx("Stone", (b_in, -b_in, 0), (h, b_in, Z_STONE))
    # liseré d'etat (Neon) dans la gorge, 4 bandes
    a.bx("Ring", (-b_in, -b_in, 0.3), (b_in, -ring_in, Z_RING))
    a.bx("Ring", (-b_in, ring_in, 0.3), (b_in, b_in, Z_RING))
    a.bx("Ring", (-b_in, -ring_in, 0.3), (-ring_in, ring_in, Z_RING))
    a.bx("Ring", (ring_in, -ring_in, 0.3), (b_in, ring_in, Z_RING))
    # cadre de laiton et dalle de bois (centree : pivot de PadModels)
    for s in (-1, 1):
        a.bx("Brass", (-ring_in, (fr_in if s > 0 else -ring_in), 0.3), (ring_in, (ring_in if s > 0 else -fr_in), Z_BRASS))
        a.bx("Brass", ((fr_in if s > 0 else -ring_in), -fr_in, 0.3), ((ring_in if s > 0 else -fr_in), fr_in, Z_BRASS))
    a.bx("WoodLight", (-fr_in, -fr_in, 0.3), (fr_in, fr_in, Z_WOOD), grain=(1, 0, 0))
    # volutes et etoiles de laiton aux 4 coins du bois (le centre reste libre pour le prix)
    for sx in (-1, 1):
        for sy in (-1, 1):
            c = (sx * (fr_in - 0.55), sy * (fr_in - 0.55))
            a0 = math.atan2(-sy, -sx)
            spiral_xy(a, "Brass", c, 0.38, 0.08, a0, 0.85 * (1 if sx * sy > 0 else -1), z=Z_WOOD + 0.02, seg=6)
            star(a, "Brass", (sx * (fr_in - 1.15), sy * (fr_in - 0.35)), 0.16, Z_WOOD)
    # piliers d'angle a lanternes
    lights = {}
    k = 0
    for sx in (-1, 1):
        for sy in (-1, 1):
            k += 1
            x, y = sx * h, sy * h
            a.bx("WoodDark", (x - 0.45, y - 0.45, 0), (x + 0.45, y + 0.45, 1.3), grain=(0, 0, 1))
            a.bx("Brass", (x - 0.52, y - 0.52, 1.3), (x + 0.52, y + 0.52, 1.45), bevel=0.03)
            a.bx("Brass", (x - 0.5, y - 0.5, Z_STONE), (x + 0.5, y + 0.5, Z_STONE + 0.1))
            lights[f"Light_{k}"] = (V.lantern(a, (x, y, 1.45), s=0.72), None)
    # fronton sculpte a l'arriere (-Y), sur la bordure de pierre
    yb = -h + 0.3
    w = b_in - 0.4
    a.prism_y("WoodDark", [(-w, Z_STONE), (w, Z_STONE), (0, Z_STONE + 1.15)], yb - 0.15, yb + 0.15)
    a.beam("Brass", (-w - 0.1, yb + 0.17, Z_STONE + 0.02), (0, yb + 0.17, Z_STONE + 1.2), 0.12, 0.06)
    a.beam("Brass", (w + 0.1, yb + 0.17, Z_STONE + 0.02), (0, yb + 0.17, Z_STONE + 1.2), 0.12, 0.06)
    pts = []  # etoile verticale du fronton
    for i in range(10):
        rr = 0.24 if i % 2 == 0 else 0.11
        t = math.pi / 2 + i * math.pi / 5
        pts.append((rr * math.cos(t), Z_STONE + 0.45 + rr * math.sin(t)))
    a.prism_y("Brass", pts, yb + 0.15, yb + 0.22)
    for sx in (-1, 1):
        pts = []  # volute du fronton (plan XZ)
        for i in range(7):
            t = i / 6
            ang = R(200) - t * 1.6 * math.pi * sx
            r = 0.3 * (1 - 0.7 * t)
            pts.append(Vector((sx * w * 0.5 + r * math.cos(ang), yb + 0.18, Z_STONE + 0.35 + r * math.sin(ang))))
        for i in range(6):
            a.beam("Brass", tuple(pts[i]), tuple(pts[i + 1]), 0.06, 0.06)
    V.anchor(a, (-h - 0.52, -h - 0.52, 0.0), (h + 0.52, h + 0.52, 3.0))
    c = V.Cols()
    c.add("Plate", (-h, -h, 0), (h, h, Z_STONE))
    for sx in (-1, 1):
        for sy in (-1, 1):
            c.add(f"Pillar_{'F' if sy > 0 else 'B'}{'R' if sx > 0 else 'L'}", (sx * h - 0.45, sy * h - 0.45, 0),
                  (sx * h + 0.45, sy * h + 0.45, 1.45))
    lights["Price"] = ((0, 0, Z_WOOD), (0, 0, 1))
    return dict(cols=c, markers=lights, expect=(side + 1.04, 3.0, side + 1.04),
                groups_doc=[f"Plaque d'achat sculptée (planche 116, palier 3, DEC-079), dalle {side:g} × {side:g} studs : "
                            "bordure de pierre taillée texturée, liseré d'état `_Ring` (Neon, 4 bandes dans la gorge), cadre "
                            "de laiton, dalle de bois `_WoodLight` (couleur d'état posée par le client ; dessus à 0,60 stud du "
                            f"bas, {2 * fr_in:g} × {2 * fr_in:g} studs libres pour le prix en SurfaceGui, repère `Price`), "
                            "volutes et étoiles de laiton aux 4 coins, fronton sculpté à étoile à l'arrière, 4 piliers à "
                            "lanternes (`_Light` = les 4 verres ; repères `Light_1` à `Light_4`).",
                            "Aucun texte ni prix modélisé ; la pièce d'or de la planche n'est pas modélisée (elle passerait "
                            "sous le prix) : l'icône du billet (DEC-081) vient du SurfaceGui."])


SPECS = [dict(name=PFX + "Small", builder=lambda a: build_pad(a, 6.0), folder="Pads", budget=1600, file="pad_ornate_small",
              short="Ornate_Small"),
         dict(name=PFX + "Work", builder=lambda a: build_pad(a, 8.0), folder="Pads", budget=1600, file="pad_ornate_work",
              short="Ornate_Work")]


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
        for o in b["objs"]:
            if o.name.endswith("_Ring"):
                o.data.materials[0] = V.simple_mat("M_Ring_glow", "6EE09A", 0.3, emit=1.5)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "po_tmp", ref, res=(900, 640), samples=32, direction=(0.8, 1.25, 0.9), zoom=1.05)
    W_, H_ = S.save_grid(t, 2, os.path.join(mdir, "pad_ornate_sheet.png"))
    print(f"SHEET pad_ornate_sheet.png {W_}x{H_}", flush=True)
    for o in ref:
        o.hide_render = True
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/pad_ornate_sheet.png"]


INTRO = ["Commande : agent Art permanent (DEC-088), lot E de `docs/reports/art-inventaire-planches-2026-12-09.md` ; planche "
         "**116** (plaque d'achat, palier 3 seulement) ; DEC-079 : cette version sculptée sert **dès le début du jeu** pour "
         "toutes les plaques ; les pas au sol et la flèche ne changent pas ; la ligne lumineuse de la planche est ignorée.",
         "", "Contrat du code repris de `MET_Pad_Small` / `MET_Pad_Work` (fiches `assets/models/pads/pad_small_FICHE.md`, "
         "`pad_work_FICHE.md`) : mêmes clés `_WoodLight`, `_Ring`, `_Light`, même pivot (centre du dessous), même "
         "enfoncement (0,25 stud), mêmes côtés de dalle (6 et 8 studs). Planche de contrôle : "
         "`assets/models/pads/pad_ornate_sheet.png`."]
POSE = ["- **Remplacement proposé** (Lead, `src/shared/Utilities/PadModels.luau`, `PAD_ASSETS`) : `Small = \"Pads/MET_Pad_Ornate_Small\"`, "
        "`Work = \"Pads/MET_Pad_Ornate_Work\"` ; le reste (pivot au centre de `_WoodLight`, `Sink` 0,25, couleurs d'état, "
        "PointLight unique sur `_Light`) ne change pas. Les anciens modèles restent dans le dépôt (retour possible).",
        "- Différences avec P5 : 4 lanternes (au lieu de 1 ou 2) dans **une seule** MeshPart `_Light` (son centre = centre de la "
        "plaque, à 1,8 stud du bas) ; la PointLight unique peut y rester. Dessus du bois à 0,60 stud du bas (0,35 au-dessus "
        "de la neige) : marche franchie sans saut.",
        "- Collisions : `Plate` (dalle) et 4 piliers ; aucune MeshPart ne collisionne. Le fronton (1,15 stud) n'a pas de "
        "collision propre (il est dans l'épaisseur de la bordure arrière)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Le branchement dans le jeu est du code (Lead) : tant que `PadModels.PAD_ASSETS` n'est pas changé, les plaques P5 "
          "restent affichées.",
          "4 lanternes par plaque : au plus 3 plaques visibles par joueur (`PadRules.MaxShown`) = 12 verres Neon, aucune "
          "lumière de plus (une PointLight par plaque comme avant)."]


models = V.run_pipeline(root, "model_pad_ornate.py", SLUG, "Plaque d'achat sculptée (lot E, planche 116)", SPECS,
                        render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                        finish_title="plaques d'achat sculptées (lot E)", category=CAT, fiche_prefix="import",
                        finish_prefix="finish")
d = dict(title="Plaque d'achat sculptée (lot E, planche 116)", script="model_pad_ornate.py", blend=f"assets/blender/{CAT}/{SLUG}.blend",
         models=models, renders=([f"assets/models/{CAT}/pad_ornate_sheet.png"] if DO_RENDER else []),
         finish=f"finish_{SLUG}_studio.luau", intro=INTRO, sections=[("Pose et branchement", POSE)], limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-pad-ornate-{V.TODAY}.md"), d)
print(f"KIT_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
