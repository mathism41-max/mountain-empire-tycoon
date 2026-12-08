# model_embellir_village.py : modeles « Embellir » ADDITIFS du restaurant et du cafe du village (DEC-070,
# docs/design/VILLAGE_EMBELLIR.md §5 : MET_Village_Resto_Trim 1 800 triangles, MET_Village_Cafe_Trim 900 triangles).
# Proprietaire : art-blender-artist. Demande du createur (test PS5 du 2026-12-08) : batiments « cubiques », grands aplats.
# Chaque Trim se pose PAR-DESSUS le batiment fini, au meme pivot : meme repere que model_village_resto.py (boite commune
# 40 x 27 x 32) et model_village_cafe.py (28 x 24 x 22), meme `_Anchor`. Rien du batiment n'est remplace.
# 3 MeshParts visibles par modele (+ `_Anchor`) : `_WoodLight` (bois clair, texture deja envoyee), `_Snow`,
# `_Garland_Light` (Neon #FFB65C, aucune PointLight). Aucun texte, aucune marque, rien de copie.
# Usage : blender --background --factory-startup --python tools/blender/model_embellir_village.py -- <racine> [--no-render]
import bpy, sys, os, math

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import trim_kit as T

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
W = T.WOOD

# ------------------------------------------------------------------------------------------------ restaurant
# Repere et cotes de model_village_resto.py (studs) : salle 24 x 16, facade +Y a YF, toit a 38° pignon sur rue.
R_BOX = ((-20.0, -16.0, 0.0), (20.0, 16.0, 27.0))
R_BX, R_YB, R_YF, R_GF, R_EAVE, R_PITCH, R_OV = 12.0, -14.0, 2.0, 9.0, 14.0, 38.0, 1.2
R_DECK = (-18.6, 15.2, 2.0, 14.6, 0.6)


def r_roof(u):
    """Sous-face du toit du restaurant a la distance u du faitage (|x|)."""
    return R_EAVE + math.tan(R(R_PITCH)) * (R_BX - u)


def build_resto_trim(a):
    tp = math.tan(R(R_PITCH))
    eave_z = R_EAVE - tp * R_OV
    yfr = R_YF + R_OV
    # 1. deux balcons de l'etage devant les fenetres a volets (l'enseigne reste degagee au centre)
    for sg in (-1, 1):
        x0, x1 = sorted((sg * 4.15, sg * 10.85))
        y1, zr = T.balcony_f(a, x0, x1, R_YF + 0.2, 2.2, 9.6, h=2.8, brackets=(x0 + 0.35, x1 - 0.35), bracket_drop=0.4)
        T.bulbs(a, (x0 + 0.3, y1 + 0.16, zr - 0.42), (x1 - 0.3, y1 + 0.16, zr - 0.42), 7, sag=0.35)
        cx = (x0 + x1) / 2
        a.bx(W, (cx - 1.3, y1 + 0.05, zr - 1.05), (cx + 1.3, y1 + 0.8, zr - 0.3), grain=(1, 0, 0))   # jardiniere de balcon
        T.pillow(a, (cx - 1.2, y1 + 0.45, zr - 0.3), (cx + 1.2, y1 + 0.45, zr - 0.3), 0.66, 0.3)
    # 2. pignon a encorbellement : bandeau saillant a la naissance du pignon, consoles, neige
    a.bx(W, (-R_BX + 0.3, R_YF, R_EAVE - 0.05), (R_BX - 0.3, R_YF + 0.6, R_EAVE + 0.45), grain=(1, 0, 0))
    T.pillow(a, (-R_BX + 0.4, R_YF + 0.35, R_EAVE + 0.45), (R_BX - 0.4, R_YF + 0.35, R_EAVE + 0.45), 0.5, 0.22)
    for x in (-11.0, -6.6, -2.2, 2.2, 6.6, 11.0):
        T.corbel(a, x, R_YF, R_EAVE - 0.05, depth=0.55, hgt=0.75)
    # 3. rives decoupees (lambrequin) sous les rives avant du pignon
    rz = lambda x: eave_z + 0.2 + (math.tan(R(R_PITCH)) * R_BX + tp * R_OV) * (R_BX + R_OV - abs(x)) / (R_BX + R_OV) - 0.62
    for sg in (-1, 1):
        T.lace(a, (sg * 12.7, yfr - 0.08, rz(12.7)), (sg * 1.0, yfr - 0.08, rz(1.0)), 8, depth=0.7, t=0.14, board=0.42)
    # 4. abouts de chevrons sous les deux egouts lateraux
    pts = []
    for sg in (-1, 1):
        for k in range(7):
            y = R_YB - R_OV + 0.6 + k * (R_YF - R_YB + 2 * R_OV - 1.2) / 6
            u0, u1 = R_BX - 0.2, R_BX + R_OV - 0.12
            pts.append(((sg * u0, y, r_roof(u0) - 0.26), (sg * u1, y, r_roof(u1) - 0.26)))
    T.rafters(a, pts, w=0.3, h=0.45)
    # 5. fenetres : petits-bois des deux baies de la salle et de la cuisine, linteaux enneiges du rez, volets
    for x in (-6.6, 6.6):
        T.muntins(a, "F", R_YF, x, 1.8, 6.2, 4.6, xs=(-0.25, 0.25), zs=(0.27,))
    T.muntins(a, "F", -3.0, 15.3, 2.0, 4.4, 3.2, xs=(0.0,), zs=(0.5,))
    for face, plane, s, z0, w, h in (("L", -R_BX, -9.0, 2.2, 3.6, 4.0), ("L", -R_BX, -2.5, 2.2, 3.6, 4.0),
                                     ("R", R_BX, -0.5, 2.2, 3.0, 4.0), ("B", R_YB, -6.0, 2.4, 2.6, 3.4),
                                     ("B", R_YB, 4.0, 2.4, 2.6, 3.4)):
        T.lintel(a, face, plane, s, z0 + h + 0.35, w + 1.1)
    for s in (-6.0, 4.0):
        T.shutters_open(a, "B", R_YB, s, 2.4, 2.6, 3.4)
    # echarpes sur les volets ouverts existants de l'etage (cotes)
    for face, plane, s in (("L", -R_BX, -9.0), ("L", -R_BX, -2.5), ("R", R_BX, -6.0)):
        w = 2.2
        for lo, hi in ((s - w - 0.35, s - w / 2 - 0.3), (s + w / 2 + 0.3, s + w + 0.35)):
            T.batten(a, face, plane, lo, hi, 10.0, 12.8)
    # 6. jardinieres sous les fenetres de l'etage des cotes (posees sur la ceinture)
    for face, plane, s in (("L", -R_BX, -9.0), ("L", -R_BX, -2.5), ("R", R_BX, -6.0)):
        T.flower_box(a, face, plane, s, 9.6, 3.0, depth=1.05, p_snow=0.78)
    # 7. neige sur la terrasse (coins avant, au pied des garde-corps)
    x0, x1, y0, y1, zt = R_DECK
    T.drift(a, (x1 - 1.2, y1 - 1.0, zt), 1.0, 0.8, 0.45)
    T.drift(a, (x0 + 1.4, y1 - 1.0, zt), 1.1, 0.8, 0.45)
    V.anchor(a, *R_BOX)
    return dict(cols=V.Cols(), markers={}, expect=(40.0, 27.0, 32.0), attrs={"TrimOf": '"MET_Village_Resto_1"'},
                groups_doc=["Pose : même pivot que `MET_Village_Resto_1` et `_2` (boîte `_Anchor` commune 40 × 27 × 32), "
                            "par-dessus l'étape 2. Rien n'est remplacé.",
                            "`MET_Village_Resto_Trim_Garland_Light` : 14 ampoules (2 guirlandes de balcon), une seule pièce "
                            "Neon #FFB65C ; aucune PointLight.",
                            "Contenu : 2 balcons de l'étage (planches découpées, consoles, jardinières, neige), bandeau du "
                            "pignon à encorbellement sur 6 consoles, rives découpées (lambrequin, 2 × 8 dents), 14 abouts de "
                            "chevrons, petits-bois des baies (4 × 3 carreaux) et de la cuisine, 5 linteaux enneigés, volets "
                            "à écharpe à l'arrière, écharpes sur les volets de l'étage, 3 jardinières, 2 congères sur la terrasse."])


# ------------------------------------------------------------------------------------------------ cafe
C_BOX = ((-14.0, -11.0, 0.0), (14.0, 11.0, 24.0))
C_BX, C_YB, C_YF, C_GF, C_EAVE, C_PITCH, C_OV = 10.0, -9.6, 1.6, 7.6, 12.6, 38.0, 1.2
C_TABLES = ((-8.6, 6.4), (8.6, 6.4))


def c_roof(u):
    return C_EAVE + math.tan(R(C_PITCH)) * (C_BX - u)


def build_cafe_trim(a):
    tp = math.tan(R(C_PITCH))
    eave_z = C_EAVE - tp * C_OV
    yfr = C_YF + C_OV
    # 1. auvents de bois au-dessus des deux vitrines, lambrequin decoupe, consoles, neige
    for sg in (-1, 1):
        x0, x1 = sorted((sg * 2.85, sg * 8.35))
        d, zw, zf = 1.4, 7.62, 7.12
        th = math.atan2(zw - zf, d)
        L = math.hypot(d, zw - zf)
        cx, cy, cz = (x0 + x1) / 2, C_YF + d / 2, (zw + zf) / 2
        a.box(W, (x1 - x0, L, 0.2), (cx, cy, cz), rot=(-th, 0, 0), grain=(1, 0, 0))
        T.snow_slab(a, (x1 - x0 - 0.15, L - 0.1, 0.18), (cx, cy - 0.02, cz + 0.19), (-th, 0, 0))
        for x in (x0 + 0.3, x1 - 0.3):
            a.beam(W, (x, C_YF + 0.05, 6.55), (x, C_YF + d - 0.2, zf - 0.05), 0.22, 0.26)
        T.lace(a, (x0, C_YF + d + 0.02, zf - 0.08), (x1, C_YF + d + 0.02, zf - 0.08), 7, depth=0.45, t=0.12, board=0.32)
    # 2. petits-bois des deux vitrines (4 x 3 carreaux)
    for x in (-5.6, 5.6):
        T.muntins(a, "F", C_YF, x, 1.9, 5.4, 4.2, xs=(-0.25, 0.25), zs=(0.27,))
    # 3. rives decoupees du pignon et guirlande sous les rives
    top = eave_z + 0.2
    span = C_BX + C_OV
    rz = lambda x: top + (tp * C_BX + tp * C_OV) * (span - abs(x)) / span - 0.58
    for sg in (-1, 1):
        T.lace(a, (sg * 10.9, yfr - 0.1, rz(10.9)), (sg * 0.95, yfr - 0.1, rz(0.95)), 6, depth=0.6, t=0.14, board=0.4)
        T.bulbs(a, (sg * 10.6, yfr - 0.05, rz(10.6) - 1.05), (sg * 1.4, yfr - 0.05, rz(1.4) - 1.05), 6, r=0.21)
    T.finial(a, 0.0, yfr - 0.15, c_roof(0) + 0.9, h=1.1)
    # 4. abouts de chevrons sous les egouts lateraux
    pts = []
    for sg in (-1, 1):
        for k in range(5):
            y = C_YB - C_OV + 0.6 + k * (C_YF - C_YB + 2 * C_OV - 1.2) / 4
            u0, u1 = C_BX - 0.2, C_BX + C_OV - 0.12
            pts.append(((sg * u0, y, c_roof(u0) - 0.26), (sg * u1, y, c_roof(u1) - 0.26)))
    T.rafters(a, pts, w=0.3, h=0.42)
    # 5. jardinieres sous les fenetres de l'etage des cotes, echarpes des volets de l'etage en facade
    for face, plane in (("R", C_BX), ("L", -C_BX)):
        T.flower_box(a, face, plane, -3.0, 8.2, 2.9, depth=0.95, p_snow=0.62)
    for s in (-5.6, 5.6):
        w = 2.4
        for lo, hi in ((s - w - 0.35, s - w / 2 - 0.3), (s + w / 2 + 0.3, s + w + 0.35)):
            T.batten(a, "F", C_YF, lo, hi, 8.6, 11.4)
    # 6. neige sur les deux parasols (cone a 8 pans cale sur la toile) et congere a l'arriere
    for tx, ty in C_TABLES:
        a.cone(T.SNOW, 2.55, 1.08, (tx, ty, 0.6 + 7.0 + 0.75 - 2.55 * 0.348 + 0.04), seg=8, twist=R(22.5), smooth=True)
    T.drift(a, (8.2, C_YB - 0.55, 0.0), 1.6, 0.8, 0.55)
    V.anchor(a, *C_BOX)
    return dict(cols=V.Cols(), markers={}, expect=(28.0, 24.0, 22.0), attrs={"TrimOf": '"MET_Village_Cafe"'},
                groups_doc=["Pose : même pivot que `MET_Village_Cafe` (boîte `_Anchor` commune 28 × 24 × 22). Rien n'est "
                            "remplacé.",
                            "`MET_Village_Cafe_Trim_Garland_Light` : 12 ampoules sous les rives du pignon, une seule pièce "
                            "Neon #FFB65C ; aucune PointLight (la guirlande de la terrasse existe déjà).",
                            "Contenu : 2 auvents de bois au-dessus des vitrines (lambrequin découpé, consoles, neige), "
                            "petits-bois des vitrines (4 × 3 carreaux), rives découpées du pignon (2 × 6 dents) et épi de "
                            "faîtage, 10 abouts de chevrons, 2 jardinières, écharpes des volets de l'étage, neige sur les "
                            "2 parasols, congère."])


# ------------------------------------------------------------------------------------------------ rendu avant / apres
def import_ref(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=path, axis_forward="-Z", axis_up="Y")
    return [o for o in bpy.data.objects if o not in before and o.type == "MESH"]


def render(sc, built, mdir):
    resto, cafe = built[0]["objs"], built[1]["objs"]
    refs_r = import_ref(os.path.join(mdir, "resto_1.fbx")) + import_ref(os.path.join(mdir, "resto_2.fbx"))
    refs_c = import_ref(os.path.join(mdir, "cafe.fbx"))
    V.apply_preview_materials(root, resto + cafe + refs_r + refs_c)
    for o in resto + cafe + refs_r + refs_c:
        if o.name.endswith("_Anchor"):
            o.hide_render = True
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    people = V.person(extra, 0.0, 17.0)
    out = []
    for tag, show, trim, mn, mx, views in (
            ("resto", refs_r, resto, (-20, -16, 0), (20, 16, 26),
             [("avant", (0.55, 1.0, 0.42), False), ("apres", (0.55, 1.0, 0.42), True), ("cote", (-1.0, 0.45, 0.4), True)]),
            ("cafe", refs_c, cafe, (-14, -11, 0), (14, 11, 23),
             [("avant", (0.55, 1.0, 0.4), False), ("apres", (0.55, 1.0, 0.4), True), ("cote", (-1.0, 0.5, 0.42), True)])):
        for o in refs_r + refs_c + resto + cafe:
            o.hide_render = True
        for o in show:
            o.hide_render = o.name.endswith("_Anchor")
        for p in people:
            p.location = (0, 0, 0) if tag == "resto" else (0.0, -5.0 * K.STUD, 0)
        paths = []
        for v, d, with_trim in views:
            for o in trim:
                o.hide_render = (not with_trim) or o.name.endswith("_Anchor")
            paths += V.render_views(root, sc, mn, mx, [(v, d, 40)], os.path.join(mdir, f"{tag}_trim_tmp"), res=(820, 640),
                                    zoom=1.3)
        V.composite_row(paths, os.path.join(mdir, f"{tag}_trim_sheet.png"))
        out.append(f"assets/models/village/{tag}_trim_sheet.png")
    for o in refs_r + refs_c + people:
        bpy.data.objects.remove(o, do_unlink=True)
    return out


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE_EMBELLIR.md` §5 (DEC-070) : `MET_Village_Resto_Trim` (1 800 triangles) et "
           "`MET_Village_Cafe_Trim` (900 triangles), modèles **additifs** posés par-dessus le bâtiment fini, même origine "
           "et même `_Anchor`. Demande du créateur après le test PS5 du 2026-12-08 : bâtiments « cubiques », grands aplats, "
           "vitres orange pleines.", "",
           "Règles tenues : au plus 3 MeshParts visibles par modèle (`_WoodLight`, `_Snow`, `_Garland_Light`) + `_Anchor` "
           "invisible ; lumières en Neon #FFB65C, **aucune PointLight** ; neige = maillage blanc sur les rebords ; aucun texte. "
           "Pour casser l'aspect cubique : éléments saillants de plus d'un stud (balcons 2,2, auvents 1,4, bandeau et "
           "consoles, jardinières), ligne de toit rompue (rives découpées, épi, abouts de chevrons), deux plans de profondeur "
           "par façade (petits-bois devant les vitres, linteaux, volets).", "",
           "Planches : `resto_trim_sheet.png` et `cafe_trim_sheet.png` = **avant** (bâtiment actuel seul) / **après** (avec "
           "le Trim) sous le même angle, puis un 3/4 de côté. Rendu Blender (EEVEE), pas une capture Studio."],
    sections=[("Pose par le code (pour le Lead)", [
        "- À l'achat de `TrimResto` / `TrimShops` (le café est dans la famille des boutiques, §2) : cloner le Trim et "
        "`PivotTo` le **même CFrame** que le modèle du bâtiment (le restaurant : celui de `MET_Village_Resto_1`, l'étape 2 "
        "partage la boîte). Apparition 0,4 s (`AppearSeconds`), comme les étapes.",
        "- La guirlande est **une seule pièce** Neon : « allumée de bas en haut » n'est pas possible sur une pièce unique "
        "(limite de 3 MeshParts). Proposition : l'allumer d'un coup après la sortie des détails ; si l'effet « de bas en "
        "haut » est voulu, il faut 2 pièces de lumière (4 MeshParts au lieu de 3) : à arbitrer par le Studio Director.",
        "- Vitres éteintes / allumées : gérées par le code sur les `_Glass` du bâtiment ; le Trim n'a aucune vitre (les "
        "petits-bois en bois clair sont devant les vitres existantes et restent visibles allumées comme éteintes)."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Bois clair texturé (`rough_wood`, déjà envoyé) ; neige et ampoules en couleurs plates ; occlusion non cuite.",
            "Le restaurant a été modélisé avec sa terrasse (étape 2) : le Trim suppose les deux étapes posées (c'est le cas "
            "quand la plaque s'ouvre, après `Resto2`)."])


V.run_pipeline(root, "model_embellir_village.py", "embellir", "Embellir du village : restaurant et café (`MET_Village_Resto_Trim`, "
               "`MET_Village_Cafe_Trim`)",
               [dict(name="MET_Village_Resto_Trim", builder=build_resto_trim, folder="Village", budget=1800, file="resto_trim"),
                dict(name="MET_Village_Cafe_Trim", builder=build_cafe_trim, folder="Village", budget=900, file="cafe_trim")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="Embellir du restaurant et du café")
