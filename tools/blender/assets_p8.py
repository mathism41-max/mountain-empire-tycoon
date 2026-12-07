# assets_p8.py : lot P8 (construction encadree B6, CONSTRUCTION_ENCADREE §5.5 et §6.2 point 3) : les 4 petits endroits.
# Proprietaire : art-blender-artist.
#  - MET_Bld_PhotoSpot_A   (PhotoSpot,       12 x 10 studs) : terrasse de planches, grand cadre de bois ouvert sur la
#    montagne (on pose derriere, on photographie de devant), embleme de montagne blanc en cimier (aucun texte),
#    bouquets de sapin et ampoules chaudes, appareil photo d'epoque sur trepied, panneau de bois vierge, lanterne.
#  - MET_Bld_SkiLockers_A  (SkiLockers,      12 x 6 studs)  : banque de 10 casiers de bois (5 hauts pour les skis,
#    5 petits pour les chaussures) sur socle de pierre, auvent en appentis enneige sur poteaux, banc, skis colores
#    appuyes au pignon, lanterne, panneau vierge.
#  - MET_Bld_SledRun_A     (KidsSledRun,     16 x 56 studs) : butte de neige damee (couloir creuse et bourrelets),
#    plate-forme de depart en bois sur echafaudage avec escalier, portique de depart et panneau vierge, levre de depart
#    en bois, barrieres de bois des deux cotes, matelas rouges en bas, 2 luges en bois, lanterne.
#  - MET_Bld_MulledWine_A  (MulledWineStand, 14 x 12 studs) : chalet-comptoir (pignon vers l'avant), volet releve en
#    auvent avec lambrequin rouge, guirlandes de sapin et ampoules chaudes, chaudron de fer sur trepied et feu de buches devant (vin `Wine`,
#    braise `Light`), tasses, etageres et bouteilles, tonneau-mange-debout, ardoise vierge, panneau vierge au pignon.
# Cotes en STUDS (1 stud = 0,28 m) : tout est construit en studs puis mis a l'echelle en metres (finish). Avant (facade,
# allee) : +Y Blender = -Z Roblox. Luge : depart en haut a l'ARRIERE (-Y Blender = +Z Roblox), bas de piste a l'avant
# (+Y Blender = -Z Roblox), comme la greybox de BuildingModels.buildSledRun.
# Chaque modele est recentre (boite englobante centree sur l'origine en X et Y) : FinishImport.luau pose le pivot au
# centre de la boite mesuree, qui doit tomber au centre de l'emprise de Config/Buildings.
import math
from mathutils import Vector, Matrix
from met_kit import asset, R, STUD, mat4
from assets_p5 import triangulate

U = STUD
_LAYER = "met_p8_done"


# --- outils (studs) ---------------------------------------------------------------------------------------
class Place:
    """Tout ce qui est construit dans le bloc est deplace par (loc, rot) : sous-ensembles reutilisables (luge, lanterne).
    Pas d'imbrication."""
    def __init__(self, a, loc=(0, 0, 0), rot=(0, 0, 0)):
        self.a = a
        self.M = mat4(loc, rot)

    def _mark(self):
        for bm in self.a.bms.values():
            lay = bm.verts.layers.int.get(_LAYER) or bm.verts.layers.int.new(_LAYER)
            for v in bm.verts:
                v[lay] = 1

    def __enter__(self):
        self._mark()
        return self

    def __exit__(self, *exc):
        for bm in self.a.bms.values():
            lay = bm.verts.layers.int.get(_LAYER)
            for v in bm.verts:
                if lay is None or v[lay] == 0:
                    v.co = self.M @ v.co
        self._mark()
        return False


def finish(a):
    """Retire le calque de travail, recentre la boite en X/Y, passe en metres, triangule. Renvoie le decalage (studs)."""
    mn = Vector((1e9,) * 3)
    mx = Vector((-1e9,) * 3)
    for bm in a.bms.values():
        lay = bm.verts.layers.int.get(_LAYER)
        if lay is not None:
            bm.verts.layers.int.remove(lay)
        for v in bm.verts:
            for i in range(3):
                mn[i] = min(mn[i], v.co[i])
                mx[i] = max(mx[i], v.co[i])
    shift = Vector((-(mn.x + mx.x) / 2, -(mn.y + mx.y) / 2, 0.0))
    for bm in a.bms.values():
        for v in bm.verts:
            v.co = (v.co + shift) * U
    triangulate(a)
    a.meta["Recentrage (studs, repère Blender)"] = f"x {shift.x:+.2f} ; y {shift.y:+.2f} (boîte englobante centrée sur le pivot)"
    return shift


def rb(v):
    """Point Blender (studs) -> texte Roblox (x ; y ; z) relatif au pivot."""
    f = lambda x: f"{x:+.2f}".replace(".", ",")
    return f"({f(v[0])} ; {f(v[2])} ; {f(-v[1])})"


def beam(a, key, p0, p1, w, h, bevel=0.0, smooth=False):
    """Poutre de section w (lateral) x h (normale) de p0 a p1."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    L = d.length
    d.normalize()
    ref = Vector((0, 0, 1)) if abs(d.z) < 0.95 else Vector((1, 0, 0))
    side = d.cross(ref).normalized()
    up = side.cross(d)
    rot = Matrix((side, d, up)).transposed().to_euler("XYZ")
    a.box(key, (w, L, h), (p0 + p1) / 2, rot=tuple(rot), bevel=bevel, smooth=smooth)


def tube(a, key, pts, r, seg=6, smooth=True):
    """Tube ferme le long d'une polyligne (transport parallele)."""
    bm = a.bm(key)
    P = [Vector(p) for p in pts]
    n = len(P)
    T = [(P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized() for i in range(n)]
    ref = Vector((0, 0, 1)) if abs(T[0].z) < 0.9 else Vector((1, 0, 0))
    N = (ref - T[0] * ref.dot(T[0])).normalized()
    loops = []
    for i in range(n):
        if i:
            N = (N - T[i] * N.dot(T[i])).normalized()
        B = T[i].cross(N)
        loops.append([bm.verts.new(P[i] + (N * math.cos(2 * math.pi * k / seg) + B * math.sin(2 * math.pi * k / seg)) * r)
                      for k in range(seg)])
    faces = []
    for A, Bl in zip(loops, loops[1:]):
        for k in range(seg):
            j = (k + 1) % seg
            faces.append(bm.faces.new((A[k], A[j], Bl[j], Bl[k])))
    faces.append(bm.faces.new(list(reversed(loops[0]))))
    faces.append(bm.faces.new(loops[-1]))
    for f in faces:
        f.smooth = smooth


def octa(a, key, c, r):
    """Ampoule : octaedre (8 triangles)."""
    x, y, z = c
    v = [(x + r, y, z), (x - r, y, z), (x, y + r, z), (x, y - r, z), (x, y, z + r * 1.25), (x, y, z - r * 1.25)]
    a.faces(key, v, [(0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4), (2, 0, 5), (1, 2, 5), (3, 1, 5), (0, 3, 5)], smooth=True)


def dome(a, key, c, rx, ry, rz, seg=8, rings=3, smooth=True):
    """Demi-ellipsoide ferme pose sur z = c.z (congeres, bourrelets de neige)."""
    bm = a.bm(key)
    cx, cy, cz = c
    loops = []
    for k in range(rings):
        phi = (math.pi / 2) * k / rings
        loops.append([bm.verts.new((cx + rx * math.cos(phi) * math.cos(2 * math.pi * i / seg),
                                    cy + ry * math.cos(phi) * math.sin(2 * math.pi * i / seg),
                                    cz + rz * math.sin(phi))) for i in range(seg)])
    pole = bm.verts.new((cx, cy, cz + rz))
    faces = [bm.faces.new(list(reversed(loops[0])))]
    for A, B in zip(loops, loops[1:]):
        for i in range(seg):
            j = (i + 1) % seg
            faces.append(bm.faces.new((A[i], A[j], B[j], B[i])))
    for i in range(seg):
        faces.append(bm.faces.new((loops[-1][i], loops[-1][(i + 1) % seg], pole)))
    for f in faces[1:]:
        f.smooth = smooth


def lathe(a, key, c, prof, seg=12, smooth=True):
    """Solide de revolution ferme : prof = [(rayon, z)] parcouru dans l'ordre (exterieur puis interieur)."""
    bm = a.bm(key)
    cx, cy, cz = c
    loops = [[bm.verts.new((cx + r * math.cos(2 * math.pi * i / seg), cy + r * math.sin(2 * math.pi * i / seg), cz + z))
              for i in range(seg)] for r, z in prof]
    faces = []
    for A, B in zip(loops, loops[1:]):
        for i in range(seg):
            j = (i + 1) % seg
            faces.append(bm.faces.new((A[i], A[j], B[j], B[i])))
    faces.append(bm.faces.new(list(reversed(loops[0]))))
    faces.append(bm.faces.new(loops[-1]))
    for f in faces:
        f.smooth = smooth


def garland(a, p0, p1, sag, n=8, bulbs=4, r=0.2):
    """Guirlande de sapin qui pend de p0 a p1 (fleche 'sag'), ampoules chaudes reparties dessous."""
    p0, p1 = Vector(p0), Vector(p1)
    pts = [p0.lerp(p1, i / n) - Vector((0, 0, sag * 4 * (i / n) * (1 - i / n))) for i in range(n + 1)]
    tube(a, "Fir", pts, r, seg=5)
    for k in range(bulbs):
        t = (k + 0.5) / bulbs
        p = p0.lerp(p1, t) - Vector((0, 0, sag * 4 * t * (1 - t) + r + 0.1))
        octa(a, "Light", p, 0.13)


def lantern(a, base, s=1.0):
    """Lanterne de fer (cage + lumiere), base = centre du dessous. Hauteur 1,5 * s studs."""
    x, y, z = base
    a.box("Iron", (0.7 * s, 0.7 * s, 0.12 * s), (x, y, z + 0.06 * s))
    a.box("Light", (0.46 * s, 0.46 * s, 0.75 * s), (x, y, z + 0.5 * s))
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("Iron", (0.08 * s, 0.08 * s, 0.85 * s), (x + sx * 0.28 * s, y + sy * 0.28 * s, z + 0.5 * s))
    a.cone("Iron", 0.52 * s, 0.42 * s, (x, y, z + 0.92 * s), seg=4, twist=R(45), smooth=False)
    a.box("Iron", (0.1 * s, 0.1 * s, 0.25 * s), (x, y, z + 1.42 * s))


def sign_board(a, c, w, h, t=0.22, yaw=0.0, snow=True):
    """Panneau de bois VIERGE (aucun texte) : piece a part <modele>_Sign_WoodLight, face avant vers +Y local = -Z Roblox.
    Le texte viendra d'un SurfaceGui pose par le code (Config/Buildings `signs`). Cadre Timber, chapeau de neige."""
    with Place(a, c, (0, 0, yaw)):
        a.group = "Sign"
        a.box("WoodLight", (w, t, h), (0, 0, 0), bevel=0.04)
        a.group = None
        for sx in (-1, 1):
            a.box("Timber", (0.14, t + 0.08, h + 0.14), (sx * (w / 2 + 0.07), 0, 0))
        for sz in (-1, 1):
            a.box("Timber", (w + 0.28, t + 0.08, 0.14), (0, 0, sz * (h / 2 + 0.07)))
        if snow:
            a.box("Snow", (w + 0.2, t + 0.2, 0.16), (0, 0, h / 2 + 0.2), bevel=0.06, smooth=True)


def sled(a):
    """Luge de bois d'enfant, a l'origine, posee au sol, avant (courbe des patins) vers +Y. 1,5 x 3,6 x 0,9 studs."""
    for sx in (-0.62, 0.62):
        a.box("WoodLight", (0.13, 2.9, 0.15), (sx, -0.15, 0.075))
        beam(a, "WoodLight", (sx, 1.25, 0.08), (sx, 1.72, 0.5), 0.13, 0.15)
        beam(a, "WoodLight", (sx, 1.72, 0.48), (sx, 1.5, 0.82), 0.13, 0.15)
        for y in (-1.0, 0.7):
            a.box("WoodDark", (0.12, 0.12, 0.62), (sx, y, 0.42))
    for i in range(5):
        a.box("WoodLight", (1.5, 0.34, 0.09), (0, -1.15 + i * 0.42, 0.78))
    a.box("WoodDark", (1.4, 0.12, 0.12), (0, 1.5, 0.82))
    tube(a, "Fabric", [(-0.5, 1.56, 0.8), (-0.35, 1.95, 0.25), (0.0, 2.15, 0.06), (0.35, 1.95, 0.25), (0.5, 1.56, 0.8)],
         0.05, seg=4)


def small_fir(a, c, h=3.2):
    """Petit sapin en bac de bois (cones dentes)."""
    x, y, z = c
    a.box("WoodDark", (1.1, 1.1, 0.8), (x, y, z + 0.4), bevel=0.05)
    a.box("Snow", (0.9, 0.9, 0.1), (x, y, z + 0.82))
    a.cone("Fir", 0.75, h * 0.62, (x, y, z + 0.85), seg=10, star=0.25, smooth=False)
    a.cone("Fir", 0.55, h * 0.5, (x, y, z + 0.85 + h * 0.38), seg=10, star=0.25, twist=R(18), smooth=False)
    a.cone("Snow", 0.3, h * 0.2, (x, y, z + 0.85 + h * 0.72), seg=8, star=0.2, smooth=False)


# =========================================================================================================
SPOT_NOTES = [
    "Petit endroit de la construction encadrée (B6, `CONSTRUCTION_ENCADREE` §5.5) : se pose sur un emplacement par "
    "`BuildingModels.Create` (copie de `ReplicatedStorage.MET_Assets.Buildings.<Nom>`, pivot au sol au centre de l'emprise). "
    "Le code doit encore déclarer `asset = \"Buildings/<Nom>\"` dans `Config/Buildings` (lead-luau-developer).",
    "**Aucun texte en géométrie** : le panneau `<Nom>_Sign_WoodLight` est vierge, face avant vers −Z Roblox ; le mot "
    "(traduisible) viendra d'un SurfaceGui (`signs = { { part = \"<Nom>_Sign_WoodLight\", text = …, facing = Vector3.new(0, 0, -1) } }`).",
    "Ampoules et lanternes : pièce `_Light` (Neon) ; aucune `PointLight` dans le modèle (le code peut en ajouter une, "
    "Art Bible §29 : une seule par objet).",
    "Modèle **recentré** : la boîte englobante est centrée sur le pivot (FinishImport pose le pivot au centre de la boîte).",
    "Pas de pièce recolorable (`_Primary`…) : les couleurs viennent de la palette du kit.",
]


# ---------------------------------------------------------------------------------------------------------
@asset("photo_spot", "P8", "buildings", "MET_Bld_PhotoSpot_A", "Point photo : grand cadre de bois face à la montagne",
       budget=3000, footprint_studs=(12, 10), notes=SPOT_NOTES + [
           "Lecture : terrasse de planches `WoodDark`, grand cadre `WoodLight` à moulure `Timber` (ouverture 6,8 × 5,4 studs), "
           "cimier en écu avec l'emblème de montagne blanc (logo de la station sans texte, DEC-006), bouquets de sapin, "
           "noeud rouge et ampoules chaudes aux deux coins hauts, appareil photo d'époque sur trépied tourné vers le cadre.",
           "Usage : l'avatar se place **derrière** le cadre (repère « PhotoStand ») ; le photographe est devant (repère "
           "« CameraPoint »). La traverse basse du cadre est à 1,6 stud : on pose « en buste », comme sur les cadres des stations.",
           "La terrasse fait 0,6 stud de haut : marche franchissable par l'avatar."])
def photo_spot(a):
    # terrasse de planches et longrines
    a.box("WoodDark", (11.2, 7.8, 0.45), (0, -0.7, 0.375), bevel=0.06)
    for x in (-5.0, 0.0, 5.0):
        a.box("Timber", (0.5, 7.8, 0.3), (x, -0.7, 0.15))
    FY = -0.6  # plan du cadre
    # cadre : montants, traverses, moulure interieure plus sombre
    a.box("WoodLight", (0.7, 0.55, 6.15), (-3.65, FY, 4.675), bevel=0.08)
    a.box("WoodLight", (0.7, 0.55, 6.15), (3.65, FY, 4.675), bevel=0.08)
    a.box("WoodLight", (8.0, 0.55, 0.7), (0, FY, 8.05), bevel=0.08)
    a.box("WoodLight", (6.7, 0.55, 0.7), (0, FY, 1.95), bevel=0.08)
    for x in (-3.22, 3.22):
        a.box("Timber", (0.16, 0.68, 5.4), (x, FY, 5.0))
    for z in (2.38, 7.62):
        a.box("Timber", (6.44, 0.68, 0.16), (0, FY, z))
    # pieds sous le cadre, jambes de force a l'arriere, sabots
    for x in (-3.65, 3.65):
        a.box("Timber", (0.8, 0.75, 1.05), (x, FY, 1.12))
        beam(a, "Timber", (x, FY - 0.3, 6.6), (x, -3.9, 0.6), 0.35, 0.35)
        a.box("Timber", (0.6, 0.8, 0.3), (x, -3.8, 0.75))
    # cimier en ecu et embleme (deux sommets blancs)
    shield = [(-1.3, 0.0), (1.3, 0.0), (1.3, 1.0), (0.0, 1.55), (-1.3, 1.0)]
    a.prism("WoodLight", shield, 0.3, (0, FY, 8.3))
    a.prism("Timber", [(-1.45, -0.1), (1.45, -0.1), (1.45, 0.05), (-1.45, 0.05)], 0.4, (0, FY, 8.4))
    a.prism("White", [(-0.85, 0.0), (-0.15, 0.95), (0.15, 0.6), (0.4, 0.8), (0.85, 0.0)], 0.06, (0, FY + 0.18, 8.55))
    a.prism("Timber", [(-0.85, 0.0), (0.85, 0.0), (0.85, 0.08), (-0.85, 0.08)], 0.08, (0, FY + 0.19, 8.47))
    # neige sur la traverse haute
    a.box("Snow", (7.7, 0.7, 0.28), (0, FY, 8.5), bevel=0.1, smooth=True)
    # bouquets de sapin, noeud rouge, ampoules aux coins hauts
    for sx in (-1, 1):
        cx = sx * 3.55
        for k, (dx, dz, rr) in enumerate(((0.0, 0.0, 0.75), (-sx * 0.75, 0.15, 0.6), (0.1, -0.85, 0.6))):
            a.ico("Fir", 1.0, (cx + dx, FY + 0.05, 8.0 + dz), scale=(rr, rr * 0.75, rr * 0.8), sub=1, smooth=False)
        for dx in (-0.28, 0.28):
            a.ico("Fabric", 1.0, (cx + dx, FY + 0.62, 7.75), scale=(0.3, 0.12, 0.2), sub=1)
        beam(a, "Fabric", (cx, FY + 0.62, 7.7), (cx - 0.2, FY + 0.62, 6.9), 0.14, 0.06)
        beam(a, "Fabric", (cx, FY + 0.62, 7.7), (cx + 0.2, FY + 0.62, 6.9), 0.14, 0.06)
        for dx, dz in ((-sx * 0.9, 0.2), (0.35, 0.55), (0.45, -0.5), (-0.2, -1.2)):
            octa(a, "Light", (cx + dx, FY + 0.6, 8.0 + dz), 0.13)
    # souche pour les enfants, derriere le cadre
    a.cyl("Bark", 0.6, 0.85, (-1.7, -2.7, 0.6), seg=8)
    a.cyl("WoodLight", 0.5, 0.04, (-1.7, -2.7, 1.45), seg=8, smooth=False)
    dome(a, "Snow", (-1.75, -2.75, 1.47), 0.4, 0.35, 0.15, seg=8, rings=2)
    # deux petits sapins en bac de part et d'autre du cadre
    small_fir(a, (-5.0, -2.6, 0.6), 3.4)
    small_fir(a, (5.0, -2.6, 0.6), 3.4)
    # appareil photo d'epoque sur trepied, vise le cadre
    cam = Vector((3.3, 3.9, 0.0))
    yaw = math.atan2(-(0.0 - cam.x), (FY - cam.y)) + math.pi
    head = Vector((cam.x, cam.y, 3.9))
    for k in range(3):
        ang = yaw + k * 2 * math.pi / 3 + math.pi / 3
        foot = cam + Vector((0.75 * math.cos(ang), 0.75 * math.sin(ang), 0.07))
        beam(a, "Timber", foot, head - Vector((0, 0, 0.1)), 0.12, 0.12)
    with Place(a, head, (0, 0, yaw)):
        a.box("Leather", (0.9, 0.55, 0.62), (0, 0, 0.35), bevel=0.04)
        a.box("Leather", (0.5, 0.5, 0.42), (0, -0.48, 0.32))
        a.cyl("Iron", 0.2, 0.3, (0, -0.72, 0.32), rot=(R(90), 0, 0), seg=8)
        a.cyl("GlassDark", 0.13, 0.05, (0, -1.04, 0.32), rot=(R(90), 0, 0), seg=8, smooth=False)
        a.box("Iron", (0.2, 0.2, 0.12), (0.2, 0.05, 0.72))
    # panneau vierge sur poteau, avant gauche, tourne vers l'allee
    a.box("Timber", (0.4, 0.4, 3.2), (-4.6, 2.5, 0.6 + 1.6))
    sign_board(a, (-4.15, 2.75, 4.2), 2.9, 1.4, yaw=R(-12))
    # lanterne sur poteau, arriere droit
    a.box("Timber", (0.4, 0.4, 5.6), (4.9, -0.2, 0.6 + 2.8))
    beam(a, "Timber", (4.9, -0.2, 5.9), (4.9, 0.9, 5.9), 0.25, 0.25)
    a.box("Iron", (0.06, 0.06, 0.35), (4.9, 0.75, 5.6))
    lantern(a, (4.9, 0.75, 4.1), 0.9)
    # congeres aux coins
    dome(a, "Snow", (-5.0, -4.2, 0.0), 1.0, 0.8, 0.8)
    dome(a, "Snow", (5.1, -4.1, 0.0), 0.9, 0.9, 0.7)
    dome(a, "SnowShade", (-5.3, 4.3, 0.0), 0.7, 0.7, 0.5)
    dome(a, "Snow", (5.2, 4.3, 0.0), 0.8, 0.7, 0.55)
    s = finish(a)
    a.meta["Sign (Roblox, studs)"] = (f"panneau `MET_Bld_PhotoSpot_A_Sign_WoodLight`, centre {rb((-4.15 + s.x, 2.75 + s.y, 4.2))}, "
                                      "2,9 × 1,4 studs, face avant tournée vers −Z (12° vers le centre)")
    a.meta["PhotoStand (Roblox, studs)"] = f"où se place l'avatar photographié : {rb((0.6 + s.x, -2.2 + s.y, 0.6))} (sur la terrasse, derrière le cadre)"
    a.meta["CameraPoint (Roblox, studs)"] = f"appareil sur trépied : {rb((cam.x + s.x, cam.y + s.y, 4.2))} ; un visiteur qui photographie se place à {rb((1.6 + s.x, 3.9 + s.y, 0.0))}"
    a.meta["FrameCenter (Roblox, studs)"] = f"centre de l'ouverture du cadre : {rb((0 + s.x, FY + s.y, 5.0))}"


# ---------------------------------------------------------------------------------------------------------
@asset("ski_lockers", "P8", "buildings", "MET_Bld_SkiLockers_A", "Casiers à skis : banque de casiers bois et fer sous auvent",
       budget=3000, footprint_studs=(12, 6), notes=SPOT_NOTES + [
           "Lecture : 10 portes de bois clair (5 hautes pour les skis, 5 petites pour les chaussures) dans un caisson de "
           "planches sombres sur socle de pierre, poignées et plaques de fer (sans numéro), auvent en appentis enneigé sur "
           "deux poteaux, banc pour chausser, deux paires de skis colorées (rouge, bleu) appuyées au pignon gauche : signe "
           "distinctif lisible de loin (Art Bible §22).",
           "Les portes sont fermées et font partie de la pièce `_WoodLight` : une porte animée demanderait une pièce à part "
           "(à demander à l'Art si le code veut ouvrir un casier).",
           "Banc à 1,6 stud de haut (assise d'avatar)."])
def ski_lockers(a):
    # sol de planches devant, socle de pierre, caisson
    a.box("WoodDark", (12.0, 3.3, 0.3), (0, 1.35, 0.15), bevel=0.04)
    a.box("Stone", (11.2, 2.6, 0.5), (0, -1.6, 0.25), bevel=0.08)
    a.box("WoodDark", (10.8, 2.35, 5.8), (0, -1.625, 3.4))
    # portes : 5 colonnes, haute (skis) + petite (chaussures)
    cw = (10.5 - 4 * 0.12) / 5
    for i in range(5):
        x = -5.25 + cw / 2 + i * (cw + 0.12)
        for z0, z1 in ((0.72, 4.58), (4.74, 6.12)):
            a.box("WoodLight", (cw, 0.12, z1 - z0), (x, -0.39, (z0 + z1) / 2))
            hz = (z0 + z1) / 2 if z1 - z0 < 2 else z0 + 2.4
            a.box("Iron", (0.12, 0.12, 0.55 if z1 - z0 > 2 else 0.3), (x + cw / 2 - 0.3, -0.29, hz))
            a.box("Iron", (0.55, 0.05, 0.3), (x, -0.31, z1 - 0.38))
        # ventilation des casiers a skis : 3 fentes sombres
        for k in range(3):
            a.box("Timber", (cw * 0.55, 0.05, 0.08), (x, -0.31, 1.05 + k * 0.22))
    for k in range(6):
        x = -5.32 + k * (cw + 0.12) if k < 5 else 5.32
        a.box("Timber", (0.16, 0.18, 5.72), (x, -0.4, 3.4))
    for z in (0.64, 4.66, 6.2):
        a.box("Timber", (10.8, 0.18, 0.16), (0, -0.4, z))
    # auvent en appentis (haut a l'avant, l'eau et la neige tombent a l'arriere)
    for x in (-5.7, 5.7):
        a.box("Timber", (0.4, 0.4, 7.3), (x, 2.55, 0.3 + 3.65))
        beam(a, "Timber", (x, 2.55, 5.6), (x, 1.2, 7.2), 0.25, 0.25)
    a.box("Timber", (12.0, 0.4, 0.45), (0, 2.55, 7.45))
    a.box("Timber", (11.2, 0.35, 0.35), (0, -2.6, 6.48))
    zb, zf = 6.75, 7.75   # dessous du toit a l'arriere (y = -3) et a l'avant (y = +3)
    for x in (-5.7, -2.85, 0.0, 2.85, 5.7):
        beam(a, "Timber", (x, -2.95, zb - 0.2), (x, 2.95, zf - 0.2), 0.25, 0.35)
    beam(a, "WoodDark", (0, -2.95, zb + 0.1), (0, 2.95, zf + 0.1), 11.9, 0.22)
    beam(a, "Snow", (0, -2.85, zb + 0.45), (0, 2.8, zf + 0.45), 11.7, 0.5, bevel=0.15, smooth=True)
    # banc pour chausser
    for x in (-4.2, 0.0, 4.2):
        for y in (0.9, 1.9):
            a.box("Timber", (0.28, 0.28, 1.3), (x, y, 0.3 + 0.65))
    a.box("WoodLight", (9.6, 1.35, 0.26), (0, 1.4, 1.73), bevel=0.04)
    # skis colores appuyes au pignon gauche (rouge et bleu), batons
    for key, ys in (("Red", (-2.35, -1.95)), ("PisteBlue", (-1.2, -0.8))):
        for y in ys:
            beam(a, key, (-5.92, y, 0.06), (-5.52, y, 5.6), 0.34, 0.1)
            beam(a, key, (-5.52, y, 5.6), (-5.62, y, 6.0), 0.3, 0.1)
    for y in (-1.6, -1.45):
        a.cyl("Iron", 0.06, 5.2, (-5.85, y, 0.01), rot=(0, R(4), 0), seg=4)
    # panneau vierge fixe sous la poutre avant (equerres de fer), au-dessus des petites portes
    for x in (-1.3, 1.3):
        a.box("Iron", (0.1, 0.3, 0.12), (x, 2.55, 7.17))
    sign_board(a, (0, 2.62, 6.68), 3.4, 0.75, t=0.2, snow=False)
    # lanterne suspendue a gauche
    a.box("Iron", (0.08, 0.08, 0.45), (-4.6, 2.55, 7.0))
    lantern(a, (-4.6, 2.55, 5.45), 0.8)
    # congeres
    dome(a, "Snow", (5.4, -2.4, 0.0), 0.6, 0.6, 0.6)
    dome(a, "SnowShade", (-5.5, -2.5, 0.0), 0.5, 0.5, 0.4)
    s = finish(a)
    a.meta["Sign (Roblox, studs)"] = f"panneau `MET_Bld_SkiLockers_A_Sign_WoodLight`, centre {rb((0 + s.x, 2.62 + s.y, 6.68))}, 3,4 × 0,75 studs, face vers −Z"
    a.meta["LockerFront (Roblox, studs)"] = f"devant des portes, au milieu : {rb((0 + s.x, 0.4 + s.y, 0.3))} ; banc (assise) : {rb((0 + s.x, 1.4 + s.y, 1.86))}"


# ---------------------------------------------------------------------------------------------------------
SL_C = -1.6   # axe du couloir (X, studs)
SL_COLS = [(-6.4, "edge"), (-5.3, "sh2"), (-4.2, "sh1"), (-3.2, "top"), (-2.4, "lane"), (-1.2, "in"), (0.0, "mid"),
           (1.2, "in"), (2.4, "lane"), (3.2, "top"), (4.2, "sh1"), (5.2, "sh2"), (6.2, "edge")]
SL_ROWS = [-21.5, -19.5, -17.0, -13.5, -9.5, -5.5, -1.5, 2.5, 6.5, 10.5, 14.0, 18.0, 22.0, 25.0, 28.0]
DECK = 6.2   # dessus de la plate-forme de depart


def sl_lane(y):
    if y <= -21.5:
        return 5.6
    if y >= 14.0:
        return 0.35 - 0.1 * (y - 14.0) / 14.0
    t = (y + 21.5) / 35.5
    return 0.35 + 5.25 * (1 + math.cos(math.pi * t)) / 2


def sl_berm(y):
    if y <= -18.0:
        return max(0.0, (y + 21.5) / 3.5)
    if y <= 21.0:
        return 1.0
    return 1.0 - 0.5 * (y - 21.0) / 7.0


def sl_h(kind, y):
    L, b = sl_lane(y), sl_berm(y)
    return {"edge": 0.15, "sh2": 0.15 + (L + b - 0.15) * 0.35, "sh1": (L + b) * 0.75, "top": L + b,
            "lane": L, "in": L - 0.06, "mid": L - 0.1}[kind]


def sl_surface(xo, y):
    """Hauteur de la butte a l'ecart xo de l'axe (interpolation sur les colonnes)."""
    for (x0, k0), (x1, k1) in zip(SL_COLS, SL_COLS[1:]):
        if x0 <= xo <= x1:
            t = (xo - x0) / (x1 - x0)
            return sl_h(k0, y) * (1 - t) + sl_h(k1, y) * t
    return 0.0


def sled_mound(a):
    bm = a.bm("SnowPack")
    nr, nc = len(SL_ROWS), len(SL_COLS)
    top = [[bm.verts.new((SL_C + xo, y, sl_h(k, y))) for xo, k in SL_COLS] for y in SL_ROWS]
    faces = []
    for r in range(nr - 1):
        for c in range(nc - 1):
            faces.append(bm.faces.new((top[r][c], top[r][c + 1], top[r + 1][c + 1], top[r + 1][c])))
    for f in faces:
        f.smooth = True
    per = ([top[0][c] for c in range(nc)] + [top[r][nc - 1] for r in range(1, nr)] +
           [top[nr - 1][c] for c in range(nc - 2, -1, -1)] + [top[r][0] for r in range(nr - 2, 0, -1)])
    low = [bm.verts.new((v.co.x, v.co.y, 0.0)) for v in per]
    ctr = bm.verts.new((SL_C, (SL_ROWS[0] + SL_ROWS[-1]) / 2, 0.0))
    n = len(per)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((per[j], per[i], low[i], low[j]))
        bm.faces.new((low[j], low[i], ctr))


@asset("sled_run", "P8", "buildings", "MET_Bld_SledRun_A", "Piste de luge des enfants : butte, départ en bois, barrières",
       budget=3000, footprint_studs=(16, 56), notes=SPOT_NOTES + [
           "Sens : **départ en haut à l'arrière (+Z Roblox)**, bas de piste vers l'avant (−Z Roblox), comme la greybox "
           "`buildSledRun` et l'emplacement (« façade vers −Z : bas de la piste »).",
           "Butte `_SnowPack` (neige damée **solide**, nouvelle clé de palette) : couloir creusé de 4,8 studs entre deux "
           "bourrelets, pente douce (13° au plus), aire d'arrêt plate de 14 studs, matelas `_Red` au bout. Collision "
           "Default (décomposition convexe) : l'avatar marche sur la butte ; à vérifier en jeu (couloir creux).",
           "Plate-forme de départ à 6,2 studs sur échafaudage (8 poteaux, croix de Saint-André, mur de soutènement côté "
           "butte), garde-corps, escalier de 11 marches sur la droite, portique avec panneau vierge, lèvre de départ en "
           "bois clair, 1 luge prête sur la plate-forme et 1 au bas de la piste.",
           "Le couloir est décalé de 1,6 stud vers la gauche (−X) pour laisser la place à l'escalier : voir les repères."])
def sled_run(a):
    c = SL_C
    sled_mound(a)
    # plate-forme de depart sur echafaudage
    a.box("WoodDark", (16.0, 7.0, 0.5), (0, -24.5, DECK - 0.25), bevel=0.05)
    posts = [(x, y) for x in (-7.7, -1.6, 4.6, 7.7) for y in (-27.7, -21.6)]
    for x, y in posts:
        a.box("Timber", (0.5, 0.5, DECK - 0.5), (x, y, (DECK - 0.5) / 2))
    for x0, x1 in ((-7.7, -1.6), (-1.6, 4.6), (4.6, 7.7)):
        beam(a, "Timber", (x0, -27.7, 0.3), (x1, -27.7, DECK - 0.7), 0.25, 0.3)
    for x in (-7.7, 7.7):
        beam(a, "Timber", (x, -27.7, DECK - 0.7), (x, -21.6, 0.3), 0.25, 0.3)
    a.box("WoodDark", (12.6, 0.25, DECK - 0.5), (c, -21.45, (DECK - 0.5) / 2))  # mur de soutenement (planches)
    # garde-corps de la plate-forme
    rails = [((-7.8, -27.8), (7.8, -27.8)), ((-7.8, -27.8), (-7.8, -21.2)), ((7.8, -27.8), (7.8, -21.2)),
             ((-7.8, -21.2), (c - 3.3, -21.2)), ((c + 3.3, -21.2), (4.9, -21.2))]
    for (x0, y0), (x1, y1) in rails:
        for z in (1.3, 2.5):
            beam(a, "WoodLight", (x0, y0, DECK + z), (x1, y1, DECK + z), 0.2, 0.28)
    for x, y in ((-7.8, -27.8), (0.0, -27.8), (7.8, -27.8), (7.8, -21.2), (4.9, -21.2), (-7.8, -24.5), (7.8, -24.5)):
        a.box("Timber", (0.32, 0.32, 2.75), (x, y, DECK + 1.375))
    # poteau avant gauche plus haut, lanterne
    a.box("Timber", (0.36, 0.36, 3.6), (-7.7, -21.2, DECK + 1.8))
    lantern(a, (-7.7, -21.2, DECK + 3.6), 0.8)
    # escalier sur la droite (11 marches, de la plate-forme vers l'avant)
    rise, run = DECK / 12, 1.4
    for i in range(11):
        zt = DECK - (i + 1) * rise
        a.box("WoodLight", (2.8, run + 0.05, 0.22), (6.4, -21.0 + (i + 0.5) * run, zt - 0.11))
    for x in (5.1, 7.7):
        beam(a, "Timber", (x, -21.2, DECK - 0.35), (x, -21.0 + (DECK - 0.65) / rise * run, 0.3), 0.22, 0.6)
    hp = [(-20.6, DECK - 0.5 * rise), (-13.0, DECK - 6 * rise), (-6.4, DECK - 10.6 * rise)]
    for y, z in hp:
        a.box("Timber", (0.26, 0.26, 2.6), (7.75, y, z + 1.3))
    beam(a, "WoodLight", (7.75, hp[0][0], hp[0][1] + 2.5), (7.75, hp[-1][0], hp[-1][1] + 2.5), 0.2, 0.26)
    # portique de depart
    for x in (c - 3.3, c + 3.3):
        a.box("Timber", (0.6, 0.6, 4.8), (x, -21.4, DECK + 2.4))
        beam(a, "Timber", (x, -21.4, DECK + 3.6), (x + (0.7 if x < c else -0.7), -21.4, DECK + 4.4), 0.25, 0.3)
    a.box("Timber", (8.6, 0.6, 0.6), (c, -21.4, DECK + 4.7))
    a.box("Snow", (8.4, 0.75, 0.3), (c, -21.4, DECK + 5.12), bevel=0.12, smooth=True)
    for x in (c - 1.6, c + 1.6):
        a.box("Iron", (0.08, 0.08, 0.5), (x, -21.4, DECK + 4.15))
    sign_board(a, (c, -21.35, DECK + 3.35), 4.2, 1.1, t=0.22, snow=False)
    # fanions de couleur sous la poutre, devant le panneau (aucun texte)
    for k in range(9):
        key = ("Red", "Yellow", "PisteBlue")[k % 3]
        a.prism(key, [(-0.2, 0.0), (0.2, 0.0), (0.0, -0.4)], 0.04, (c - 3.2 + k * 0.8, -21.0, DECK + 4.38))
    # levre de depart en bois clair (de la plate-forme a la neige)
    beam(a, "WoodLight", (c, -21.05, DECK - 0.12), (c, -18.4, sl_lane(-18.4) + 0.1), 5.0, 0.24)
    # barrieres de bois des deux cotes du couloir
    ys = [-19.0, -14.0, -9.0, -4.0, 1.0, 6.0, 11.0, 16.0, 21.0]
    for side in (-1, 1):
        xo = side * 3.5
        tops = []
        for y in ys:
            h = sl_surface(xo, y)
            a.box("Timber", (0.32, 0.32, 2.9), (c + xo, y, h - 0.4 + 1.45))
            tops.append((y, h))
        for (y0, h0), (y1, h1) in zip(tops, tops[1:]):
            for z in (1.0, 2.0):
                beam(a, "WoodLight", (c + xo, y0, h0 + z), (c + xo, y1, h1 + z), 0.16, 0.26)
    # matelas rouges au bout de l'aire d'arret
    for dx, dy, yaw in ((-3.5, 25.9, R(18)), (0.0, 26.6, 0.0), (3.5, 25.9, R(-18))):
        a.box("Red", (3.3, 1.1, 2.2), (c + dx, dy, 1.1), rot=(0, 0, yaw), bevel=0.22)
    # luges : une prete sur la plate-forme, une au bas de la piste
    for loc, yaw in (((c, -23.6, DECK), 0.0), ((c + 1.6, 21.0, sl_lane(21.0) - 0.05), R(-25))):
        with Place(a, loc, (0, 0, yaw)):
            sled(a)
    s = finish(a)
    a.meta["Sign (Roblox, studs)"] = f"panneau `MET_Bld_SledRun_A_Sign_WoodLight`, centre {rb((c + s.x, -21.35 + s.y, DECK + 3.35))}, 4,2 × 1,1 studs, face vers −Z (bas de la piste)"
    a.meta["SledStart (Roblox, studs)"] = f"départ (plate-forme, bord de la lèvre) : {rb((c + s.x, -21.5 + s.y, DECK))}"
    a.meta["SledEnd (Roblox, studs)"] = f"fin de glissade (aire d'arrêt, devant les matelas) : {rb((c + s.x, 23.0 + s.y, sl_lane(23.0)))}"
    a.meta["SledLane (Roblox, studs)"] = (f"axe du couloir x = {c + s.x:+.2f}".replace(".", ",") + " ; hauteur du fond : "
                                         + ", ".join(f"z={-y - s.y:+.1f} → {sl_lane(y) - 0.1:.2f}".replace(".", ",") for y in (-18.0, -9.5, -1.5, 6.5, 14.0, 23.0)))
    a.meta["StairsFoot (Roblox, studs)"] = f"pied de l'escalier : {rb((6.4 + s.x, -4.2 + s.y, 0.0))} ; haut : {rb((6.4 + s.x, -21.6 + s.y, DECK))}"


# ---------------------------------------------------------------------------------------------------------
@asset("mulled_wine", "P8", "buildings", "MET_Bld_MulledWine_A", "Stand de vin chaud : chalet-comptoir, chaudron, guirlandes",
       budget=5000, footprint_studs=(14, 12), notes=SPOT_NOTES + [
           "Lecture : chalet-comptoir de planches sombres à pignon vers l'allée, volet de bois relevé en auvent (neige "
           "dessus, lambrequin rouge), guirlandes de sapin à ampoules chaudes le long du volet et des rives du pignon, "
           "chaudron de fer pendu à un trépied au-dessus d'un feu de bûches, devant le stand à droite (vin `_Wine`, braises `_Light`), tasses rouges et blanches, "
           "étagères à bouteilles, tonneau-mange-debout et ardoise vierge devant.",
           "Comptoir à 3,6 studs (hauteur de taille d'avatar), passage sous le volet : 5,7 studs au bord.",
           "Nouvelle clé de palette `Wine` (#5A1A26, SmoothPlastic) pour la surface du vin."])
def mulled_wine(a):
    W, YB, YF, WT = 6.0, -5.0, 1.8, 6.0   # demi-largeur, arriere, avant, haut des murs
    cy, dpt = (YB + YF) / 2, YF - YB
    # plancher, murs, poteaux d'angle
    a.box("WoodDark", (2 * W + 0.4, dpt + 0.4, 0.5), (0, cy, 0.25), bevel=0.05)
    a.box("WoodDark", (2 * W - 0.7, 0.4, WT - 0.5), (0, YB + 0.2, 0.5 + (WT - 0.5) / 2))
    for sx in (-1, 1):
        a.box("WoodDark", (0.4, dpt, WT - 0.5), (sx * (W - 0.2), cy, 0.5 + (WT - 0.5) / 2))
        for y in (YB + 0.2, YF - 0.2):
            a.box("Timber", (0.55, 0.55, WT - 0.5), (sx * (W - 0.15), y, 0.5 + (WT - 0.5) / 2))
        # petite fenetre chaude sur chaque cote
        a.box("Glass", (0.12, 1.6, 1.4), (sx * (W + 0.02), cy - 0.6, 4.2))
        for dz in (-0.78, 0.78):
            a.box("WoodLight", (0.2, 1.9, 0.16), (sx * (W + 0.06), cy - 0.6, 4.2 + dz))
        for dy in (-0.88, 0.0, 0.88):
            a.box("WoodLight", (0.2, 0.14 if dy == 0 else 0.16, 1.4), (sx * (W + 0.06), cy - 0.6 + dy, 4.2))
    a.box("Timber", (2 * W, 0.5, 0.5), (0, YF - 0.2, WT - 0.25))   # poutre avant (sous le pignon)
    # toit a deux pans, pignon vers l'avant
    a.gable_roof(2 * W, dpt, WT, 28, overhang=0.55, thick=0.45, snow=0.5, ridge_axis="Y", cx=0, cy=cy,
                 roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    # comptoir
    a.box("WoodLight", (2 * W - 0.6, 1.0, 3.1), (0, YF - 0.3, 0.5 + 1.55))
    for x in (-3.8, -1.3, 1.3, 3.8):
        a.box("Timber", (0.18, 0.1, 2.8), (x, YF + 0.22, 0.5 + 1.6))
    a.box("Timber", (2 * W - 0.2, 1.6, 0.25), (0, YF - 0.1, 3.72), bevel=0.04)
    # volet releve en auvent (charniere sur la poutre avant), jambes de force, lambrequin rouge, neige
    hinge = Vector((0, YF + 0.1, WT - 0.1))
    tip = hinge + Vector((0, 3.0 * math.cos(R(5)), -3.0 * math.sin(R(5))))
    a.box("WoodLight", (10.0, 3.0, 0.25), ((hinge + tip) / 2) + Vector((0, 0, 0.12)), rot=(R(-5), 0, 0), bevel=0.04)
    a.box("Snow", (9.8, 2.8, 0.3), ((hinge + tip) / 2) + Vector((0, 0, 0.38)), rot=(R(-5), 0, 0), bevel=0.12, smooth=True)
    a.box("Fabric", (10.0, 0.1, 0.55), (0, tip.y + 0.02, tip.z - 0.22))
    for x in (-4.4, 4.4):
        beam(a, "Timber", (x, YF + 0.35, 3.6), (x, YF + 2.1, hinge.z - 2.0 * math.tan(R(5)) - 0.05), 0.2, 0.2)
    # guirlandes : bord du volet, rives du pignon
    garland(a, (-4.9, tip.y + 0.2, tip.z - 0.35), (4.9, tip.y + 0.2, tip.z - 0.35), 0.45, n=10, bulbs=7)
    p = R(28)
    ridge = WT + math.tan(p) * W
    for sx in (-1, 1):
        garland(a, (sx * 6.6, YF + 0.75, WT - 0.1 + 0.2), (0.0, YF + 0.75, ridge + 0.35), 0.25, n=7, bulbs=5)
    # panneau vierge au pignon
    sign_board(a, (0, YF + 0.32, 7.25), 4.6, 1.2, t=0.22, snow=False)
    # chaudron de fer sur trepied au-dessus d'un feu de buches, DEVANT le stand a droite (lisible de l'allee et a 55 deg)
    kx, ky, kz = 4.3, 4.75, 1.35
    for k in range(3):
        ang = R(90 + 120 * k)
        beam(a, "Iron", (kx + 1.15 * math.cos(ang), ky + 1.0 * math.sin(ang), 0.08),
             (kx + 0.15 * math.cos(ang), ky + 0.15 * math.sin(ang), 3.9), 0.15, 0.15)
    a.box("Iron", (0.12, 0.12, 0.9), (kx, ky, kz + 1.55 + 0.9))      # chaine de suspension
    beam(a, "Iron", (kx - 0.95, ky, kz + 1.55), (kx, ky, kz + 2.2), 0.08, 0.08)   # anse
    beam(a, "Iron", (kx + 0.95, ky, kz + 1.55), (kx, ky, kz + 2.2), 0.08, 0.08)
    for k in range(3):
        ang = R(20 + 60 * k)
        beam(a, "Bark", (kx - 0.75 * math.cos(ang), ky - 0.6 * math.sin(ang), 0.2),
             (kx + 0.75 * math.cos(ang), ky + 0.6 * math.sin(ang), 0.2), 0.3, 0.3)
    a.cyl("Light", 0.45, 0.3, (kx, ky, 0.35), seg=8, smooth=False)   # braises
    lathe(a, "Iron", (kx, ky, kz), [(0.35, 0.0), (0.85, 0.2), (1.08, 0.75), (1.05, 1.45), (1.15, 1.55), (0.97, 1.55),
                                    (0.95, 1.4), (0.92, 0.75), (0.3, 0.12)], seg=12)
    a.cyl("Wine", 0.94, 0.06, (kx, ky, kz + 1.28), seg=12, smooth=False)
    beam(a, "Timber", (kx - 0.3, ky + 0.1, kz + 1.2), (kx - 0.9, ky + 0.6, kz + 2.6), 0.12, 0.12)
    # tasses sur le comptoir
    for x, key in ((-4.2, "Red"), (-3.6, "White"), (-3.0, "Red"), (1.2, "White"), (1.8, "Red")):
        a.cyl(key, 0.24, 0.42, (x, YF + 0.25, 3.85), seg=8)
        a.box(key, (0.08, 0.2, 0.26), (x + 0.3, YF + 0.25, 4.06))
    # etageres et bouteilles au fond
    for z in (3.6, 5.0):
        a.box("Timber", (7.0, 0.8, 0.18), (-2.0, YB + 0.8, z))
        for k in range(5):
            x = -3.9 + k * 1.1
            a.cyl("GlassDark", 0.2, 0.75, (x, YB + 0.75, z + 0.09), seg=6)
            a.cyl("GlassDark", 0.08, 0.35, (x, YB + 0.75, z + 0.84), seg=6)
    lantern(a, (-5.0, YB + 0.8, 5.09), 0.8)
    # tonneau-mange-debout et ardoise vierge, devant
    bx, byy = -5.9, 4.4
    lathe(a, "WoodLight", (bx, byy, 0.0), [(0.8, 0.0), (0.92, 1.1), (0.8, 2.2)], seg=10, smooth=True)
    for z in (0.35, 1.85):
        a.cyl("Iron", 0.88, 0.14, (bx, byy, z), seg=10)
    a.cyl("Red", 0.22, 0.4, (bx + 0.2, byy - 0.1, 2.2), seg=8)
    with Place(a, (-3.7, 5.2, 0.0), (0, 0, R(15))):
        for s_ in (-1, 1):
            beam(a, "Timber", (-0.75, s_ * 0.55, 0.08), (-0.75, 0.0, 2.6), 0.14, 0.14)
            beam(a, "Timber", (0.75, s_ * 0.55, 0.08), (0.75, 0.0, 2.6), 0.14, 0.14)
        rot = math.atan2(0.55, 2.6)
        a.box("PisteBlack", (1.3, 0.06, 1.5), (0, 0.33, 1.6), rot=(-rot, 0, 0))
        a.box("PisteBlack", (1.3, 0.06, 1.5), (0, -0.33, 1.6), rot=(rot, 0, 0))
    # congeres
    dome(a, "Snow", (-6.3, -5.2, 0.0), 0.7, 0.8, 0.6)
    dome(a, "SnowShade", (6.2, -5.1, 0.0), 0.8, 0.9, 0.5)
    dome(a, "Snow", (1.2, 5.4, 0.0), 0.9, 0.6, 0.35)
    s = finish(a)
    a.meta["Sign (Roblox, studs)"] = f"panneau `MET_Bld_MulledWine_A_Sign_WoodLight`, centre {rb((0 + s.x, YF + 0.32 + s.y, 7.25))}, 4,6 × 1,2 studs, face vers −Z (pignon)"
    a.meta["CounterFront (Roblox, studs)"] = f"client au comptoir : {rb((0 + s.x, YF + 1.5 + s.y, 0.0))} ; dessus du comptoir z = 3,85"
    a.meta["Cauldron (Roblox, studs)"] = f"centre de la surface du vin : {rb((kx + s.x, ky + s.y, kz + 1.34))} (vapeur éventuelle : ParticleEmitter posé par le code)"
