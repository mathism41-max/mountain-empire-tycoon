# model_village_train.py : petit train de montagne du village (docs/design/VILLAGE.md §3.1 plaques 2, 7, 13 ; §9).
# Proprietaire : art-blender-artist. Inspiration : assets/references/objets/48_gare-petit-train.jpg (automotrice rouge a
# deux cabines, voiture creme et rouge) ; aucun texte, aucun numero, aucune marque modelises.
# Usage (headless) :
#   blender --background --factory-startup --python tools/blender/model_village_train.py -- <racine> [--no-render]
# Produit : assets/blender/village/train.blend, assets/models/village/train_loco.fbx et train_car.fbx (+ _parts.json),
#   assets/models/village/train_sheet.png, tools/blender/finish_village_train_studio.luau,
#   docs/reports/import-village-train-<date>.md
#
# Deux modeles separes : MET_Village_Train_Loco (automotrice a deux cabines) et MET_Village_Train_Car (voiture, repetee x2
# ou x3 par le code). Repere de chaque modele (studs, Blender) : origine = milieu des deux bogies, au niveau du DESSUS DU
# RAIL ; longueur selon Y, avant vers +Y Blender = -Z Roblox (LookVector = sens de marche) ; geometrie symetrique en X et
# en Y, donc le pivot pose par FinishImport (centre de la boite, au sol) tombe exactement sur cette origine.
# Voie : ecartement de 4 studs entre axes des rails (roues a x = +-2), sommet du rail a y = 0 (comme le portail de tunnel).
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

GAUGE = 4.0           # entre axes des rails (studs)
WR = 1.0              # rayon des roues
FRAME = (2.2, 3.0)    # chassis
W = 5.0               # demi-largeur de caisse
ROOF0 = 12.4          # haut des faces laterales
LOCO = dict(half=8.5, bogie=5.0, buf=0.8)
CAR = dict(half=10.5, bogie=7.0, buf=0.7)


def wheelset(a, y, seg):
    for s in (-1, 1):
        x = s * GAUGE / 2
        a.cyl("Steel", WR, 0.36, (x - 0.18, y, WR), rot=(0, R(90), 0), seg=seg, smooth=True)
    a.cyl("Iron", 0.16, GAUGE - 0.36, (-GAUGE / 2 + 0.18, y, WR), rot=(0, R(90), 0), seg=5, smooth=False, caps=False)


def bogie(a, yc, wb, seg):
    for dy in (-wb / 2, wb / 2):
        wheelset(a, yc + dy, seg)
    for s in (-1, 1):
        x = s * (GAUGE / 2 + 0.55)
        a.bx("Iron", (x - 0.22, yc - wb / 2 - 0.9, 0.75), (x + 0.22, yc + wb / 2 + 0.9, 1.55))       # longeron
        for dy in (-wb / 2, wb / 2):
            a.bx("Iron", (x - 0.3, yc + dy - 0.45, 0.55), (x + 0.3, yc + dy + 0.45, 1.45))            # boite d'essieu
        a.bx("Steel", (x - 0.25, yc - 0.9, 1.55), (x + 0.25, yc + 0.9, 2.1))                           # suspension
    a.bx("Iron", (-GAUGE / 2 - 0.8, yc - 0.35, 1.4), (GAUGE / 2 + 0.8, yc + 0.35, FRAME[0]))            # traverse


def underframe(a, half):
    a.bx("Iron", (-W + 0.4, -half + 0.1, FRAME[0]), (W - 0.4, half - 0.1, FRAME[1]))
    a.bx("Iron", (-3.2, -2.1, 1.3), (3.2, 2.1, FRAME[0]))                                             # coffres
    a.bx("Steel", (-W + 0.7, -1.6, 1.5), (-3.3, 1.6, FRAME[0]))


def buffers(a, half, buf):
    """Traverse de tamponnement, 2 tampons, attelage central, aux deux bouts. Renvoie la demi-longueur hors tout."""
    for s in (-1, 1):
        y0 = s * half
        a.bx("Iron", (-W + 0.5, min(y0, y0 + s * 0.35), FRAME[0] - 0.2), (W - 0.5, max(y0, y0 + s * 0.35), FRAME[1] + 0.9))
        for x in (-3.0, 3.0):
            a.cyl("Iron", 0.2, buf - 0.15, (x, y0 + s * 0.3, 3.3), rot=(R(-90 * s), 0, 0), seg=5, smooth=False, caps=False)
            a.cyl("Steel", 0.48, 0.15, (x, y0 + s * (0.3 + buf - 0.15), 3.3), rot=(R(-90 * s), 0, 0), seg=6, smooth=False)
        a.bx("Iron", (-0.45, min(y0 + s * 0.3, y0 + s * (buf + 0.3)), 2.75), (0.45, max(y0 + s * 0.3, y0 + s * (buf + 0.3)), 3.35))
    return half + 0.3 + buf


def steps(a, ys):
    for y in ys:
        for s in (-1, 1):
            a.bx("Iron", (s * (W - 0.1) - 0.45, y - 0.8, 1.6), (s * (W - 0.1) + 0.45, y + 0.8, 1.8))


def side_window(a, y, w, z0, z1, key="Glass", sill=True):
    for s in (-1, 1):
        a.bx(key, (s * W - 0.06, y - w / 2, z0), (s * W + 0.06, y + w / 2, z1))
        if sill:
            a.bx("Iron", (s * W - 0.08, y - w / 2 - 0.1, z0 - 0.12), (s * W + 0.08, y + w / 2 + 0.1, z0))  # appui


def door(a, y, z0, z1, w=1.8, glass=(8.4, 10.6), rail=True):
    """Porte laterale (deux cotes) : joints sombres, fenetre de porte, main courante."""
    for s in (-1, 1):
        x = s * W
        for dy in (-w / 2, w / 2):
            a.bx("Iron", (x - 0.07, y + dy - 0.05, z0), (x + 0.07, y + dy + 0.05, z1))
        a.bx("Iron", (x - 0.07, y - w / 2, z1 - 0.1), (x + 0.07, y + w / 2, z1))
        a.bx("Glass", (x - 0.06, y - w / 2 + 0.35, glass[0]), (x + 0.06, y + w / 2 - 0.35, glass[1]))
        if rail:
            a.bx("Steel", (x + s * 0.12 - 0.05, y + w / 2 + 0.25, 4.0), (x + s * 0.12 + 0.05, y + w / 2 + 0.35, 7.8))


def roof(a, half, key="Steel", seg=8, crown=1.0, snow_trim=0.9, snow_spans=None):
    prof = [(-W - 0.1, ROOF0 - 0.1)]
    for i in range(seg + 1):
        t = math.pi * i / seg
        prof.append((-(W + 0.1) * math.cos(t), ROOF0 + crown * math.sin(t)))
    prof.append((W + 0.1, ROOF0 - 0.1))
    a.prism_y(key, prof, -half - 0.15, half + 0.15)
    # neige : calotte plus etroite, bords arrondis
    sp = []
    ws = W - snow_trim
    for i in range(seg + 1):
        t = math.pi * i / seg
        sp.append((-ws * math.cos(t), ROOF0 + 0.15 + (crown + 0.5) * math.sin(t) * 0.96))
    for y0, y1 in (snow_spans or [(-half + 0.6, half - 0.6)]):
        a.prism_y("Snow", sp, y0, y1)
    a.bx("Iron", (-W - 0.2, -half - 0.1, ROOF0 - 0.25), (-W - 0.05, half + 0.1, ROOF0 - 0.05))          # gouttieres
    a.bx("Iron", (W + 0.05, -half - 0.1, ROOF0 - 0.25), (W + 0.2, half + 0.1, ROOF0 - 0.05))


# =========================================================================================================
def build_loco(a):
    half, bog = LOCO["half"], LOCO["bogie"]
    markers = {}
    for yc in (-bog, bog):
        bogie(a, yc, 2.8, 10)
    underframe(a, half)
    # caisse rouge : plan octogonal (pans coupes aux cabines), du chassis au toit
    pts = []
    for sy in (-1, 1):
        for sx in (-1, 1):
            for (x, y) in ((W, half - 1.1), (W - 0.6, half - 0.25), (W - 1.3, half)):
                for z in (FRAME[1], ROOF0):
                    pts.append((sx * x, sy * y, z))
    a.hull("Red", pts)
    a.bx("Cream", (-W - 0.04, -half + 1.0, 7.3), (W + 0.04, half - 1.0, 7.55))                         # filet creme
    for s in (-1, 1):
        a.bx("Cream", (-W + 1.4, s * half - 0.04, 7.3), (W - 1.4, s * half + 0.04, 7.55))
    a.bx("Iron", (-W - 0.05, -half + 0.9, FRAME[1]), (W + 0.05, half - 0.9, FRAME[1] + 0.35))             # bas de caisse
    roof(a, half, snow_spans=[(-half + 0.6, 0.8), (5.0, half - 0.6)])
    # cabines : 3 vitres frontales, phares, feu haut, essuie-glaces, chasse-neige ; aux deux bouts
    for s in (-1, 1):
        yf = s * half
        for x0, x1 in ((-3.55, -1.25), (-1.05, 1.05), (1.25, 3.55)):
            a.bx("Glass", (x0, min(yf, yf + s * 0.06), 8.1), (x1, max(yf, yf + s * 0.06), 10.9))
        a.bx("Iron", (-3.7, min(yf, yf + s * 0.05), 7.95), (3.7, max(yf, yf + s * 0.05), 8.1))
        a.bx("Iron", (-3.7, min(yf, yf + s * 0.05), 10.9), (3.7, max(yf, yf + s * 0.05), 11.05))
        for x in (-1.15, 1.15):
            a.bx("Iron", (x - 0.1, min(yf, yf + s * 0.05), 8.1), (x + 0.1, max(yf, yf + s * 0.05), 10.9))
        for i, x in enumerate((-3.0, 3.0)):
            a.cyl("Iron", 0.5, 0.25, (x, yf, 4.9), rot=(R(-90 * s), 0, 0), seg=6, smooth=False)
            a.cyl("Light", 0.36, 0.3, (x, yf, 4.9), rot=(R(-90 * s), 0, 0), seg=6, smooth=False)
            markers[f"Lights_{2 + i if s > 0 else 5 + i}"] = ((x, yf + s * 0.3, 4.9), (0, s, 0))
        a.cyl("Iron", 0.48, 0.25, (0, yf, 11.75), rot=(R(-90 * s), 0, 0), seg=6, smooth=False)
        a.cyl("Light", 0.34, 0.3, (0, yf, 11.75), rot=(R(-90 * s), 0, 0), seg=6, smooth=False)
        markers[f"Lights_{1 if s > 0 else 4}"] = ((0, yf + s * 0.3, 11.75), (0, s, 0))
        a.prism_x("Iron", [(yf - s * 0.2, 0.45), (yf - s * 0.2, FRAME[0] - 0.2), (yf + s * 0.75, FRAME[0] - 0.2),
                           (yf + s * 1.05, 0.45)], -W + 0.8, W - 0.8)                                    # chasse-neige
    # cotes : vitre de cabine, porte de cabine, 3 baies du compartiment
    for s in (-1, 1):
        side_window(a, s * 6.65, 1.1, 8.4, 10.8)
        door(a, s * 4.9, 3.4, 11.4, w=1.7)
    for y in (-2.6, 0.0, 2.6):
        side_window(a, y, 2.0, 8.2, 10.8)
    steps(a, (-4.9, 4.9))
    # toit : pantographe replie (cote avant), coffres de resistances (cote arriere)
    for x in (-1.6, 1.6):
        for y in (1.4, 4.4):
            a.cyl("White", 0.22, 0.55, (x, y, ROOF0 + 0.95), seg=6, smooth=True)
    a.bx("Iron", (-1.8, 1.2, ROOF0 + 1.5), (1.8, 4.6, ROOF0 + 1.7))
    for x in (-1.2, 1.2):
        a.beam("Iron", (x, 1.6, ROOF0 + 1.7), (x, 3.6, ROOF0 + 2.4), 0.12, 0.12)
        a.beam("Iron", (x, 3.6, ROOF0 + 2.4), (x * 0.4, 2.2, ROOF0 + 2.85), 0.1, 0.1)
    a.bx("Steel", (-2.6, 2.05, ROOF0 + 2.85), (2.6, 2.35, ROOF0 + 3.05))                                 # archet
    a.bx("Steel", (-2.2, -5.0, ROOF0 + 0.8), (2.2, -1.8, ROOF0 + 1.6), bevel=0.05)
    a.bx("Snow", (-2.1, -4.9, ROOF0 + 1.6), (2.1, -1.9, ROOF0 + 1.85), bevel=0.08, smooth=True)
    hl = buffers(a, half, LOCO["buf"])
    markers["Coupler_Front"] = ((0, hl, 3.05), (0, 1, 0))
    markers["Coupler_Rear"] = ((0, -hl, 3.05), (0, -1, 0))
    for i, (s, y) in enumerate(((1, 4.9), (-1, 4.9), (1, -4.9), (-1, -4.9)), start=1):
        markers[f"Door_{i}"] = ((s * (W + 1.0), y, 0.0), (s, 0, 0))
    return dict(cols=V.Cols(), markers=markers, attrs={"HalfLength": V.num(hl), "Gauge": V.num(GAUGE)},
                groups_doc=[f"Demi-longueur hors tampons : **{V.fr(hl)} studs** (attribut `HalfLength`) ; écartement "
                            f"**{V.fr(GAUGE)} studs** entre axes des rails (attribut `Gauge`).",
                            "`_Light` : 3 feux à chaque bout (Neon) ; `Lights_1` à `Lights_3` = bout avant (+LookVector), "
                            "`Lights_4` à `Lights_6` = bout arrière. Pour un phare : une SpotLight sur `Lights_1` (≤ 16 studs).",
                            "`_Glass` : vitres chaudes #FFB65C (cabines et compartiment éclairés).",
                            "Aucune collision (train animé côté client : il ne doit pas pousser les joueurs)."])


def build_car(a):
    half, bog = CAR["half"], CAR["bogie"]
    markers = {}
    for yc in (-bog, bog):
        bogie(a, yc, 2.6, 8)
    underframe(a, half)
    a.bx("Red", (-W, -half, FRAME[1]), (W, half, 7.45))
    a.bx("Iron", (-W - 0.04, -half, 7.35), (W + 0.04, half, 7.55))                                       # filet
    a.bx("Cream", (-W, -half, 7.45), (W, half, ROOF0))
    a.bx("Iron", (-W - 0.05, -half + 0.2, FRAME[1]), (W + 0.05, half - 0.2, FRAME[1] + 0.3))
    roof(a, half, seg=8)
    for y in (-5.6, -2.8, 0.0, 2.8, 5.6):
        side_window(a, y, 2.0, 8.3, 10.9, sill=False)
    for s in (-1, 1):
        door(a, s * 8.9, 3.4, 11.4, w=1.8, glass=(8.4, 10.6), rail=False)
        # bout : porte d'intercirculation, soufflet en caoutchouc
        yf = s * half
        a.bx("Iron", (-1.0, min(yf, yf + s * 0.05), 3.4), (1.0, max(yf, yf + s * 0.05), 11.2))
        a.bx("Glass", (-0.7, min(yf, yf + s * 0.08), 8.4), (0.7, max(yf, yf + s * 0.08), 10.6))
        a.bx("Rubber", (-1.6, min(yf, yf + s * 0.45), 3.6), (1.6, max(yf, yf + s * 0.45), 11.0))
    steps(a, (-8.9, 8.9))
    hl = buffers(a, half, CAR["buf"])
    markers["Coupler_Front"] = ((0, hl, 3.05), (0, 1, 0))
    markers["Coupler_Rear"] = ((0, -hl, 3.05), (0, -1, 0))
    for i, (s, y) in enumerate(((1, 8.9), (-1, 8.9), (1, -8.9), (-1, -8.9)), start=1):
        markers[f"Door_{i}"] = ((s * (W + 1.0), y, 0.0), (s, 0, 0))
    return dict(cols=V.Cols(), markers=markers, attrs={"HalfLength": V.num(hl), "Gauge": V.num(GAUGE)},
                groups_doc=[f"Demi-longueur hors tampons : **{V.fr(hl)} studs** (attribut `HalfLength`).",
                            "`_Cream` : caisse haute crème (clé ajoutée au kit, couleur posée par la finition) ; caisse basse "
                            "`_Red` comme la locomotive.",
                            "Aucune collision (train animé côté client)."])


def render(sc, built, mdir):
    loco, car = built
    for b in built:
        V.apply_preview_materials(root, b["objs"])
    hl_l = float(loco["info"]["attrs"]["HalfLength"])
    hl_c = float(car["info"]["attrs"]["HalfLength"])
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    offs = [-(hl_l + hl_c) - k * 2 * hl_c for k in range(3)]
    for o in car["objs"]:
        o.location.y = offs[0] * V.U
    for k in (1, 2):
        for o in car["objs"]:
            c = o.copy()
            c.location.y = offs[k] * V.U
            extra.objects.link(c)
    rail = V.simple_mat("M_Rail", "2A2D33", 0.5)
    tie = V.simple_mat("M_Tie", "4A3020", 0.9)
    y0, y1 = offs[2] - hl_c - 6, hl_l + 10
    for s in (-1, 1):
        V.ghost_box(extra, f"Rail_{s}", (s * GAUGE / 2 - 0.15, y0, -0.45), (s * GAUGE / 2 + 0.15, y1, 0.0), rail)
    n = int((y1 - y0) / 1.8)
    for i in range(n):
        y = y0 + 0.9 + i * 1.8
        V.ghost_box(extra, f"Tie_{i}", (-3.4, y - 0.4, -0.7), (3.4, y + 0.4, -0.45), tie)
    V.person(extra, 7.5, 4.0)
    paths = V.render_views(root, sc, (-6, offs[0] - hl_c, 0), (6, hl_l, 16), [("front", (0.8, 0.75, 0.32), 45)],
                           os.path.join(mdir, "train_tmp"), res=(900, 640), ground_z=-0.7, zoom=1.35)
    paths += V.render_views(root, sc, (-6, offs[2] - hl_c, 0), (6, hl_l, 16), [("side", (1.0, -0.12, 0.22), 45)],
                            os.path.join(mdir, "train_tmp"), res=(900, 640), ground_z=-0.7, zoom=1.9)
    V.composite_row(paths, os.path.join(mdir, "train_sheet.png"))
    for o in car["objs"]:
        o.location.y = 0.0
    return ["assets/models/village/train_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Train`, locomotive de montagne + voiture répétée ×2 / ×3, "
           "12 × 40 studs, 6 000 triangles pour locomotive + 3 voitures) ; plaques 2 (le train s'arrête), 7 (plus de monde), "
           "13 (3e voiture). Inspiration : planche 48 (automotrice rouge à deux cabines, voiture crème et rouge) ; aucun "
           "numéro, aucun nom, aucune marque.", "",
           "Deux modèles : `MET_Village_Train_Loco` (automotrice à deux cabines : on n'a jamais à la retourner) et "
           "`MET_Village_Train_Car` (posée 1, 2 ou 3 fois par le code). Pivot de chacun = **milieu des deux bogies, au niveau "
           "du dessus du rail** ; LookVector = sens de marche ; géométrie symétrique, donc `FinishImport` (centre de la boîte, "
           "au sol) donne exactement ce pivot."],
    sections=[("Voie et attelage (pour le Lead et le futur module de voie)", [
        "- **Écartement : 4 studs entre axes des rails** (roues à x = ±2 du pivot), sommet du rail à y = 0 du pivot, comme "
        "l'origine du portail de tunnel (« niveau du rail »). Le module de voie `MET_Village_TrackTunnel` (§9) reprendra ces "
        "cotes : rails à ±2 studs de l'axe, champignon 0,3 stud, traverses de 6,8 × 0,8 studs.",
        "- Largeur de caisse 10,4 studs (gabarit du portail : 12 × 16 ; pantographe replié à 15,5 studs).",
        "- **Chaîner les véhicules** : distance entre pivots = `HalfLength` du véhicule de devant + `HalfLength` de celui de "
        "derrière (tampons au contact). Locomotive puis voitures vers l'arrière (−LookVector). Repères `Coupler_Front` / "
        "`Coupler_Rear` au centre des attelages.",
        "- Longueur hors tampons : locomotive + 1 voiture ≈ 41 studs (commande : 40), + 3 voitures ≈ 85 studs. Le quai de la "
        "gare mesure 64 studs : avec 3 voitures, la locomotive et la 1re voiture s'arrêtent le long du quai (choix de mise en "
        "scène, comme une vraie gare de montagne), ou le code centre la rame.",
        "- `Door_1` à `Door_4` : points au sol à 1 stud des portes (2 de chaque côté), tournés vers l'extérieur : les voyageurs "
        "apparaissent là, du côté du quai.",
        "- Animation côté client (§10 : 0 octet réseau) : `PivotTo` le long de l'axe de la voie ; roues non séparées (trop petites "
        "pour être vues tourner à 20 studs/s)."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates (aucune texture PBR : peinture lisse, comme un vrai matériel roulant) ; occlusion ambiante non cuite.",
            "Les rails et traverses de la planche sont un aperçu (rendu seulement), pas le module de voie.",
            "Roues fixes (pas de pièces séparées pour les faire tourner) : à ajouter seulement si le créateur le demande."])


V.run_pipeline(root, "model_village_train.py", "train", "Petit train du village (`MET_Village_Train_Loco`, `MET_Village_Train_Car`)",
               [dict(name="MET_Village_Train_Loco", builder=build_loco, folder="Village", budget=2200, file="train_loco"),
                dict(name="MET_Village_Train_Car", builder=build_car, folder="Village", budget=1270, file="train_car")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="petit train du village")

# palette Studio regeneree (cle Cream) : meme methode que le grand chalet
for mod in ("assets_p1", "assets_p2", "assets_p3", "assets_p4", "assets_p5", "assets_p6", "assets_p7", "assets_p8", "assets_p9",
            "assets_v1"):
    if os.path.exists(os.path.join(HERE, mod + ".py")):
        __import__(mod)
K.write_luau(os.path.join(HERE, "apply_palette_studio.luau"))
print("PALETTE_LUAU regeneree", flush=True)
