# model_quarter_houses.py : MAISONS DES 5 QUARTIERS DE RENOMMEE (DEC-098, MODELES_STATION §9 bis, point 4 de l'Art).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main, rien telecharge, aucune IA.
# Usage : blender --background --factory-startup --python tools/blender/model_quarter_houses.py -- <racine> [--no-render]
# Produit : assets/blender/village/quarter_houses.blend, assets/models/village/quarter_q<palier>_<a|b>[_far].fbx
#   (+ _parts.json), planche assets/models/village/quarter_houses_sheet.png, tools/blender/finish_quarter_houses_studio.luau,
#   docs/reports/import-quarter-houses-<date>.md
#
# Variantes des maisons du village (MET_Village_HouseSleeping : rez de pierre ou d'enduit, etage en madriers, toit a 2 pans
# charge de neige, volets, cheminee), 24 x 24 studs comme les maisons de lotissement. Par quartier, 2 silhouettes :
#   A = faitage parallele a la rue (egout sur la rue), B = pignon sur rue (faitage perpendiculaire), fenetres differentes.
# Par quartier, une couleur et un detail propres :
#   palier 6  Les Sorbiers          : volets rouge sorbier, rez de pierre
#   palier 7  Les Balcons           : balcon de bois a l'etage, volets bois clair
#   palier 8  Les Myrtilles         : rez enduit blanc, volets bleu myrtille
#   palier 9  Le Quartier du train  : pierre et madriers sombres, marquise de fer au-dessus de la porte
#   palier 10 Le Pre d'Emile        : ferme basse de plain-pied, volets vert pre
# Chaque maison a une version LOINTAINE (_Far) : bloc, toit, neige, fenetres en aplat (environ 90 triangles), a montrer
# au-dela de la distance choisie par le Lead (budget PS5 : village de 148 000 a 180 000 triangles au plus avec 40 maisons).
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
CAT = "village"

KEYS = {
    "PaintSorb": ("A8322A", "Wood", 0.75, 0.0, True, "bois peint rouge sorbier : volets du quartier Les Sorbiers"),
    "PaintBerry": ("44507E", "Wood", 0.75, 0.0, True, "bois peint bleu myrtille : volets du quartier Les Myrtilles"),
    "PaintMeadow": ("4E7347", "Wood", 0.75, 0.0, True, "bois peint vert pre : volets du quartier Le Pre d'Emile"),
}
S.register_keys(KEYS)

STYLE = {
    6: dict(name="Les Sorbiers", base="Stone", upper="WoodDark", shut="PaintSorb", gf=7.0, eave=12.0, pitch=38.0),
    7: dict(name="Les Balcons", base="Stone", upper="WoodDark", shut="WoodLight", gf=7.0, eave=12.5, pitch=36.0,
            balcony=True),
    8: dict(name="Les Myrtilles", base="Plaster", upper="WoodDark", shut="PaintBerry", gf=7.0, eave=12.0, pitch=40.0),
    9: dict(name="Le Quartier du train", base="Stone", upper="Timber", shut="Timber", gf=7.5, eave=12.5, pitch=34.0,
            canopy=True),
    10: dict(name="Le Pré d'Émile", base="WoodDark", upper=None, shut="PaintMeadow", gf=8.0, eave=8.0, pitch=30.0,
             wide=True),
}
BOX = ((-12.0, -12.0, 0.0), (12.0, 12.0, 20.0))


# Versions allegees des fenetres, porte et cheminee du village (memes formes, sans biseaux : budget de 800 triangles)
fbox = V.fbox


def win(a, face, plane, s, z0, w, h, shut, cross=True):
    fbox(a, "WoodLight", face, plane, s - w / 2 - 0.28, s + w / 2 + 0.28, 0.0, 0.16, z0 - 0.05, z0 + h + 0.3)
    fbox(a, "Glass", face, plane, s - w / 2, s + w / 2, 0.16, 0.2, z0, z0 + h)
    if cross:
        fbox(a, "WoodLight", face, plane, s - 0.08, s + 0.08, 0.2, 0.28, z0, z0 + h, grain="z")
    fbox(a, "Snow", face, plane, s - w / 2 - 0.35, s + w / 2 + 0.35, 0.0, 0.5, z0 - 0.3, z0 - 0.05)
    if shut:
        g = a.group
        a.group = "Shutters"
        for s0, s1 in ((s - w - 0.35, s - w / 2 - 0.3), (s + w / 2 + 0.3, s + w + 0.35)):
            fbox(a, shut, face, plane, s0, s1, 0.02, 0.22, z0 - 0.02, z0 + h + 0.02, grain="z")
        a.group = g


def door_l(a, plane, s, w=2.8, h=6.4, z0=0.4):
    fbox(a, "WoodLight", "F", plane, s - w / 2 - 0.3, s + w / 2 + 0.3, 0.0, 0.16, z0, z0 + h + 0.32)
    fbox(a, "Timber", "F", plane, s - w / 2, s + w / 2, 0.16, 0.26, z0, z0 + h, grain="z")
    fbox(a, "Glass", "F", plane, s - w / 2 + 0.35, s + w / 2 - 0.35, 0.26, 0.29, z0 + h * 0.68, z0 + h - 0.35)
    fbox(a, "Iron", "F", plane, s + w / 2 - 0.5, s + w / 2 - 0.3, 0.26, 0.42, z0 + h * 0.45, z0 + h * 0.45 + 0.5)
    fbox(a, "Stone", "F", plane, s - w / 2 - 0.5, s + w / 2 + 0.5, 0.0, 1.4, 0.0, z0)


def chim(a, x, y, z0, z1, w=1.6):
    a.bx("Stone", (x - w / 2, y - w / 2, z0), (x + w / 2, y + w / 2, z1))
    a.bx("Concrete", (x - w / 2 - 0.2, y - w / 2 - 0.2, z1), (x + w / 2 + 0.2, y + w / 2 + 0.2, z1 + 0.35))
    a.bx("Snow", (x - w / 2 - 0.1, y - w / 2 - 0.1, z1 + 0.35), (x + w / 2 + 0.1, y + w / 2 + 0.1, z1 + 0.6))
    return (x, y, z1 + 0.8)


def house(a, tier, var):
    st = STYLE[tier]
    wide = st.get("wide", False)
    BX = 9.0 if wide else 7.5           # demi-largeur (le long de la rue, X)
    YF = 6.0 if wide else 6.5           # facade vers +Y
    YB = -YF
    GF, EAVE, PITCH = st["gf"], st["eave"], st["pitch"]
    ridge = "X" if var == "A" else "Y"
    if wide and var == "B":
        BX, YF, YB = 7.0, 7.5, -7.5     # ferme : pignon sur rue plus profond
    sh = ("Shutters", None)
    # murs : rez (pierre, enduit ou bois) + etage en madriers
    a.bx(st["base"], (-BX, YB, 0), (BX, YF, GF if st["upper"] else EAVE))
    if st["upper"]:
        a.bx(st["upper"], (-BX, YB, GF), (BX, YF, EAVE))
        a.bx("Timber", (-BX - 0.15, YF - 0.05, GF - 0.2), (BX + 0.15, YF + 0.15, GF + 0.2))
    for x in (-BX, BX):
        a.bx("Timber", (x - 0.3, YF - 0.3, 0.3 if not st["upper"] else GF), (x + 0.3, YF + 0.3, EAVE), grain=(0, 0, 1))
    top = a.gable_roof(2 * BX, YF - YB, EAVE, PITCH, overhang=1.0, thick=0.45, snow=0.85, ridge_axis=ridge,
                       roof_key="Roof", snow_key="Snow", gable_key=st["upper"] or st["base"])
    # facade : porte + fenetres (A : porte a gauche ; B : porte au milieu sous le pignon)
    door_x = -BX + 3.0 if var == "A" else 0.0
    door_l(a, YF, door_x)
    if var == "A":
        win(a, "F", YF, BX - 3.4, 2.6, 2.3, 2.7, st["shut"])
        if st["upper"]:
            for x in (-BX * 0.45, BX * 0.45):
                win(a, "F", YF, x, GF + 1.4, 2.1, 2.6, st["shut"])
        else:
            win(a, "F", YF, door_x + 4.6, 2.6, 2.3, 2.7, st["shut"])
    else:
        for x in (-BX + 2.4, BX - 2.4):
            win(a, "F", YF, x, 2.6, 2.1, 2.6, st["shut"])
        zg = (GF + 1.4) if st["upper"] else EAVE + 0.6
        win(a, "F", YF, 0.0, zg, 2.0, 2.4 if st["upper"] else 1.6, st["shut"] if st["upper"] else None,
            cross=bool(st["upper"]))
    # details de quartier
    if st.get("balcony"):
        z = GF + 0.2
        a.bx("WoodLight", (-BX + 0.8, YF, z - 0.35), (BX - 0.8, YF + 1.6, z))
        a.bx("WoodLight", (-BX + 0.8, YF + 1.45, z + 1.25), (BX - 0.8, YF + 1.65, z + 1.5))
        for x in (-BX + 0.9, BX - 0.9):
            a.bx("WoodLight", (x - 0.12, YF + 1.42, z), (x + 0.12, YF + 1.66, z + 1.3))
    if st.get("canopy"):
        a.bx("Roof", (door_x - 2.2, YF, 6.9), (door_x + 2.2, YF + 1.8, 7.15))
        a.bx("Snow", (door_x - 2.2, YF + 0.05, 7.15), (door_x + 2.2, YF + 1.75, 7.45))
        for sx in (-1, 1):
            a.beam("Iron", (door_x + sx * 1.9, YF, 5.6), (door_x + sx * 1.9, YF + 1.7, 6.9), 0.12, 0.12)
    # cheminee + repere de fumee, congere de facade
    cx, cy = (BX * 0.45, YB * 0.35) if ridge == "X" else (BX * 0.35, YB * 0.45)
    if ridge == "X":
        zr = EAVE + math.tan(R(PITCH)) * (YF - abs(cy))
    else:
        zr = EAVE + math.tan(R(PITCH)) * (BX - abs(cx))
    smoke = chim(a, cx, cy, zr - 0.8, min(top + 1.2, BOX[1][2] - 0.6))
    for c, s in (((BX * 0.55, YF + 0.6, 0), (2.2, 0.9, 0.9)), ((-BX - 0.3, -1.0, 0), (1.0, 3.2, 0.9))):
        V.drift(a, c, s, sub=1)
    V.anchor(a, *BOX)
    cols = V.Cols()
    cols.add("Body", (-BX, YB, 0), (BX, YF, EAVE))
    return dict(cols=cols, markers={"Smoke_1": (smoke, None), "Door": ((door_x, YF + 2.2, 0.0), (0, 1, 0))},
                attrs={"Quarter": str(tier), "Variant": f"\"{var}\""},
                groups_doc=[f"{st['name']} (palier {tier}), silhouette {var} : "
                            + ("faîtage parallèle à la rue" if var == "A" else "pignon sur rue")
                            + f". Volets `{st['shut']}` (groupe `Shutters`, fixes). `_Glass` : fenêtres et imposte, lueur "
                            "chaude par la finition (aucune PointLight). `Smoke_1` : sortie de cheminée ; `Door` : devant la "
                            "porte."])


def house_far(a, tier, var):
    """Version lointaine : un bloc par cle, toit en prisme, neige, fenetres en aplat. Meme boite, meme pivot."""
    st = STYLE[tier]
    wide = st.get("wide", False)
    BX, YF = (9.0, 6.0) if wide else (7.5, 6.5)
    if wide and var == "B":
        BX, YF = 7.0, 7.5
    YB = -YF
    EAVE, PITCH = st["eave"], st["pitch"]
    wall = st["upper"] or st["base"]
    a.bx(wall, (-BX, YB, 0), (BX, YF, EAVE))
    ov = 1.0
    if var == "A":
        h = math.tan(R(PITCH)) * (YF + ov)
        prof = [(YB - ov, EAVE - 0.6), (YF + ov, EAVE - 0.6), (0.0, EAVE - 0.6 + h)]
        a.prism_x(wall, prof, -BX - 0.2, BX + 0.2)  # pignons pleins (couleur du mur) sous la neige
        a.prism_x("Snow", [(y, z + 0.6) for y, z in prof], -BX - ov, BX + ov)
    else:
        h = math.tan(R(PITCH)) * (BX + ov)
        prof = [(-BX - ov, EAVE - 0.6), (BX + ov, EAVE - 0.6), (0.0, EAVE - 0.6 + h)]
        a.prism_y(wall, prof, YB - 0.2, YF + 0.2)  # pignons pleins (couleur du mur) sous la neige
        a.prism_y("Snow", [(x, z + 0.6) for x, z in prof], YB - ov, YF + ov)
    door_x = -BX + 3.0 if var == "A" else 0.0
    a.bx("Timber", (door_x - 1.4, YF, 0.4), (door_x + 1.4, YF + 0.12, 6.8))
    wins = [(BX - 3.4, 2.6)] if var == "A" else [(-BX + 2.4, 2.6), (BX - 2.4, 2.6)]
    if st["upper"]:
        wins += [(-BX * 0.45, st["gf"] + 1.4), (BX * 0.45, st["gf"] + 1.4)] if var == "A" else [(0.0, st["gf"] + 1.4)]
    for x, z in wins:
        a.bx("Glass", (x - 1.1, YF, z), (x + 1.1, YF + 0.1, z + 2.6))
    V.anchor(a, *BOX)
    return dict(cols=V.Cols(), markers={}, attrs={"Quarter": str(tier), "Variant": f"\"{var}\"", "Lod": "\"Far\""},
                groups_doc=[f"Version lointaine de `MET_Village_Quarter{tier}_{var}` : mêmes boîte et pivot, aucune "
                            "collision (la maison proche garde la sienne)."])


SPECS = []
for t in (6, 7, 8, 9, 10):
    for v in ("A", "B"):
        SPECS.append(dict(name=f"MET_Village_Quarter{t}_{v}", builder=house, args=(t, v), folder="Village/Quarters",
                          budget=800, file=f"quarter_q{t}_{v.lower()}", short=f"Q{t}_{v}"))
        SPECS.append(dict(name=f"MET_Village_Quarter{t}_{v}_Far", builder=house_far, args=(t, v),
                          folder="Village/Quarters", budget=140, file=f"quarter_q{t}_{v.lower()}_far", short=f"Q{t}_{v} loin"))


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "qh_tmp", ref, res=(420, 340), samples=16)
    W_, H_ = S.save_grid(t, 4, os.path.join(mdir, "quarter_houses_sheet.png"))
    print(f"SHEET quarter_houses_sheet.png {W_}x{H_}", flush=True)
    return [f"assets/models/{CAT}/quarter_houses_sheet.png"]


def sections(models):
    rows = ["| Modèle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |", "|---|---|---|---|"]
    near = [m for m in models if not m["name"].endswith("_Far")]
    far = [m for m in models if m["name"].endswith("_Far")]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        rows.append(f"| `{m['name']}` | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / {m['budget']} | "
                    f"{len(m['rr']['parts'])} |")
    avg_near = sum(m["rr"]["triangles"] for m in near) / len(near)
    avg_far = sum(m["rr"]["triangles"] for m in far) / len(far)
    budget = ["Budget PS5 (MODELES_STATION §9 bis : village de 148 000 à 180 000 triangles au plus avec les 40 maisons) :", "",
              f"- moyenne d'une maison proche : {avg_near:.0f} triangles ; 40 maisons toutes proches : "
              f"{40 * avg_near:,.0f} triangles, soit {148000 + 40 * avg_near:,.0f} au total ;".replace(",", " "),
              f"- moyenne d'une maison lointaine : {avg_far:.0f} triangles ; avec les quartiers du bas de la vallée "
              f"(paliers 8 à 10, 24 maisons) en version lointaine : {16 * avg_near + 24 * avg_far:,.0f} triangles "
              "(conseillé : bascule à 60 m environ, à mesurer sur PS5).".replace(",", " "),
              "- une seule MeshPart par clé et par variante : les 4 maisons de même variante d'un quartier partagent le "
              "maillage (mémoire)."]
    use = ["Correspondance avec les plans (`assets/plans/station_models/plan_XX_<Id>.json`, champ `variant`) : "
           "`Q<palier>_A` → `MET_Village_Quarter<palier>_A`, `Q<palier>_B` → `MET_Village_Quarter<palier>_B` ; cran du "
           "plan = façade (porte) vers −Z Roblox au cran 0, comme toutes les maisons du village."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Budget", budget), ("Branchement", use)]


INTRO = ["Commande : Studio Director, DEC-098 point 4 (quartiers de renommée, `docs/design/MODELES_STATION.md` §9 bis ; "
         "noms de la narration retenus le 2026-12-09). Variantes de `MET_Village_HouseSleeping` (même famille : rez de "
         "pierre ou d'enduit, étage en madriers, toit enneigé, volets, cheminée), allégées pour tenir le budget PS5, avec "
         "une version lointaine pour chacune."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Bascule proche / lointaine : à coder par le Lead (distance ou `StreamingEnabled` + modèle de niveau de détail) ; "
          "la mesure du budget PS5 reste à faire (QA).",
          "Pas de glaçons ni de bois sous la neige (économie de triangles) ; les maisons du village gardent ces détails."]

models = V.run_pipeline(root, "model_quarter_houses.py", "quarter_houses", "Maisons des quartiers de renommée", SPECS,
                        render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                        finish_title="maisons des quartiers de renommée", category=CAT, fiche_prefix="import",
                        finish_prefix="finish")
print(f"QH_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
d = dict(title="Maisons des quartiers de renommée (paliers 6 à 10)", script="model_quarter_houses.py",
         blend=f"assets/blender/{CAT}/quarter_houses.blend", models=models,
         renders=[f"assets/models/{CAT}/quarter_houses_sheet.png"] if DO_RENDER else [],
         finish="finish_quarter_houses_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-quarter-houses-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
