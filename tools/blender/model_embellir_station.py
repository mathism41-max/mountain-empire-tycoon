# model_embellir_station.py : modeles « Embellir » ADDITIFS de deux batiments de la STATION (pas du village) :
#  - guichet d'Emile, niveaux 2 a 4 (DEC-068) : greybox du serveur `CounterService.levelPieces` (cabane 3,4 x 2,6 m,
#    toit a 20°, StudsPerMeter 2,5), aucun modele de l'Art importe -> `MET_Building_Counter_Trim` ;
#  - buvette d'Emile, version 3 (`MET_Building_Cafe_L2`, Config/Buildings Cafe.lookAssets[3], 23,93 x 15,85 x 15,94
#    studs) -> `MET_Building_Cafe_L2_Trim`.
# Proprietaire : art-blender-artist. Demande du createur (test PS5 du 2026-12-08) : batiments « cubiques ».
# Memes regles que les Trim du village (VILLAGE_EMBELLIR §5) : additif, meme pivot, 3 MeshParts visibles (`_WoodLight`,
# `_Snow`, `_Garland_Light` Neon #FFB65C, aucune PointLight) + `_Anchor`, aucun texte, rien de copie.
# Usage : blender --background --factory-startup --python tools/blender/model_embellir_station.py -- <racine> [--no-render]
import bpy, sys, os, math
from mathutils import Vector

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
MDIR = os.path.join(root, "assets", "models", "buildings")

# ------------------------------------------------------------------------------------------------ guichet (greybox)
# CounterService.levelPieces, converti en studs (x 2,5) et dans le repere Blender (y = -Z Roblox : la file est devant,
# cote +Y). Pivot = pied du bureau (`ground` du spot Counter), axes du monde, comme les pieces du greybox.
SPM = 2.5
TAN20 = math.tan(R(20))
G_WX, G_WO, G_YF, G_YBK, G_WT = 4.0, 4.25, 1.25, -5.25, 5.75   # mur (axe, face ext.), bout avant, dos, haut des murs
G_RIDGE_Y = -1.875
G_BOX = ((-6.5, -7.0, 0.0), (6.5, 7.0, 9.0))


def g_front(y):
    """Axe du pan avant (studs) : de y 2,125 (egout) a -1,875 (faitage)."""
    return 6.525 + (0.125 - y) * TAN20


def g_back(y):
    return 6.525 + (y + 3.875) * TAN20


def g_center(y):
    return g_front(y) if y >= G_RIDGE_Y else g_back(y)


def build_counter_trim(a):
    off = 0.16   # demi-epaisseur verticale de la dalle de toit
    # 1. pignons fermes (les cotes du greybox sont ouverts sous le toit) : bardage et couvre-joints
    for sg in (-1, 1):
        prof = [(G_YBK, G_WT), (G_YF, G_WT), (G_YF, g_front(G_YF) - off), (G_RIDGE_Y, g_center(G_RIDGE_Y) - off),
                (G_YBK, g_back(G_YBK) - off)]
        a.prism_x(W, prof, sg * 3.82, sg * 4.18)
        for y in (-4.3, -3.1, G_RIDGE_Y, -0.65, 0.55):
            top = g_center(y) - off - 0.05
            a.bx(W, (sg * G_WO if sg > 0 else -G_WO - 0.12, y - 0.13, G_WT - 0.2),
                 (G_WO + 0.12 if sg > 0 else -G_WO, y + 0.13, top), grain=(0, 0, 1))
    # 2. planches de rive sur les 4 rampants, lambrequin sous les rampants avant, epis de faitage
    for sg in (-1, 1):
        x = sg * 5.0
        a.beam(W, (x, 2.2, g_front(2.2)), (x, G_RIDGE_Y, g_center(G_RIDGE_Y) + 0.05), 0.16, 0.55)
        a.beam(W, (x, -5.95, g_back(-5.95)), (x, G_RIDGE_Y, g_center(G_RIDGE_Y) + 0.05), 0.16, 0.55)
        T.lace(a, (x, 2.05, g_front(2.05) - 0.42), (x, -1.6, g_front(-1.6) - 0.42), 4, depth=0.42, t=0.12, board=0.3)
        T.bulbs(a, (x + sg * 0.02, 1.9, g_front(1.9) - 1.25), (x + sg * 0.02, -1.5, g_front(-1.5) - 1.25), 5, r=0.18)
        T.finial(a, x, G_RIDGE_Y, g_center(G_RIDGE_Y) + 0.15, h=0.6, tip=0.7)
    # 3. poteaux d'angle de l'ouverture de service et aisseliers sous le linteau
    for sg in (-1, 1):
        a.bx(W, (sg * 4.2 - 0.25, 0.95, 0.0), (sg * 4.2 + 0.25, 1.55, G_WT + 0.15), grain=(0, 0, 1))
        a.beam(W, (sg * 3.85, 1.3, 3.95), (sg * 2.85, 1.3, 4.85), 0.26, 0.3)
    # 4. cotes : faux jour a volets fermes (encadrement, echarpes), jardiniere enneigee sous l'appui
    for face, plane in (("R", G_WO), ("L", -G_WO)):
        s, z0, w, h = -2.0, 2.3, 2.0, 2.0
        V.fbox(a, W, face, plane, s - w / 2 - 0.3, s + w / 2 + 0.3, 0.0, 0.14, z0 + h, z0 + h + 0.32)
        for s0, s1 in ((s - w / 2 - 0.3, s - w / 2), (s + w / 2, s + w / 2 + 0.3)):
            V.fbox(a, W, face, plane, s0, s1, 0.0, 0.14, z0, z0 + h, grain="z")
        T.shutters_closed(a, face, plane, s, z0, w, h)
        T.flower_box(a, face, plane, s, z0 - 0.05, w + 0.7, depth=0.75, hgt=0.5, p_snow=0.45)
        T.pillow(a, V.wp(face, plane, s - w / 2 - 0.2, 0.1, z0 + h + 0.32), V.wp(face, plane, s + w / 2 + 0.2, 0.1, z0 + h + 0.32),
                 0.3, 0.18)
    # 5. glacons sous l'egout arriere, congeres aux angles arriere
    T.icicles(a, (-4.4, -5.85, g_back(-5.85) - 0.2), (4.4, -5.85, g_back(-5.85) - 0.2), 6, hmax=0.9, seed=1.3)
    T.drift(a, (-4.6, -5.2, 0.0), 1.0, 0.9, 0.45)
    V.anchor(a, *G_BOX)
    return dict(cols=V.Cols(), markers={}, expect=(13.0, 9.0, 14.0), attrs={"TrimOf": '"Counter"'},
                groups_doc=["Pose : **pas de modèle de l'Art sous ce Trim** : il habille le greybox des niveaux 2 à 4 de "
                            "`CounterService` (mêmes murs, même toit aux trois niveaux). Pivot = point `ground` du spot "
                            "`Counter` (pied du bureau), **axes du monde** comme les pièces du greybox (aucune rotation), file "
                            "côté −Z. Boîte `_Anchor` symétrique 13 × 9 × 14 : le pivot posé par `FinishImport` (centre en "
                            "X/Z, bas en Y) tombe sur l'origine.",
                            "`MET_Building_Counter_Trim_Garland_Light` : 10 ampoules sous les rampants avant, une pièce Neon "
                            "#FFB65C, aucune PointLight.",
                            "Contenu : pignons fermés en bardage à couvre-joints (le greybox est ouvert sous le toit), "
                            "planches de rive sur les 4 rampants, lambrequin et épis de faîtage, poteaux d'angle et "
                            "aisseliers de l'ouverture, faux jours à volets fermés et jardinières sur les 2 côtés, glaçons, "
                            "congères. Rien devant l'ouverture (file, auvent et lampes des niveaux 3-4 dégagés)."])


# ------------------------------------------------------------------------------------------------ buvette (Cafe_L2)
# Cotes de assets_p1.cafe_l2 (metres) converties en studs. Facade +Y, toit a 33° faitage selon X, lucarne-pignon.
M = 1 / K.STUD
B_HW = 3.1 * M                     # demi-largeur des murs (11,07)
B_YF, B_YB = 0.5 * M, -1.9 * M     # facade (1,79) et dos (-6,79)
B_CY = -0.7 * M
B_WT = 2.9 * M                     # haut des murs (10,36)
B_TAN = math.tan(R(33))
B_RX = 3.35 * M                    # bout du toit (11,96)
B_EY = 0.75 * M                    # egout avant (2,68)


def b_under(y):
    """Sous-face du toit principal (studs) au point y."""
    return B_WT + B_TAN * (1.2 * M - abs(y - B_CY))


def build_cafe_l2_trim(a, box):
    # 1. petits-bois des deux baies (4 x 2 carreaux de plus) et linteaux enneiges
    for x in (-1.85 * M, 1.85 * M):
        T.muntins(a, "F", B_YF, x, 1.0 * M, 1.8 * M, 1.3 * M, xs=(-0.25, 0.25), zs=(0.5,), p0=0.2, p1=0.36)
        T.lintel(a, "F", B_YF, x, 2.38 * M + 0.05, 1.8 * M + 0.5, depth=0.45, hgt=0.42)
    # 2. jardinieres sous les baies (sur consoles) et sous les fenetres des cotes
    for x in (-1.85 * M, 1.85 * M):
        T.flower_box(a, "F", B_YF, x, 0.93 * M, 1.8 * M - 0.4, depth=0.9, hgt=0.7, p_snow=0.5)
        for dx in (-1.9, 1.9):
            a.beam(W, (x + dx, B_YF + 0.05, 0.93 * M - 1.4), (x + dx, B_YF + 0.75, 0.93 * M - 0.66), 0.2, 0.24)
    for face, plane in (("R", B_HW), ("L", -B_HW)):
        T.flower_box(a, face, plane, B_CY, 1.08 * M, 0.8 * M + 0.6, depth=0.8, hgt=0.6, p_snow=0.45)
    # 3. rives decoupees des rampants avant du toit principal (pignons lateraux)
    for sg in (-1, 1):
        x = sg * (B_RX + 0.1)
        y0, y1 = B_EY - 0.1, B_CY + 0.4
        T.lace(a, (x, y0, b_under(y0) + 0.05), (x, y1, b_under(y1) + 0.05), 5, depth=0.5, t=0.14, board=0.4)
    # 4. lucarne-pignon : poincon, ecuries en diagonale, rives decoupees et guirlande, epi
    dy = 0.79 * M + 0.12                       # devant du pignon de la lucarne (2,94)
    d_wt, d_tan, d_hw = 3.0 * M, math.tan(R(35)), 0.95 * M
    d_ridge = d_wt + d_tan * d_hw
    a.bx(W, (-0.16, dy - 0.05, d_wt + 0.05), (0.16, dy + 0.12, d_ridge - 0.35), grain=(0, 0, 1))
    for sg in (-1, 1):
        a.beam(W, (sg * 0.2, dy + 0.03, d_wt + 0.9), (sg * (d_hw - 0.8), dy + 0.03, d_wt + 0.15), 0.15, 0.22)
        p_low = (sg * (d_hw + 0.45), dy + 0.55, d_wt - d_tan * 0.45 - 0.3)
        p_top = (sg * 0.35, dy + 0.55, d_wt + d_tan * (d_hw - 0.35) - 0.3)
        T.lace(a, p_low, p_top, 3, depth=0.4, t=0.12, board=0.32)
        T.bulbs(a, (p_low[0] * 0.95, dy + 0.6, p_low[2] - 0.75), (p_top[0] + sg * 0.3, dy + 0.6, p_top[2] - 0.7), 4, r=0.18)
    T.finial(a, 0.0, dy + 0.5, d_ridge + 0.3, h=0.95)
    # 5. abouts de chevrons sous l'egout avant (hors lucarne)
    pts = []
    for x in (-10.4, -8.3, -6.2, -4.3, 4.3, 6.2, 8.3, 10.4):
        y0, y1 = B_YF - 0.15, B_EY - 0.1
        pts.append(((x, y0, b_under(y0) - 0.25), (x, y1, b_under(y1) - 0.25)))
    T.rafters(a, pts, w=0.3, h=0.4)
    T.icicles(a, (-10.8, B_EY - 0.05, b_under(B_EY) - 0.15), (-4.0, B_EY - 0.05, b_under(B_EY) - 0.15), 4, hmax=0.8)
    T.icicles(a, (4.0, B_EY - 0.05, b_under(B_EY) - 0.15), (10.8, B_EY - 0.05, b_under(B_EY) - 0.15), 4, hmax=0.8, seed=2.0)
    # 6. lanternes sur poteaux aux coins avant de la terrasse
    for sg in (-1, 1):
        x, y = sg * 3.05 * M, 2.08 * M
        a.bx(W, (x - 0.2, y - 0.2, 0.0), (x + 0.2, y + 0.2, 6.3), grain=(0, 0, 1))
        T.bulb(a, (x, y, 6.75), r=0.38)
        a.cone(W, 0.5, 0.45, (x, y, 7.1), seg=4, twist=R(45), smooth=False)
    # 7. chapeau de cheminee, neige au pied de la terrasse
    T.chimney_hat(a, -2.0 * M, -1.2 * M, 4.44 * M, 0.55 * M)
    T.drift(a, (-9.4, 7.0, 0.0), 1.1, 0.7, 0.4)
    V.anchor(a, *box)
    return dict(cols=V.Cols([dict(name=f"LanternPost{'R' if sg > 0 else 'L'}", c=Vector((sg * 3.05 * M, 2.08 * M, 3.15)),
                                  size=Vector((0.4, 0.4, 6.3)), rotz=0.0, rotx=0.0) for sg in (-1, 1)]),
                markers={}, attrs={"TrimOf": '"MET_Building_Cafe_L2"'},
                groups_doc=["Pose : même pivot que `MET_Building_Cafe_L2` (buvette version 3) : boîte `_Anchor` = boîte "
                            "englobante mesurée du FBX `cafe_l2.fbx` (X et profondeur), donc même centre ; le Trim reste "
                            "dedans. Ne va PAS sur `MET_Building_Cafe_L1` (version 2, autre forme).",
                            "`MET_Building_Cafe_L2_Trim_Garland_Light` : 8 ampoules de la lucarne + 2 lanternes de terrasse, "
                            "une pièce Neon #FFB65C, aucune PointLight.",
                            "Contenu : petits-bois des 2 baies (4 × 2 carreaux), linteaux enneigés, 4 jardinières (2 sur "
                            "consoles), rives découpées des rampants avant, lucarne habillée (poinçon, écharpes, lambrequin, "
                            "guirlande, épi), 8 abouts de chevrons, glaçons, 2 lanternes sur poteaux, chapeau de cheminée, "
                            "congères."])


# ------------------------------------------------------------------------------------------------ references de rendu
def import_ref(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=path, axis_forward="-Z", axis_up="Y")
    return [o for o in bpy.data.objects if o not in before and o.type == "MESH"]


def cafe_l2_box():
    """Boite englobante du FBX de la buvette (studs Blender), mesuree avant la construction."""
    K.reset_scene()
    objs = import_ref(os.path.join(MDIR, "cafe_l2.fbx"))
    mn, mx = K.world_bbox(objs)
    mn, mx = mn / K.STUD, mx / K.STUD
    return (round(mn.x, 3), round(mn.y, 3), 0.0), (round(mx.x, 3), round(mx.y, 3), round(mx.z, 3))


CAFE_BOX = cafe_l2_box()
print(f"CAFE_L2_BOX {CAFE_BOX}", flush=True)

TRIM_C = {"WoodWall": "8A5A34", "WoodRoof": "6B4528", "Plaster": "EDE3CF", "Slate": "3B3F46", "Red": "C8282E",
          "Stone": "8C8C88", "Snow": "F4F7FB", "Glass": "9CC4E4", "Lamp": "FFB65C", "Board": "EDE3CF", "Desk": "966946",
          "Mat": "466EA0"}


def counter_greybox(coll, level):
    """Pieces du greybox du guichet (CounterService.levelPieces + bureau), rendu seulement."""
    st = level >= 4
    wall, roof = ("Plaster", "Slate") if st else ("WoodWall", "WoodRoof")
    P = [("Desk", (0, 0, 0), (3, 1.1, 1), "Desk", 0, 0),
         ("WallL", (-1.6, 0, 0.8), (0.2, 2.3, 2.6), wall, 0, 0), ("WallR", (1.6, 0, 0.8), (0.2, 2.3, 2.6), wall, 0, 0),
         ("WallBack", (0, 0, 2), (3.4, 2.3, 0.2), wall, 0, 0), ("Header", (0, 1.9, -0.5), (3.4, 0.4, 0.25), wall, 0, 0),
         ("RoofFront", (0, 2.55, -0.05), (3.9, 0.12, 1.7), roof, -20, 0), ("RoofBack", (0, 2.55, 1.55), (3.9, 0.12, 1.7), roof, 20, 0),
         ("SnowFront", (0, 2.65, -0.05), (3.95, 0.1, 1.72), "Snow", -20, 0),
         ("SnowBack", (0, 2.65, 1.55), (3.95, 0.1, 1.72), "Snow", 20, 0)]
    if level >= 3:
        P += [("Plinth", (0, -0.3, 0.8), (3.7, 1 if st else 0.5, 2.9), "Stone", 0, 0),
              ("Awning", (0, 2.15, -1.25), (3.8, 0.1, 1.3), "Red", -12, 0),
              ("Sign", (0, 2, -0.66), (2.2, 0.34, 0.08), "Red" if st else "Board", 0, 0),
              ("LampL", (-1.3, 1.75, -0.7), (0.2, 0.3, 0.2), "Lamp", 0, 0), ("LampR", (1.3, 1.75, -0.7), (0.2, 0.3, 0.2), "Lamp", 0, 0)]
    if st:
        P += [("TrimRed", (0, 2.2, -0.88), (3.95, 0.14, 0.1), "Red", -20, 0),
              ("Glass", (0, 1.1, -0.46), (2.9, 0.8, 0.04), "Glass", 0, 0.65)]
    out = []
    mats = {}
    for name, at, size, col, tilt, tr in P:
        if col not in mats:
            mats[col] = V.simple_mat(f"M_grey_{col}", TRIM_C[col], 0.8, emit=2.0 if col == "Lamp" else 0.0,
                                     alpha=0.4 if col == "Glass" else 1.0)
        c = Vector((at[0], -at[2], at[1] + size[1] / 2)) * SPM * K.STUD
        dims = Vector((size[0], size[2], size[1])) * SPM * K.STUD
        me = bpy.data.meshes.new(f"Grey_{name}")
        import bmesh
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(mats[col])
        ob = bpy.data.objects.new(f"Grey{level}_{name}", me)
        ob.scale = dims
        ob.rotation_euler = (R(tilt), 0, 0)
        ob.location = c
        coll.objects.link(ob)
        out.append(ob)
    return out


def render(sc, built, mdir):
    ctr, caf = built[0]["objs"], built[1]["objs"]
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    g2, g4 = counter_greybox(extra, 2), counter_greybox(extra, 4)
    refs = import_ref(os.path.join(MDIR, "cafe_l2.fbx"))
    V.apply_preview_materials(root, ctr + caf + refs)
    people = V.person(extra, 2.5, 9.0)
    allo = ctr + caf + refs + g2 + g4
    out = []

    def show(objs):
        for o in allo:
            o.hide_render = True
        for o in objs:
            o.hide_render = o.name.endswith("_Anchor")

    paths = []
    for v, objs in (("avant", g2), ("apres", g2 + ctr), ("niv4", g4 + ctr)):
        show(objs)
        paths += V.render_views(root, sc, (-6.5, -7, 0), (6.5, 7, 9), [(v, (0.75, 1.0, 0.45), 40)],
                                os.path.join(mdir, "counter_trim_tmp"), res=(760, 640), zoom=1.15)
    V.composite_row(paths, os.path.join(mdir, "counter_trim_sheet.png"))
    out.append("assets/models/buildings/counter_trim_sheet.png")
    for p in people:
        p.location = (0, 3.0 * K.STUD, 0)
    paths = []
    for v, objs, d in (("avant", refs, (0.55, 1.0, 0.42)), ("apres", refs + caf, (0.55, 1.0, 0.42)),
                       ("cote", refs + caf, (-1.0, 0.55, 0.45))):
        show(objs)
        paths += V.render_views(root, sc, CAFE_BOX[0], CAFE_BOX[1], [(v, d, 40)], os.path.join(mdir, "cafe_l2_trim_tmp"),
                                res=(820, 640), zoom=1.3)
    V.composite_row(paths, os.path.join(mdir, "cafe_l2_trim_sheet.png"))
    out.append("assets/models/buildings/cafe_l2_trim_sheet.png")
    for o in refs + g2 + g4 + people:
        bpy.data.objects.remove(o, do_unlink=True)
    return out


FICHE = dict(
    intro=["Demande du Studio Director (2026-12-08, photos du test PS5 du créateur) : habiller deux bâtiments **de la "
           "station** jugés « cubiques », avec la méthode des Trim du village (`docs/design/VILLAGE_EMBELLIR.md` §5, "
           "DEC-070) : modèles **additifs**, même pivot, 3 MeshParts visibles (`_WoodLight`, `_Snow`, `_Garland_Light`) + "
           "`_Anchor`, lumières Neon #FFB65C sans PointLight, aucun texte.", "",
           "Modèles trouvés : **guichet d'Émile** = greybox du serveur (`src/server/Services/CounterService.luau`, "
           "`levelPieces`, niveaux 2 à 4 de DEC-068 ; le kit `MET_Building_TicketBooth_A` n'est pas importé) ; **buvette "
           "niv. 2** de la photo = `MET_Building_Cafe_L2` (`Config/Buildings` Cafe `lookAssets[3]`, emprise 24 × 16 : "
           "lucarne-pignon, terrasse, guirlande).", "",
           "Budgets proposés (hors spec §5, à valider par le Studio Director) : **guichet 800**, **buvette 900** triangles.",
           "", "Planches : `counter_trim_sheet.png` = niv. 2 **avant** / niv. 2 **après** / niv. 4 après (même angle) ; "
           "`cafe_l2_trim_sheet.png` = **avant** / **après** / 3/4 côté. Rendus Blender, pas des captures Studio."],
    sections=[("Pose par le code (pour le Lead)", [
        "- **Guichet** : dans `CounterService.makeModel`, quand `level >= 2` (après `addLevelPieces`), cloner "
        "`MET_Building_Counter_Trim` et `PivotTo(CFrame.new(ground))` (pas de rotation : le greybox ignore `spot.rot`). Le "
        "Trim tient sur les 3 niveaux (mêmes murs et même toit) ; rien ne touche l'auvent, l'enseigne, les lampes ni la vitre "
        "des niveaux 3-4, ni Léa, ni le panneau « NIV. n » (9,75 studs au-dessus du bureau). Quand le kit `TicketBooth` "
        "sera importé à la place du greybox, ce Trim ne servira plus.",
        "- La photo du créateur intitulée « guichet niv. 2 » montre des murs blancs, un auvent rouge et un soubassement : "
        "c'est l'aspect des niveaux 3-4 du greybox (le niv. 2 est une cabane de bois sans auvent). Le Trim couvre les trois.",
        "- **Buvette** : poser le Trim au **même CFrame** que `MET_Building_Cafe_L2` quand la version 3 est affichée "
        "(`lookAssets[3]`) ; pas sur la version 2 (`Cafe_L1`). La boîte `_Anchor` reprend la boîte mesurée du FBX de la "
        "buvette (`CAFE_L2_BOX` dans la sortie du script) : si `FinishImport` a posé le pivot de `Cafe_L2` au centre de sa "
        "boîte, les deux pivots coïncident. À vérifier au premier essai dans MET_Sandbox (écart attendu < 0,05 stud).",
        "- Ouverture : la spec Embellir ne couvre que le village ; pour ces deux bâtiments, l'achat (plaque, prix, champ de "
        "sauvegarde) est à décider par le Game & Economy Designer."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Le guichet reste un greybox de Parts : le Trim l'habille mais ne remplace pas un vrai modèle.",
            "Bois clair texturé (`rough_wood`, déjà envoyé) ; neige et lumières en couleurs plates."])


V.run_pipeline(root, "model_embellir_station.py", "embellir_station", "Embellir de la station : guichet d'Émile et buvette "
               "niv. 2 (`MET_Building_Counter_Trim`, `MET_Building_Cafe_L2_Trim`)",
               [dict(name="MET_Building_Counter_Trim", builder=build_counter_trim, folder="Buildings", budget=800,
                     file="counter_trim"),
                dict(name="MET_Building_Cafe_L2_Trim", builder=build_cafe_l2_trim, folder="Buildings", budget=900,
                     file="cafe_l2_trim", args=(CAFE_BOX,))],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="Embellir du guichet et de la buvette",
               category="buildings", fiche_prefix="import-station", finish_prefix="finish_station")
