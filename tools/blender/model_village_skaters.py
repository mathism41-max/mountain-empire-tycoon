# model_village_skaters.py : patineurs enfants de la patinoire du village (3 variantes, <= 600 triangles chacun).
# Proprietaire : art-blender-artist. Demande du Studio Director (2026-12-08, photo du test PS5 du createur) : remplacer
# les silhouettes de 2 pieces (buste + boule) que VillageDetailsController.figure cree pour chaque repere `Skate_<n>`
# par des enfants simples mais lisibles : bonnet a pompon, echarpe qui flotte, veste, moufles, patins a lames.
#  - A `MET_Char_SkaterKid_A` : glisse en poussee (jambe droite tendue en arriere), veste bleue, bonnet rouge ;
#  - B `MET_Char_SkaterKid_B` : equilibre, bras ecartes, genoux flechis, veste rouge, bonnet creme ;
#  - C `MET_Char_SkaterKid_C` : plus petit, penche en avant, mains dans le dos, veste jaune, bonnet bleu.
# Contrat du code actuel (src/client/Controllers/VillageDetailsController.luau, VillageArtRules.OrbitPose) : le modele est
# deplace par PivotTo sur son cercle, regard (LookVector) le long de la tangente. Donc : pivot = sous les lames, entre
# les pieds (Y = 0 sur la glace), avant du patineur vers -Z Roblox (+Y Blender). Statiques : aucun os, aucune animation.
# Pas de collision (pieces locales du client). Aucun texte, aucune marque.
# Usage : blender --background --factory-startup --python tools/blender/model_village_skaters.py -- <racine> [--no-render]
import bpy, sys, os, math
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv


def limb(a, key, p0, p1, r0, r1=None, seg=6, ext=0.08):
    """Tronc de cone de p0 a p1 (rallonge de ext aux deux bouts pour fermer les articulations)."""
    p0, p1 = Vector(p0), Vector(p1)
    d = (p1 - p0).normalized()
    p0, p1 = p0 - d * ext, p1 + d * ext
    rot = Vector((0, 0, 1)).rotation_difference(d).to_euler()
    a.cyl(key, r0, (p1 - p0).length, tuple(p0), rot=tuple(rot), seg=seg, r2=r1 if r1 else r0, smooth=True)


def skate(a, foot, pitch=0.0):
    """Chaussure de patin (Gear) et lame d'acier ; foot = centre du dessous de la lame. pitch : pointe vers le bas (rad)."""
    m = Matrix.Translation(Vector(foot)) @ Matrix.Rotation(-pitch, 4, "X")
    a.box("Gear", (0.42, 0.92, 0.6), tuple(m @ Vector((0, 0.08, 0.44))), rot=(-pitch, 0, 0))
    a.box("Steel", (0.07, 1.22, 0.14), tuple(m @ Vector((0, 0.05, 0.07))), rot=(-pitch, 0, 0))


def build_kid(a, v):
    jacket, beanie = {"A": ("Jacket", "Beanie"), "B": ("Fabric", "FabricCream"), "C": ("Yellow", "FabricBlue")}[v]
    lean = R({"A": 18, "B": 9, "C": 34}[v])
    d = Vector((0, math.sin(lean), math.cos(lean)))     # axe du buste (vers le haut, penche vers l'avant +Y)
    n = Vector((0, math.cos(lean), -math.sin(lean)))    # avant du buste
    hip_z = {"A": 1.75, "B": 1.62, "C": 1.5}[v]
    hc = Vector((0, 0.0, hip_z))
    # jambes : (hanche, genou, cheville, pied (dessous de la lame), tangage du pied)
    if v == "A":
        legs = [((-0.27, 0.05, hip_z), (-0.3, 0.38, 1.05), (-0.3, 0.08, 0.58), (-0.3, 0.05, 0.0), 0.0),
                ((0.27, -0.02, hip_z), (0.32, -0.58, 1.18), (0.36, -1.08, 0.72), (0.36, -1.2, 0.32), R(24))]
    elif v == "B":
        legs = [((-0.27, 0.0, hip_z), (-0.32, 0.42, 0.98), (-0.33, 0.2, 0.55), (-0.33, 0.15, 0.0), 0.0),
                ((0.27, 0.0, hip_z), (0.32, 0.12, 0.98), (0.33, -0.1, 0.55), (0.33, -0.15, 0.0), 0.0)]
    else:
        legs = [((-0.25, 0.05, hip_z), (-0.28, 0.5, 0.92), (-0.28, 0.12, 0.55), (-0.28, 0.08, 0.0), 0.0),
                ((0.25, -0.05, hip_z), (0.52, -0.38, 1.02), (0.78, -0.72, 0.6), (0.85, -0.82, 0.2), R(12))]
    for hip, knee, ankle, foot, pitch in legs:
        limb(a, "Gear", hip, knee, 0.25, 0.22)
        limb(a, "Gear", knee, ankle, 0.21, 0.17)
        skate(a, foot, pitch)
    a.box("Gear", (0.8, 0.5, 0.4), tuple(hc + Vector((0, 0, 0.02))), rot=(-lean * 0.5, 0, 0))
    # buste (doudoune), epaules
    sh = hc + d * 1.05
    limb(a, jacket, hc - d * 0.12, sh, 0.53, 0.45, seg=8, ext=0.0)
    a.cyl(jacket, 0.56, 0.16, tuple(hc - d * 0.14), rot=(-lean, 0, 0), seg=8, smooth=True)          # bas de la veste
    ls, rs = sh + Vector((-0.47, 0, 0)) - d * 0.16, sh + Vector((0.47, 0, 0)) - d * 0.16
    # bras : (epaule, coude, poignet)
    if v == "A":
        arms = [(ls, ls + Vector((-0.35, 0.38, -0.42)), ls + Vector((-0.5, 0.85, -0.6))),
                (rs, rs + Vector((0.32, -0.42, -0.4)), rs + Vector((0.45, -0.85, -0.5)))]
    elif v == "B":
        arms = [(ls, ls + Vector((-0.62, 0.06, -0.08)), ls + Vector((-1.18, 0.14, 0.05))),
                (rs, rs + Vector((0.62, 0.06, -0.08)), rs + Vector((1.18, 0.14, 0.05)))]
    else:
        lb = hc + d * 0.5 - n * 0.5
        arms = [(ls, ls - n * 0.42 - d * 0.35 + Vector((-0.08, 0, 0)), lb + Vector((-0.12, 0, 0))),
                (rs, rs - n * 0.42 - d * 0.35 + Vector((0.08, 0, 0)), lb + Vector((0.12, 0, 0)))]
    for s, e, w in arms:
        limb(a, jacket, s, e, 0.18, 0.16)
        limb(a, jacket, e, w, 0.16, 0.14)
        a.box(beanie, (0.26, 0.26, 0.3), tuple(Vector(w) + (Vector(w) - Vector(e)).normalized() * 0.14))   # moufle
    # echarpe : col et pan qui flotte vers l'arriere
    nk = sh + d * 0.1
    a.cyl(beanie, 0.33, 0.24, tuple(nk), rot=(-lean, 0, 0), seg=8, caps=False, smooth=True)
    tail = nk - n * 0.34 + d * 0.05
    a.box(beanie, (0.24, 0.07, 0.75), tuple(tail - n * 0.28 - d * 0.2), rot=(-lean + R(62), 0, 0))
    # tete, yeux, bonnet a revers et pompon
    hd = sh + d * 0.62
    a.uvsphere("Skin", 0.46, tuple(hd), seg=8, rings=6)
    for sx in (-1, 1):
        a.box("Gear", (0.08, 0.05, 0.13), tuple(hd + n * 0.43 + d * 0.06 + Vector((sx * 0.16, 0, 0))), rot=(-lean, 0, 0))
    a.cyl(beanie, 0.5, 0.2, tuple(hd + d * 0.04), rot=(-lean, 0, 0), seg=8, smooth=True)
    a.cyl(beanie, 0.47, 0.42, tuple(hd + d * 0.22), rot=(-lean, 0, 0), seg=8, r2=0.2, smooth=True)
    a.uvsphere(beanie, 0.17, tuple(hd + d * 0.72), seg=6, rings=4)
    scale = {"A": 0.9, "B": 0.9, "C": 0.84}[v]
    for b in a.bms.values():
        for vt in b.verts:
            vt.co = vt.co * scale
    return dict(cols=V.Cols(), markers={}, attrs={"Skater": '"' + v + '"'},
                groups_doc=[f"Variante {v} : veste `{jacket}`, bonnet, écharpe et moufles `{beanie}`, pantalon et patins "
                            "`Gear`, lames `Steel`, visage `Skin`. Pivot sous les lames (glace), avant vers −Z."])


# ------------------------------------------------------------------------------------------------ rendu
def render(sc, built, mdir):
    kids = [b["objs"] for b in built]
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    U = K.STUD
    # silhouette actuelle (VillageDetailsController.figure) : buste 1,8 x 3,2 x 1,1 et tete boule 1,3 studs
    m_old = V.simple_mat("M_OldFigure", "2F6FD6", 0.5)
    m_skin = V.simple_mat("M_OldSkin", "E1BEA0", 0.5)
    old = [V.ghost_box(extra, "Old_Body", (-6.9, -0.55, 0), (-5.1, 0.55, 3.2), m_old)]
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.65 * U, location=(-6.0 * U, 0, 3.85 * U), segments=16, ring_count=8)
    head = bpy.context.active_object
    head.data.materials.append(m_skin)
    old.append(head)
    for i, objs in enumerate(kids):
        for o in objs:
            o.location = ((-2.2 + i * 3.4) * U, 0, 0)
    ice = V.simple_mat("M_Ice", "B4D7EC", 0.15)
    V.ghost_box(extra, "IcePad", (-9, -4, -0.05), (9, 4, 0.0), ice)
    paths = V.render_views(root, sc, (-8, -2.5, 0), (8, 2.5, 4.5), [("face", (0.3, 1.0, 0.3), 50), ("dos", (-0.45, -1.0, 0.35), 50)],
                           os.path.join(mdir, "skaters_tmp"), res=(1000, 560), zoom=2.1)
    V.composite_row(paths, os.path.join(mdir, "skaters_sheet.png"))
    for objs in kids:
        for o in objs:
            o.location = (0, 0, 0)
    for o in list(extra.objects) + [head]:
        bpy.data.objects.remove(o, do_unlink=True)
    return ["assets/models/characters/skaters_sheet.png"]


FICHE = dict(
    intro=["Demande du Studio Director (2026-12-08, photo du test PS5 du créateur : « des enfants qui patinent » = "
           "silhouettes de 2 pièces) : 3 patineurs enfants simples mais lisibles, ≤ 600 triangles chacun.", "",
           "Lecture du code actuel : `VillageDetailsController.updateFigures` crée un patineur par repère `Skate_<n>` de la "
           "patinoire (au plus `Village.Details.MaxSkaters` = 6), avec `figure()` (buste + boule, couleur de "
           "`Details.Colors`) ; `stepSkaters` le déplace chaque image par `PivotTo(VillageArtRules.OrbitPose(...))` "
           "(cercle autour de `Center`, 9 studs/s, regard le long de la tangente). Créés à moins de 300 studs de la caméra, "
           "retirés au-delà. Les modèles ci-dessous respectent ce contrat (pivot aux pieds, avant −Z) : ils remplacent "
           "`figure()` sans rien changer d'autre.", "",
           "Planche `skaters_sheet.png` : à gauche la silhouette actuelle (même échelle), puis A, B, C ; vue de face 3/4 et "
           "de dos 3/4. Rendu Blender, pas une capture Studio."],
    sections=[("Pour le Lead : branchement", [
        "- Dans `updateFigures`, pour le patineur k : cloner `MET_Assets.Characters.MET_Char_SkaterKid_<A|B|C>` "
        "(k = 1 → A, 2 → B, 3 → C, puis on recommence), le préfixer `Detail_`, `PivotTo(start)` ; le reste ne change pas "
        "(`stepSkaters` fait `item.model:PivotTo(...)`). Repli : `figure()` si le modèle est absent de `MET_Assets`.",
        "- Toutes les MeshParts : `Anchored`, `CanCollide`, `CanQuery`, `CanTouch` = false, `CastShadow` = false (6 "
        "patineurs en mouvement : ombres inutiles) ; le script de finition le fait pour les collisions et l'ancrage.",
        "- Couleurs : fixes par variante (clés de palette). Pour varier davantage, le code peut recolorer la MeshPart dont "
        "le nom finit par la clé de veste (`_Jacket`, `_Fabric`, `_Yellow`) avec `Details.Colors`.",
        "- Mouvement : modèles statiques (aucun os). Un léger balancement (rotation de ± 4° autour de l'avant, période "
        "~1,2 s) dans `stepSkaters` rendrait la poussée plus vivante : facultatif, côté code.",
        "- Coût : 6 patineurs × 5 MeshParts = 30 instances locales au plus (contre 12 Parts aujourd'hui), ~3 000 "
        "triangles, seulement à moins de 300 studs de la caméra."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates (tissus, peau, acier), pas de texture ; visage réduit à deux yeux.",
            "Poses figées : la glisse vient du déplacement du code."])


V.run_pipeline(root, "model_village_skaters.py", "skaters", "Patineurs enfants de la patinoire (`MET_Char_SkaterKid_A`, `_B`, `_C`)",
               [dict(name=f"MET_Char_SkaterKid_{v}", builder=build_kid, folder="Characters", budget=600,
                     file=f"skater_kid_{v.lower()}", args=(v,)) for v in "ABC"],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="patineurs enfants",
               category="characters", fiche_prefix="import-characters", finish_prefix="finish_characters")
