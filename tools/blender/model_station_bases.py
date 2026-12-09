# model_station_bases.py : BASES MANQUANTES DES MODELES DE STATION (DEC-098, MODELES_STATION annexe A, point 3 de l'Art).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main, rien telecharge, aucune IA.
# Usage : blender --background --factory-startup --python tools/blender/model_station_bases.py -- <racine> [--no-render]
# Produit : assets/blender/decor/station_bases.blend, assets/models/decor/<piece>.fbx (+ _parts.json),
#   planche assets/models/decor/station_bases_sheet.png, tools/blender/finish_station_bases_studio.luau,
#   docs/reports/import-station-bases-<date>.md
#
# Trois modeles :
#  - MET_Decor_GardenIgloo_A : igloo de jardin (base `GardenIgloo` du type `Igloo`, emprise 12 x 12 studs au plus,
#    hauteur 8 au plus ; valeurs proposees par l'economie : 10 x 10 x 7). Assises de blocs de neige marquees par des joints
#    a l'ombre, tunnel d'entree, fanion rouge, petit tas de boules de neige. Pour les enfants (hameaux des sapins).
#  - MET_Landmark_SnowSculpture_A : monument « sculpture de neige » (base `SnowSculpture` du type `Monument`, 24 x 24
#    studs au plus, 40 de haut ; economie : 14 x 14 x 36). Marmotte geante en sentinelle, sculptee dans la neige tassee,
#    yeux et truffe de glace, sur un socle de neige a deux gradins et une plaque de glace vierge (aucun texte, DEC-050).
#    Formes arrondies volontaires : une sculpture de neige est lissee a la pelle et a la main.
#  - MET_Decor_SlotPile_A : emplacement vide (DEC-098 : « petit tas de neige tassee, sans piquet »), pose par le code sur
#    chaque emplacement libre ; 3 x 3 studs, tres bas, tres leger (il y en a jusqu'a 180 par plan).
import bpy, sys, os, math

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
CAT = "decor"


# =========================================================================================================
def igloo_courses(a, r, n, key_joint="SnowShade"):
    """Joints horizontaux des assises : anneaux fins a l'ombre, a la surface du dome (rayon r, centre au sol)."""
    for i in range(1, n):
        phi = (math.pi / 2) * i / n
        z = r * math.sin(phi)
        rr = r * math.cos(phi)
        a.cyl(key_joint, rr + 0.04, 0.10, (0, 0, z), seg=18, caps=False, smooth=True)


def b_garden_igloo(a):
    r = 3.9
    a.uvsphere("Snow", r, (0, 0, 0), seg=18, rings=10)  # moitie basse coupee au sol par build_objects
    igloo_courses(a, r, 5)
    # joints verticaux decales d'une assise a l'autre (petits traits a l'ombre)
    for i in range(5):
        phi0, phi1 = (math.pi / 2) * i / 5, (math.pi / 2) * (i + 1) / 5
        pm = (phi0 + phi1) / 2
        n = max(3, int(8 * math.cos(pm)))
        for j in range(n):
            th = 2 * math.pi * (j + 0.5 * (i % 2)) / n + 0.2
            if abs(math.atan2(math.sin(th), math.cos(th)) - math.pi / 2) < 0.5 and i < 2:
                continue  # pas de joint derriere le tunnel
            c = (r + 0.01) * math.cos(pm)
            x, y, z = c * math.cos(th), c * math.sin(th), r * math.sin(pm)
            h = r * (math.sin(phi1) - math.sin(phi0)) * 0.9
            a.box("SnowShade", (0.10, 0.10, h), (x, y, z), rot=(0, 0, th))
    # tunnel d'entree (demi-cylindre le long de +Y) et ouverture sombre
    tr = 1.75
    a.cyl("Snow", tr, 2.4, (0, r - 0.3, 0), rot=(R(-90), 0, 0), seg=14, smooth=True)
    a.cyl("SnowShade", tr + 0.05, 0.12, (0, r + 0.25, 0), rot=(R(-90), 0, 0), seg=14, caps=False)
    a.cyl("GlassDark", tr - 0.35, 0.05, (0, r - 0.3 + 2.4 + 0.03, 0), rot=(R(-90), 0, 0), seg=12)
    # fanion rouge au sommet
    S.rod(a, "WoodLight", (0, 0, r - 0.2), (0.1, 0, r + 2.0), 0.07, seg=6)
    a.faces("Fabric", [(0.1, 0, r + 1.95), (0.1, 0, r + 1.25), (1.2, 0.02, r + 1.62)], [(0, 1, 2)])
    a.faces("Fabric", [(0.1, 0, r + 1.95), (1.2, 0.02, r + 1.62), (0.1, 0, r + 1.25)], [(0, 1, 2)])
    # petit tas de boules de neige a cote de l'entree
    for (x, y, z, s) in ((2.6, 3.4, 0.35, 0.42), (3.25, 3.1, 0.35, 0.40), (2.95, 3.45, 0.95, 0.38)):
        a.ico("Snow", s, (x, y, z), sub=1)
    for bm in a.bms.values():  # dome recule : boite centree (tunnel compris) pour tenir dans 10 x 10 studs
        for v in bm.verts:
            v.co.y -= 1.05
    S.center_box(a)
    # 2026-12-09 (retour d'import, place v384) : 0 collision donnait un igloo traversable. Boîtes invisibles inscrites
    # dans le dôme (rayon 3,9, centre y = -1,05) et le tunnel (rayon 1,75, de y = 2,55 à 4,95) ; boules et fanion libres.
    # Chaque coin reste dans le dome (distance au centre <= rayon du dome a la hauteur du haut de la boite) : couche basse
    # en croix (carre + 2 bras, coins a 3,68 pour un rayon de 3,71 a z = 1,2), puis 2 carres de plus en plus petits.
    cy = -1.05
    cols = V.Cols()
    cols.add("Dome_Low", (-2.6, cy - 2.6, 0.0), (2.6, cy + 2.6, 1.2))
    cols.add("Dome_LowX", (-3.4, cy - 1.4, 0.0), (3.4, cy + 1.4, 1.2))
    cols.add("Dome_LowY", (-1.4, cy - 3.4, 0.0), (1.4, cy + 3.4, 1.2))
    cols.add("Dome_Mid", (-2.15, cy - 2.15, 1.2), (2.15, cy + 2.15, 2.4))
    cols.add("Dome_Top", (-1.33, cy - 1.33, 2.4), (1.33, cy + 1.33, 3.3))
    cols.add("Tunnel", (-1.22, r - 0.3 + cy, 0.0), (1.22, r - 0.3 + cy + 2.4, 1.25))
    return dict(cols=cols, markers={}, groups_doc=[
        "Dôme de neige à 5 assises (joints à l'ombre, `SnowShade`), tunnel d'entrée vers +Y (façade), ouverture "
        "sombre `GlassDark`, fanion rouge `Fabric` sur un bâton `WoodLight`, trois boules de neige. Collisions simples "
        "dans `Colliders` : 5 boîtes inscrites dans le dôme (couche basse en croix `Dome_Low`, `Dome_LowX`, `Dome_LowY` "
        "jusqu'à 1,2 stud, `Dome_Mid` jusqu'à 2,4, `Dome_Top` jusqu'à 3,3 ; aucun coin ne dépasse du dôme) et 1 dans le "
        "tunnel (`Tunnel`, 2,44 × 1,25 × 2,4) ; les MeshParts, les boules et le fanion ne collisionnent pas. "
        "(Avant le 2026-12-09 : aucune collision, igloo traversable.)"])


def b_snow_sculpture(a):
    k = 1.12  # echelle de la marmotte
    # socle de neige tassee a deux gradins + plaque de glace vierge en facade
    a.box("SnowShade", (14.0, 14.0, 2.0), (0, 0, 1.0), bevel=0.25, smooth=True)
    a.box("Snow", (11.2, 11.2, 2.2), (0, 0, 3.1), bevel=0.3, smooth=True)
    a.box("Ice", (5.0, 0.3, 1.3), (0, 5.75, 3.1), bevel=0.06)
    top = 4.2

    def E(key, c, s, sub=3, rot=(0, 0, 0)):
        a.ico(key, 1.0, (c[0] * k, c[1] * k, top + c[2] * k), scale=(s[0] * k, s[1] * k, s[2] * k), rot=rot, sub=sub)
    # corps dresse (sentinelle), cuisses, pieds, bras ramenes sur la poitrine
    E("Snow", (0, 0, 9.0), (5.0, 4.3, 9.4))
    for sx in (-1, 1):
        E("Snow", (sx * 3.3, 0.4, 2.8), (2.9, 3.8, 2.9), sub=2)
        E("Snow", (sx * 2.2, 4.0, 0.7), (1.5, 2.1, 0.8), sub=2)
        E("Snow", (sx * 1.8, 3.2, 12.6), (1.2, 1.5, 2.7), sub=2, rot=(R(-20), 0, R(sx * 12)))
        E("Snow", (sx * 1.2, 4.4, 10.2), (0.9, 0.9, 0.7), sub=1)  # mains
        E("Snow", (sx * 2.6, 0.6, 24.5), (0.95, 0.55, 0.95), sub=2)  # oreilles
        E("Ice", (sx * 1.55, 3.95, 23.2), (0.45, 0.3, 0.5), sub=1)  # yeux de glace
    E("SnowShade", (0, 3.2, 8.0), (3.0, 1.6, 5.6), sub=2)  # ventre (neige a l'ombre, plus lisse)
    E("Snow", (0, 1.3, 21.8), (3.8, 3.6, 3.4))  # tete
    E("Snow", (0, 4.2, 21.1), (1.9, 1.6, 1.45), sub=2)  # museau
    E("Ice", (0, 5.6, 21.6), (0.55, 0.4, 0.42), sub=1)  # truffe de glace
    E("SnowShade", (-0.45, 5.05, 20.0), (0.35, 0.2, 0.55), sub=1)  # dents (deux incisives, neige claire)
    E("SnowShade", (0.45, 5.05, 20.0), (0.35, 0.2, 0.55), sub=1)
    E("Snow", (0, -3.7, 1.2), (1.4, 2.3, 1.2), sub=2, rot=(R(10), 0, 0))  # queue posee sur le socle
    # traces de pelle sur le socle (deux congeres lissees aux angles arriere)
    V.drift(a, (-5.2, -5.2, top), (1.6, 1.6, 0.6), key="Snow", sub=1)
    V.drift(a, (5.2, -5.2, top), (1.6, 1.6, 0.6), key="Snow", sub=1)
    S.center_box(a)
    cols = V.Cols()
    cols.add("Socle", (-7.0, -7.0, 0.0), (7.0, 7.0, top))
    cols.add("Corps", (-5.4 * k, -4.6 * k, top), (5.4 * k, 5.0 * k, top + 26.0 * k))
    return dict(cols=cols, markers={}, groups_doc=[
        "Socle de neige à deux gradins (14 × 14 puis 11,2 × 11,2 studs), plaque de glace vierge en façade (aucun texte, "
        "DEC-050) ; marmotte en sentinelle sculptée dans la neige (corps, cuisses, pieds, bras, tête, museau, oreilles), "
        "yeux et truffe de glace (`Ice`), ventre et incisives en `SnowShade`. Collisions simples dans `Colliders` : "
        "socle + boîte du corps ; toutes les MeshParts sans collision."])


def b_slot_pile(a):
    V.drift(a, (0, 0, 0), (1.3, 1.15, 0.55), key="Snow", sub=2)
    V.drift(a, (0.5, -0.35, 0), (0.65, 0.55, 0.36), key="SnowShade", sub=2)
    S.center_box(a)
    return dict(cols=V.Cols(), markers={}, groups_doc=[
        "Petit tas de neige tassée (deux congères), sans piquet : marque d'un emplacement libre (DEC-098). Sans "
        "collision, CastShadow désactivé conseillé (jusqu'à 180 par plan)."])


SPECS = []
ROLE = {}


def add(name, fn, budget, role, folder, file):
    SPECS.append(dict(name=name, builder=fn, folder=folder, budget=budget, file=file, short=name))
    ROLE[name] = role


add("MET_Decor_GardenIgloo_A", b_garden_igloo, 1400, "base `GardenIgloo` (type `Igloo`)", "Decor", "garden_igloo_a")
add("MET_Landmark_SnowSculpture_A", b_snow_sculpture, 3200, "base `SnowSculpture` (type `Monument`)", "Landmarks",
    "snow_sculpture_a")
add("MET_Decor_SlotPile_A", b_slot_pile, 200, "emplacement vide (tas de neige, sans piquet)", "Decor", "slot_pile_a")


# =========================================================================================================
def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "sb_tmp", ref, res=(600, 460), samples=24)
    W_, H_ = S.save_grid(t, 3, os.path.join(mdir, "station_bases_sheet.png"))
    print(f"SHEET station_bases_sheet.png {W_}x{H_}", flush=True)
    return [f"assets/models/{CAT}/station_bases_sheet.png"]


INTRO = ["Commande : Studio Director, DEC-098 point 3 (bases manquantes des modèles de station, "
         "`docs/design/MODELES_STATION.md` annexe A). Les valeurs de points, de famille et de prix des deux bases sont "
         "celles proposées par le game-economy-designer (`tools/validation/economy_station_models_check.py`, `PENDING`), "
         "à simuler à leur création ; l'Art ne fixe que la forme et l'emprise."]


def sections(models):
    lim = {"MET_Decor_GardenIgloo_A": "12 × 12 × 8 (type `Igloo`) ; économie 10 × 10 × 7",
           "MET_Landmark_SnowSculpture_A": "24 × 24 × 40 (type `Monument`) ; économie 14 × 14 × 36",
           "MET_Decor_SlotPile_A": "plus petit que tous les types (le plus petit : borne 2 × 2)"}
    rows = ["| Modèle | Rôle | Size Studio X × Y × Z (studs) | Limite | Triangles / budget | MeshParts |",
            "|---|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        rows.append(f"| `{m['name']}` | {ROLE[m['name']]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {lim[m['name']]} | "
                    f"{m['rr']['triangles']} / {m['budget']} | {len(m['rr']['parts'])} |")
    conf = ["Branchement proposé (Lead, game-economy-designer) :", "",
            "- `GardenIgloo` : `kitDecor(\"GardenIgloo\", …, \"Decor/MET_Decor_GardenIgloo_A\")`, emprise 10 × 10 ;",
            "- `SnowSculpture` : `Landmarks/MET_Landmark_SnowSculpture_A`, emprise 14 × 14 ;",
            "- emplacement vide : `Decor/MET_Decor_SlotPile_A`, posé par le code au centre de chaque emplacement libre, "
            "sans collision, `CastShadow = false`, jamais sélectionnable comme objet."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Branchement", conf)]


LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Marmotte sculptée : formes simples arrondies (assumées pour une sculpture de neige), lisible de loin ; aucun "
          "détail fin cuit dans une carte de normales (neige unie, matériau Snow de Roblox).",
          "Le tas de l'emplacement vide est très léger mais répété : à mesurer en jeu avec 180 tas (MeshPart unique "
          "réutilisée, aucun script dedans)."]

models = V.run_pipeline(root, "model_station_bases.py", "station_bases", "Bases des modèles de station", SPECS,
                        render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                        finish_title="bases des modèles de station", category=CAT, fiche_prefix="import",
                        finish_prefix="finish")
print(f"SB_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
d = dict(title="Bases des modèles de station : igloo de jardin, sculpture de neige, emplacement vide",
         script="model_station_bases.py", blend=f"assets/blender/{CAT}/station_bases.blend", models=models,
         renders=[f"assets/models/{CAT}/station_bases_sheet.png"] if DO_RENDER else [],
         finish="finish_station_bases_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-station-bases-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
