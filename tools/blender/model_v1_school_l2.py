# model_v1_school_l2.py : annexe de l'ecole niv. 2 (docs/design/CONTENU_V1.md §3.6, lot V1-6), 2 etapes empilees.
# Proprietaire : art-blender-artist. Meme methode que l'ecole (model_v1_school.py) : village_kit, boite commune `_Anchor`,
# etapes qui s'empilent sur le MEME pivot, collisions = Parts simples, reperes = Attachments (script de finition genere).
# Commande (src/shared/Config/V1Look.luau, SCHOOL_L2) : annexe posee DERRIERE l'ecole finie (+Z local, centre a 40 studs
# du pivot de l'ecole), emprise 40 x 28 studs (16 x 11,2 m), facade vers -Z comme l'ecole.
#   Etape 1 « 2e tapis et jardin des neiges » (MET_School_Annex_1) : dalle de neige damee 40 x 28, stries de damage,
#            butte des enfants (replat a 2 studs, pente de 13 %), 2e tapis roulant en caoutchouc (19 studs) qui monte la
#            butte, galerie d'arceaux, carters jaunes, haies de neige, jardin des neiges (bonhomme de neige, plots, cubes
#            de mousse, petit slalom, arche), panneau d'entree vierge, 2 lanternes.
#   Etape 2 « Club des moniteurs » (MET_School_Annex_2) : chalet bas blanc (enduit) et bleu (pignon, volets, porte peints
#            PaintBlue), toit a 30° enneige a pignon vers l'avant, auvent et enseigne vierge eclairee chaud, pastille du
#            pictogramme (comme l'ecole), cheminee, banc, ratelier de skis des moniteurs.
# Usage : blender --background --factory-startup --python tools/blender/model_v1_school_l2.py -- <racine> [--no-render]
# Repere COMMUN (studs, Blender) : origine = centre de l'emprise de l'annexe, au sol ; facade vers +Y Blender = -Z Roblox.
#   Roblox (x, y, z) = Blender (x, z, -y). Rien ne sort de l'emprise 40 x 28 (x de -20 a 20, y de -14 a 14).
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

HX, HY, TOP = 20.0, 14.0, 17.0
BOX = ((-HX, -HY, 0.0), (HX, HY, TOP))
SLAB = 0.8                                   # dessus de la dalle damee
# butte du jardin des neiges (sur la dalle) : dessus de x MX0 a MX1, talus de BANKW, haut HM
MX0, MX1, BANKW, HM = -17.4, -2.4, 2.4, 2.0
Y_FOOT, Y_PLAT, Y_BACK, Y_END = 7.5, -7.5, -12.0, -13.9
ROWS = [8.6, 7.5, 6.5, 5.0, 3.0, 0.5, -2.0, -4.5, -6.5, -7.5, -8.5, -10.0, -12.0, -12.7, -13.3, -13.9]
# 2e tapis (sur le bord droit de la butte)
CXC, HW = -4.8, 1.6
BY0, BY1 = 9.2, -9.6                          # bas (entree, cote facade) et haut (sur le replat)
# club des moniteurs
CX0, CX1, CYB, CYF = 1.5, 18.1, -12.6, -0.6
CCX, CCY = (CX0 + CX1) / 2, (CYB + CYF) / 2
HALF = (CX1 - CX0) / 2
FLOOR, BASE_TOP, EAVE = 1.6, 1.8, 9.6
PITCH, OV = 30.0, 1.1
TANP = math.tan(R(PITCH))

# Cle ajoutee (village_kit.VILLAGE_KEYS) : bois peint bleu des moniteurs
assert "PaintBlue" in K.PALETTE


def h_raw(y):
    if y >= Y_FOOT:
        return 0.0
    if y >= Y_PLAT:
        return HM * (Y_FOOT - y) / (Y_FOOT - Y_PLAT)
    if y >= Y_BACK:
        return HM
    if y >= Y_END:
        return HM * (y - Y_END) / (Y_BACK - Y_END)
    return 0.0


def h(y, r=1.2, n=16):
    """Profil adouci aux deux coudes de la pente ; talus arriere exact."""
    if y <= Y_BACK:
        return h_raw(y)
    return sum(h_raw(y - r + 2 * r * (i + 0.5) / n) for i in range(n)) / n


def roof_z(x):
    """Dessous du toit du club (faitage selon Y) au droit de x."""
    return EAVE + TANP * (HALF - abs(x - CCX))


# ------------------------------------------------------------------------------------------------ outils
def sweep(a, key, x0, x1, pts):
    """Boite balayee le long d'une polyligne (y, z_bas, z_haut), section de x0 a x1 (comme model_v1_beginner)."""
    b = a.bm(key)
    ring = []
    for y, zb, zt in pts:
        ring.append([b.verts.new(Vector(v)) for v in ((x0, y, zb), (x1, y, zb), (x1, y, zt), (x0, y, zt))])
    for i in range(len(ring) - 1):
        r0, r1 = ring[i], ring[i + 1]
        for k in range(4):
            j = (k + 1) % 4
            b.faces.new((r0[k], r0[j], r1[j], r1[k]))
    b.faces.new(ring[0])
    b.faces.new(list(reversed(ring[-1])))
    return [v for r in ring for v in r]


def arch(a, cx, cy, half, height, zb, seg=8, tube="White", band="FabricBlue"):
    """Arche legere des enfants (comme model_v1_beginner) : tube cintre, lests de fer, bandeau de toile."""
    pts = [Vector((cx - half * math.cos(math.pi * i / seg), cy, zb + height * math.sin(math.pi * i / seg))) for i in range(seg + 1)]
    for i in range(seg):
        a.beam(tube, tuple(pts[i]), tuple(pts[i + 1]), 0.22, 0.22)
    for sx in (-1, 1):
        a.bx("Iron", (cx + sx * half - 0.4, cy - 0.4, zb), (cx + sx * half + 0.4, cy + 0.4, zb + 0.35), bevel=0.04)
    ex, ztube = 0.6 * half, zb + 0.8 * height
    top = ztube - 0.3
    a.bx(band, (cx - ex, cy - 0.05, top - 0.8), (cx + ex, cy + 0.05, top))
    for sx in (-1, 1):
        a.beam("Iron", (cx + sx * ex, cy, top), (cx + sx * ex, cy, ztube + 0.05), 0.06, 0.06)


HEDGE_PROF = [(-0.5, 0.0), (-0.47, 0.45), (-0.36, 0.82), (-0.14, 1.0), (0.14, 1.0), (0.36, 0.82), (0.47, 0.45), (0.5, 0.0)]


def hedge(a, cols, name, axis, c, s0, s1, w=1.8, hh=1.6, z0=SLAB - 0.06):
    """Haie de neige taillee (profil arrondi extrude) de s0 a s1 le long de axis ("X" ou "Y") ; bouts arrondis."""
    prof = [(c + u * w, z0 + v * hh) for u, v in HEDGE_PROF]
    if axis == "X":
        a.prism_x("Snow", prof, s0, s1)
        for s in (s0, s1):
            a.uvsphere("Snow", 1.0, (s, c, z0 + 0.1), scale=(0.55 * w, 0.5 * w, 0.92 * hh), seg=8, rings=4)
        cols.add(name, (s0 - 0.5 * w, c - w / 2, 0), (s1 + 0.5 * w, c + w / 2, z0 + hh))
    else:
        a.prism_y("Snow", prof, s0, s1)
        for s in (s0, s1):
            a.uvsphere("Snow", 1.0, (c, s, z0 + 0.1), scale=(0.5 * w, 0.55 * w, 0.92 * hh), seg=8, rings=4)
        cols.add(name, (c - w / 2, s0 - 0.5 * w, 0), (c + w / 2, s1 + 0.5 * w, z0 + hh))


def snowman(a, x, y, z):
    """Bonhomme de neige des enfants : 3 boules, nez carotte, yeux et boutons de charbon, echarpe rouge, bras de bois."""
    for r, zz in ((1.05, 0.85), (0.78, 2.35), (0.55, 3.45)):
        a.uvsphere("Snow", r, (x, y, z + zz), seg=10, rings=6)
    a.cone("Orange", 0.11, 0.6, (x, y + 0.5, z + 3.5), rot=(R(-90), 0, 0), seg=6)
    for dx in (-0.2, 0.2):
        a.box("Iron", (0.1, 0.08, 0.1), (x + dx, y + 0.5, z + 3.68))
    for zz in (2.15, 2.55):
        a.box("Iron", (0.12, 0.08, 0.12), (x, y + 0.77, z + zz))
    a.cyl("Fabric", 0.6, 0.24, (x, y, z + 2.95), seg=10)
    a.beam("Fabric", (x + 0.3, y + 0.45, z + 3.05), (x + 0.45, y + 0.6, z + 2.3), 0.2, 0.06)
    for sx in (-1, 1):
        a.beam("Bark", (x + sx * 0.65, y, z + 2.5), (x + sx * 1.6, y + 0.1, z + 3.2), 0.08, 0.08)
    a.cyl("Iron", 0.3, 0.08, (x, y, z + 3.92), seg=8)                      # chapeau
    a.cyl("Iron", 0.22, 0.42, (x, y, z + 3.98), seg=8)


# ------------------------------------------------------------------------------------------------ etape 1
def build_annex1(a):
    cols, markers = V.Cols(), {}
    a.keep_normals.update({"SnowPack", "Groomed_SnowShade"})
    # dalle de neige damee 40 x 28 (bords arrondis)
    a.bx("SnowPack", (-HX, -HY, 0.0), (HX, HY, SLAB), bevel=0.3)
    # butte des enfants : rangees (y) x colonnes (pied du talus, epaulement, dessus), normales vers le haut
    b = a.bm("SnowPack")
    grid = []
    for y in ROWS:
        hh = h(y)
        edge = y >= ROWS[0] - 1e-6 or y <= Y_END + 1e-6
        top = SLAB + hh + 0.03
        foot = SLAB - 0.06
        zz = (lambda f: foot if edge or hh < 0.02 else foot + (top - foot) * f)
        prof = [(MX0 - BANKW, foot), (MX0 - 0.55 * BANKW, zz(0.5)), (MX0 - 0.15 * BANKW, zz(0.92)), (MX0 + 0.6, zz(1.0)),
                (MX1 - 0.6, zz(1.0)), (MX1 + 0.15 * BANKW, zz(0.92)), (MX1 + 0.55 * BANKW, zz(0.5)), (MX1 + BANKW, foot)]
        grid.append([b.verts.new(Vector((px, y, pz))) for px, pz in prof])
    for i in range(len(grid) - 1):
        r0, r1 = grid[i], grid[i + 1]
        for k in range(len(r0) - 1):
            b.faces.new((r0[k], r1[k], r1[k + 1], r0[k + 1]))
    # stries de damage sur la moitie droite (le club de l'etape 2 en couvre une partie)
    a.group = "Groomed"
    g = a.bm("SnowShade")
    for i in range(10):
        x = 1.2 + 1.9 * i
        y0, y1 = (-13.4, 11.4) if x < 17.5 else (-13.4, 0.6)
        z = SLAB + 0.03
        vs = [g.verts.new(Vector(p)) for p in ((x - 0.22, y1, z), (x - 0.22, y0, z), (x + 0.22, y0, z), (x + 0.22, y1, z))]
        g.faces.new(vs)
    a.group = None
    # 2e tapis roulant : bande de caoutchouc (piece Belt), bordures d'aluminium, bandeaux lumineux, carters jaunes
    ys = sorted(set([y for y in ROWS if BY1 <= y <= BY0] + [BY0, BY1, 9.2, 8.0, -9.0]), reverse=True)

    def sz(y):
        return SLAB + h(y) + 0.03

    a.group = "Belt"
    sweep(a, "Rubber", CXC - HW, CXC + HW, [(y, sz(y) + 0.02, sz(y) + 0.45) for y in ys])
    a.group = None
    for sx in (-1, 1):
        x0, x1 = sorted((CXC + sx * HW, CXC + sx * (HW + 0.45)))
        sweep(a, "Steel", x0, x1, [(y, sz(y) - 0.1, sz(y) + 0.8) for y in ys])
        a.group = "RailLight"
        lx0, lx1 = sorted((CXC + sx * (HW + 0.08), CXC + sx * (HW + 0.28)))
        sweep(a, "Light", lx0, lx1, [(y, sz(y) + 0.8, sz(y) + 0.87) for y in ys])
        a.group = None
    zb, zt = SLAB, SLAB + HM
    a.bx("Yellow", (CXC - HW - 0.6, BY0, zb - 0.05), (CXC + HW + 0.6, BY0 + 2.2, zb + 1.05), bevel=0.1)
    a.cyl("Yellow", 0.6, 2 * HW + 1.0, (CXC - HW - 0.5, BY0, zb + 0.45), rot=(0, R(90), 0), seg=10)
    a.bx("Rubber", (CXC - HW, BY0 + 2.2, zb), (CXC + HW, BY0 + 3.4, zb + 0.1))           # tapis d'embarquement
    a.bx("Yellow", (CXC - HW - 0.6, BY1 - 2.0, zt - 0.05), (CXC + HW + 0.6, BY1, zt + 1.05), bevel=0.1)
    a.cyl("Yellow", 0.6, 2 * HW + 1.0, (CXC - HW - 0.5, BY1, zt + 0.45), rot=(0, R(90), 0), seg=10)
    # pupitre (bas, a droite) et barre d'arret (haut, a hauteur d'enfant)
    px, py = CXC + HW + 2.4, BY0 + 1.2
    a.bx("Iron", (px - 0.4, py - 0.3, zb - 0.1), (px + 0.4, py + 0.3, zb + 2.6), bevel=0.05)
    a.bx("Yellow", (px - 0.5, py - 0.4, zb + 2.6), (px + 0.5, py + 0.4, zb + 2.82))
    a.bx("Red", (px - 0.16, py + 0.3, zb + 2.0), (px + 0.16, py + 0.44, zb + 2.32))
    a.bx("Snow", (px - 0.45, py - 0.35, zb + 2.82), (px + 0.45, py + 0.35, zb + 3.0), bevel=0.05, smooth=True)
    for sx in (-1, 1):
        a.cyl("Iron", 0.1, 2.6, (CXC + sx * (HW + 0.9), BY1 - 1.0, zt - 0.1), seg=6)
    a.beam("Yellow", (CXC - HW - 0.9, BY1 - 1.0, zt + 2.3), (CXC + HW + 0.9, BY1 - 1.0, zt + 2.3), 0.2, 0.2)
    # galerie de 4 arceaux sur le bas du tapis
    rr, seg = 2.3, 6
    apex = []
    for y in (7.6, 5.0, 2.4, -0.2):
        z0 = sz(y) + 0.5
        pts = [Vector((CXC - rr * math.cos(math.pi * i / seg), y, z0 + rr * math.sin(math.pi * i / seg))) for i in range(seg + 1)]
        for i in range(seg):
            a.beam("Steel", tuple(pts[i]), tuple(pts[i + 1]), 0.15, 0.15)
        for sx in (-1, 1):
            a.beam("Steel", (CXC + sx * rr, y, z0), (CXC + sx * (HW + 0.2), y, z0 + 0.3), 0.12, 0.12)
        apex.append(pts[seg // 2])
    for i in range(len(apex) - 1):
        a.beam("Steel", tuple(apex[i]), tuple(apex[i + 1]), 0.11, 0.11)
    # haies de neige (entree laissee libre au milieu de la facade, de x = -8,6 a 6,6)
    hedge(a, cols, "Hedge_1", "X", 12.7, -18.6, -9.6)
    hedge(a, cols, "Hedge_2", "X", 12.7, 13.4, 18.6)
    hedge(a, cols, "Hedge_3", "Y", 18.9, 2.2, 10.6)
    # jardin des neiges : bonhomme de neige, plots, cubes de mousse, petit slalom, arche au pied de la pente
    snowman(a, -16.6, 10.2, SLAB)
    cols.add("Snowman", (-17.7, 9.1, 0), (-15.5, 11.3, SLAB + 4.4))
    for i, x in enumerate((-13.2, -11.2, -9.2)):
        y = 10.6 + (0.4 if i % 2 else 0.0)
        a.cone("Orange", 0.42, 1.1, (x, y, SLAB), seg=8, rtop=0.08)
        a.cyl("White", 0.3, 0.2, (x, y, SLAB + 0.5), seg=8, caps=False)
        a.bx("Orange", (x - 0.5, y - 0.5, SLAB), (x + 0.5, y + 0.5, SLAB + 0.08))
    for (x, y, rz), key in (((-0.9, 3.6, 12), "PisteBlue"), ((-0.4, 5.4, -20), "Yellow"), ((0.6, 4.3, 35), "Red")):
        a.box(key, (1.2, 1.2, 1.2), (x, y, SLAB + 0.6), rot=(0, 0, R(rz)), bevel=0.15)
    a.box("PisteGreen", (1.1, 1.1, 1.1), (-0.5, 4.4, SLAB + 1.75), rot=(0, 0, R(5)), bevel=0.15)
    cols.add("Blocks", (-1.7, 2.8, 0), (1.4, 6.2, SLAB + 2.3))
    for i, (x, y) in enumerate(((-14.0, 2.4), (-10.0, -0.4), (-14.0, -3.2), (-10.0, -6.0))):
        z = SLAB + h(y)
        a.cyl("White", 0.07, 1.5, (x, y, z - 0.1), seg=5)
        a.uvsphere("PisteGreen" if i % 2 == 0 else "Yellow", 0.26, (x, y, z + 1.5), seg=8, rings=5)
    arch(a, -12.0, 6.2, 3.2, 4.4, SLAB + h(6.2) - 0.05)
    for sx in (-1, 1):
        cols.add(f"Arch{'R' if sx > 0 else 'L'}", (-12.0 + sx * 3.2 - 0.4, 5.8, 0), (-12.0 + sx * 3.2 + 0.4, 6.6, SLAB + h(6.2) + 0.3))
    # panneau d'entree (enseigne vierge « Jardin des neiges ») et lanternes de l'entree
    sx_, sy_ = 10.2, 12.9
    for dx in (-1.9, 1.9):
        a.bx("Timber", (sx_ + dx - 0.18, sy_ - 0.18, 0), (sx_ + dx + 0.18, sy_ + 0.18, 5.2), grain=(0, 0, 1))
    a.bx("Timber", (sx_ - 2.3, sy_ - 0.3, 5.2), (sx_ + 2.3, sy_ + 0.3, 5.5), grain=(1, 0, 0))
    a.bx("Snow", (sx_ - 2.25, sy_ - 0.35, 5.5), (sx_ + 2.25, sy_ + 0.35, 5.75), bevel=0.07, smooth=True)
    sc = V.sign_board(a, (sx_, sy_ + 0.1, 3.9), 3.4, 1.5, t=0.2, snow=False)
    markers["Sign"] = (sc, (0, 1, 0))
    a.cyl("White", 0.55, 0.1, (sx_, sy_ + 0.12, 2.5), rot=(R(-90), 0, 0), seg=12)
    a.cyl("PisteGreen", 0.42, 0.08, (sx_, sy_ + 0.22, 2.5), rot=(R(-90), 0, 0), seg=12)
    cols.add("SignPosts", (sx_ - 2.1, sy_ - 0.3, 0), (sx_ + 2.1, sy_ + 0.3, 5.5))
    for i, x in enumerate((-8.4, 7.0), start=1):
        a.cyl("Iron", 0.12, 5.6, (x, 12.9, 0.0), seg=6)
        a.cyl("Iron", 0.35, 0.3, (x, 12.9, 0.0), seg=6)
        markers[f"Lights_{i}"] = (V.lantern(a, (x, 12.9, 5.6), s=0.75), None)
        cols.add(f"LampPost_{i}", (x - 0.35, 12.55, 0), (x + 0.35, 13.25, 5.6))
    for c, s in (((-19.0, -6.0, SLAB - 0.1), (1.0, 3.0, 0.6)), ((16.0, 12.2, SLAB - 0.1), (1.6, 0.8, 0.5))):
        V.drift(a, c, s, sub=1)
    # reperes du tapis (repere de l'annexe) : bande, montee, file, sortie ; enfants et moniteur
    for i, y in enumerate((BY0, Y_FOOT, Y_PLAT, BY1)):
        markers[f"Belt_{i}"] = ((CXC, y, SLAB + h_raw(y) + 0.45), None)
    markers["RideStart"] = ((CXC, BY0 - 0.6, SLAB + 0.45), (0, -1, 0))
    markers["RideEnd"] = ((CXC, BY1 + 0.5, SLAB + HM + 0.45), (0, -1, 0))
    markers["Exit"] = ((CXC - 4.0, BY1 - 0.6, SLAB + HM), (-1, 0, 0))
    for i, y in enumerate((BY0 + 3.8, BY0 + 5.0), start=1):
        markers[f"Queue_{i}"] = ((CXC, y, SLAB), (0, -1, 0))
    markers["Lights_3"] = ((CXC, BY0 + 1.1, zb + 1.8), None)
    markers["Lights_4"] = ((CXC, BY1 - 1.0, zt + 1.8), None)
    for i, (x, y) in enumerate(((-12.5, 4.5), (-11.0, -2.0), (-14.0, -9.5), (-11.6, 10.0)), start=1):
        markers[f"Kids_{i}"] = ((x, y, SLAB + h(y)), (0, 1, 0))
    markers["Instructor"] = ((-7.6, 9.4, SLAB), (-1, 0, 0))
    markers["Entrance"] = ((-1.0, 13.2, SLAB), (0, -1, 0))
    V.anchor(a, *BOX)
    # collisions : dalle, butte (replat, pente, talus), tapis, carters, pupitre
    cols.add("Slab", (-HX, -HY, 0), (HX, HY, SLAB))
    th = 1.0
    cols.add("MoundTop", (MX0 - 0.6, Y_BACK, SLAB + HM - th), (MX1 + 0.6, Y_PLAT, SLAB + HM))
    ang = math.atan(HM / (Y_FOOT - Y_PLAT))
    ln = math.hypot(Y_FOOT - Y_PLAT, HM)
    n = Vector((0.0, math.sin(ang), math.cos(ang)))
    mid = Vector(((MX0 + MX1) / 2, (Y_FOOT + Y_PLAT) / 2, SLAB + HM / 2))
    cols.add_c("MoundSlope", tuple(mid - n * th / 2), (MX1 - MX0 + 1.2, ln, th), rotx=-ang)
    bang = math.atan2(HM, Y_BACK - Y_END)
    nb = Vector((0, -math.sin(bang), math.cos(bang)))
    c = Vector(((MX0 + MX1) / 2, (Y_BACK + Y_END) / 2, SLAB + HM / 2)) - nb * th / 2
    cols.add_c("MoundBack", tuple(c), (MX1 - MX0 + 1.2, math.hypot(HM, Y_BACK - Y_END), th), rotx=bang)
    for sx, xe in ((-1, MX0), (1, MX1)):
        p_in, p_out = Vector((xe, 0, HM)), Vector((xe + sx * BANKW, 0, 0))
        sbang = math.atan2(HM, BANKW)
        nbb = Vector((sx * math.sin(sbang), 0, math.cos(sbang)))
        cc = (p_in + p_out) / 2 - nbb * th / 2
        cols.add_c(f"Mound{'R' if sx > 0 else 'L'}", (cc.x, (Y_BACK + Y_PLAT) / 2, cc.z + SLAB),
                   ((p_out - p_in).length, Y_PLAT - Y_BACK, th), roty=sx * sbang)
    tb = 0.5
    segs = [(BY0, Y_FOOT, 0.0), (Y_FOOT, Y_PLAT, ang), (Y_PLAT, BY1, 0.0)]
    for i, (y0, y1, an) in enumerate(segs, start=1):
        h0, h1 = h_raw(y0), h_raw(y1)
        lnb = math.hypot(y0 - y1, h1 - h0)
        nn = Vector((0.0, math.sin(an), math.cos(an)))
        m = Vector((CXC, (y0 + y1) / 2, SLAB + (h0 + h1) / 2 + 0.45)) - nn * tb / 2
        cols.add_c(f"Belt_{i}", tuple(m), (2 * HW, lnb, tb), rotx=-an)
        for sx in (-1, 1):
            cols.add_c(f"Kerb{'R' if sx > 0 else 'L'}_{i}", tuple(m + Vector((sx * (HW + 0.22), 0, 0.2))), (0.45, lnb, tb + 0.4),
                       rotx=-an)
    cols.add("HousingBottom", (CXC - HW - 0.6, BY0, 0), (CXC + HW + 0.6, BY0 + 2.2, zb + 1.05))
    cols.add("HousingTop", (CXC - HW - 0.6, BY1 - 2.0, 0), (CXC + HW + 0.6, BY1, zt + 1.05))
    cols.add("Console", (px - 0.5, py - 0.4, 0), (px + 0.5, py + 0.4, zb + 2.82))
    return dict(cols=cols, markers=markers, expect=(40.0, TOP, 28.0), attrs={"Stage": 1},
                groups_doc=["Dalle de neige damée `MET_School_Annex_1_SnowPack` 40 × 28 studs (0,8 stud, bords arrondis) et "
                            "**butte des enfants** (même pièce) : replat à 2 studs au fond à gauche, pente régulière de 13 % "
                            "sur 15 studs vers la façade, talus de neige ; stries de damage `MET_School_Annex_1_Groomed_SnowShade` "
                            "sur la moitié droite (le club de l'étape 2 en couvre une partie).",
                            "**2e tapis roulant** qui monte la butte (19 studs, 3,2 de large, comme le placeholder) : bande "
                            "`MET_School_Annex_1_Belt_Rubber`, bordures d'aluminium, bandeaux `MET_School_Annex_1_RailLight_Light`, "
                            "carters jaunes en bas et en haut, tapis d'embarquement, pupitre à bouton d'arrêt, barre d'arrêt "
                            "à hauteur d'enfant, galerie de 4 arceaux. Mêmes repères et mêmes collisions que `MET_School_Carpet_A` "
                            "(`Belt_0..3`, Parts `Belt_1..3`) : `V1Service.driveBelt` peut s'y appliquer tel quel.",
                            "**Haies de neige** taillées (3 haies, 1,6 stud de haut) : entrée libre au milieu de la façade.",
                            "**Jardin des neiges** : bonhomme de neige (écharpe rouge, chapeau, nez carotte), 3 plots orange, "
                            "4 cubes de mousse empilés (bleu, jaune, rouge, vert), petit slalom de 4 piquets à boule, arche "
                            "légère à bandeau bleu au pied de la pente ; panneau d'entrée à enseigne vierge "
                            "`MET_School_Annex_1_Sign_WoodLight` (3,4 × 1,5 studs, repère `Sign`, SurfaceGui « Jardin des "
                            "neiges ») et pastille verte ; 2 lanternes sur poteau à l'entrée (`Lights_1`, `Lights_2`).",
                            "Repères : `RideStart`, `RideEnd` (LookVector = sens de montée), `Exit`, `Queue_1`, `Queue_2`, "
                            "`Lights_3`, `Lights_4` (carters), `Kids_1` à `Kids_4` (enfants : butte, slalom, plots), "
                            "`Instructor` (au pied du tapis), `Entrance` (entrée entre les haies)."])


# ------------------------------------------------------------------------------------------------ etape 2
def build_annex2(a):
    cols, markers = V.Cols(), {}
    # soubassement de pierre (traverse la dalle), lisse, murs enduits blancs, poteaux d'angle, sabliere
    a.bx("Stone", (CX0 - 0.15, CYB - 0.15, 0.0), (CX1 + 0.15, CYF + 0.15, BASE_TOP))
    a.bx("Timber", (CX0 - 0.1, CYB - 0.1, BASE_TOP), (CX1 + 0.1, CYF + 0.1, BASE_TOP + 0.35), grain=(1, 0, 0))
    a.bx("Plaster", (CX0, CYB, BASE_TOP + 0.35), (CX1, CYF, EAVE - 0.4))
    for x in (CX0, CX1):
        for y in (CYB, CYF):
            a.bx("WoodDark", (x - 0.3, y - 0.3, BASE_TOP + 0.35), (x + 0.3, y + 0.3, EAVE - 0.4), grain=(0, 0, 1))
    a.bx("Timber", (CX0 - 0.2, CYB - 0.2, EAVE - 0.4), (CX1 + 0.2, CYF + 0.2, EAVE), grain=(1, 0, 0))
    # toit a 30°, pignon bleu vers la facade, neige, rives blanches, glacons
    ridge = a.gable_roof(CX1 - CX0, CYF - CYB, EAVE, PITCH, overhang=OV, thick=0.5, snow=0.9, ridge_axis="Y", cx=CCX, cy=CCY,
                         roof_key="Roof", snow_key="Snow", gable_key="PaintBlue")
    eave_z = EAVE - TANP * OV
    for yy in (CYF + OV - 0.12, CYB - OV + 0.12):
        for s in (-1, 1):
            a.beam("White", (CCX + s * (HALF + OV), yy, eave_z + 0.22), (CCX, yy, roof_z(CCX) + 0.22), 0.22, 0.5)
    for s in (-1, 1):
        V.icicles_y(a, CYB - OV + 0.4, CYF + OV - 0.4, CCX + s * (HALF + OV - 0.2), eave_z + 0.05, 9, hmax=1.0, seed=s * 1.7)
    # facade : porte bleue, 2 fenetres a volets bleus ouverts ; cotes et arriere : fenetres a volets
    V.door(a, "F", CYF, CCX, 3.0, 7.0, z0=FLOOR, leaf="PaintBlue", frame="White", step=True)
    for x in (CCX - 5.0, CCX + 5.0):
        V.window(a, "F", CYF, x, 3.6, 2.6, 4.0, frame="White", sill="Stone", shutters=(None, True), shutter_key="PaintBlue")
    for face, plane in (("L", CX0), ("R", CX1)):
        for s in (CCY - 3.0, CCY + 3.0):
            V.window(a, face, plane, s, 3.8, 2.4, 3.6, frame="White", sill="Stone", shutters=(None, True), shutter_key="PaintBlue")
    for x in (CCX - 4.0, CCX + 4.0):
        V.window(a, "B", CYB, x, 3.8, 2.4, 3.6, frame="White", sill="Stone", shutters=(None, True), shutter_key="PaintBlue")
    # auvent au-dessus de la porte, enseigne vierge eclairee chaud (bandeau lumineux et 2 lampes col-de-cygne)
    ax0, ax1, ay1, az = CCX - 2.6, CCX + 2.6, CYF + 2.2, 9.05
    for sx in (-1, 1):
        a.beam("Timber", (CCX + sx * 2.3, CYF + 0.1, az - 1.4), (CCX + sx * 2.3, ay1 - 0.3, az - 0.05), 0.22, 0.22)
    a.bx("Timber", (ax0, CYF, az - 0.25), (ax1, ay1, az), grain=(0, 1, 0))
    a.bx("Roof", (ax0 - 0.1, CYF, az), (ax1 + 0.1, ay1 + 0.1, az + 0.18))
    a.bx("Snow", (ax0, CYF + 0.1, az + 0.18), (ax1, ay1, az + 0.45), bevel=0.08, smooth=True)
    sc = V.sign_board(a, (CCX, ay1 - 0.15, az + 1.15), 6.4, 1.3, t=0.22, snow=True)
    markers["Sign"] = (sc, (0, 1, 0))
    a.bx("Light", (CCX - 3.1, ay1 - 0.05, az + 0.42), (CCX + 3.1, ay1 + 0.1, az + 0.5))           # bandeau chaud sous l'enseigne
    for dx in (-2.2, 2.2):
        a.beam("Iron", (CCX + dx, ay1 - 0.3, az + 1.8), (CCX + dx, ay1 - 0.3, az + 2.3), 0.08, 0.08)
        a.beam("Iron", (CCX + dx, ay1 - 0.3, az + 2.3), (CCX + dx, ay1 + 0.6, az + 2.3), 0.08, 0.08)
        a.cone("Iron", 0.3, 0.3, (CCX + dx, ay1 + 0.6, az + 2.0), seg=6, rtop=0.08)
        a.box("Light", (0.3, 0.3, 0.08), (CCX + dx, ay1 + 0.6, az + 2.02))
    a.cyl("Light", 0.25, 0.08, (CCX, CYF + 1.1, az - 0.33), seg=6)                                  # plafonnier de l'auvent
    markers["Lights_1"] = ((CCX, ay1 + 0.6, az + 1.6), None)
    markers["Lights_2"] = ((CCX, CYF + 1.1, az - 0.8), None)
    markers["Lights_3"] = ((CCX, CYF - 2.0, 5.5), None)
    # pastille du pictogramme dans le pignon (comme MET_School_Building_3)
    gy = CYF + 0.02
    g = a.group
    a.group = "Picto"
    a.cyl("White", 0.85, 0.1, (CCX, gy + 0.26, 12.3), rot=(R(-90), 0, 0), seg=14)
    a.group = g
    a.cyl("White", 1.05, 0.16, (CCX, gy + 0.1, 12.3), rot=(R(-90), 0, 0), seg=14)
    markers["Picto"] = ((CCX, gy + 0.36, 12.3), (0, 1, 0))
    # cheminee sur le versant gauche
    markers["Smoke_1"] = (V.chimney(a, CCX - 4.2, CCY - 2.5, roof_z(CCX - 4.2) - 0.8, roof_z(CCX - 4.2) + 1.6, w=1.5), None)
    # banc sous la fenetre gauche, ratelier de skis des moniteurs a droite
    a.bx("WoodLight", (CX0 + 1.1, CYF + 0.4, SLAB + 1.3), (CX0 + 5.3, CYF + 1.5, SLAB + 1.55), grain=(1, 0, 0))
    for xx in (CX0 + 1.5, CX0 + 4.9):
        a.bx("Timber", (xx - 0.18, CYF + 0.6, SLAB - 0.05), (xx + 0.18, CYF + 1.3, SLAB + 1.3))
    a.bx("WoodLight", (CX0 + 1.1, CYF + 0.15, SLAB + 1.55), (CX0 + 5.3, CYF + 0.4, SLAB + 2.9), grain=(1, 0, 0))
    rx0, rx1, ry = CCX + 3.4, CCX + 7.4, CYF + 1.4
    for xx in (rx0, rx1):
        a.bx("WoodLight", (xx - 0.15, ry - 0.45, SLAB - 0.05), (xx + 0.15, ry + 0.45, SLAB + 3.2), grain=(0, 0, 1))
    a.bx("WoodLight", (rx0 - 0.2, ry - 0.15, SLAB + 2.9), (rx1 + 0.2, ry + 0.15, SLAB + 3.2), grain=(1, 0, 0))
    a.bx("WoodLight", (rx0 - 0.2, ry + 0.05, SLAB + 0.9), (rx1 + 0.2, ry + 0.3, SLAB + 1.1), grain=(1, 0, 0))
    for i, key in enumerate(("PisteBlue", "PisteBlue", "White", "PisteBlue")):
        x = rx0 + 0.5 + i * 0.95
        for dx in (-0.13, 0.13):
            a.beam(key, (x + dx, ry + 0.5, SLAB), (x + dx * 0.6, ry - 0.05, SLAB + 4.6), 0.22, 0.06)
    # neige au pied des murs
    for c, s in (((CX0 - 0.6, CYB + 2.0, SLAB - 0.1), (0.9, 2.6, 0.7)), ((CX1 + 0.5, CYB + 3.0, SLAB - 0.1), (0.8, 3.0, 0.7)),
                 ((CCX, CYB - 0.6, SLAB - 0.1), (3.0, 0.8, 0.6))):
        V.drift(a, c, s, sub=1)
    markers["Door"] = ((CCX, CYF + 3.0, SLAB), (0, 1, 0))
    markers["Instructor_1"] = ((CCX - 2.6, CYF + 3.4, SLAB), (0, 1, 0))
    markers["Instructor_2"] = ((CCX + 5.4, CYF + 3.2, SLAB), (-1, 0, 0))
    V.anchor(a, *BOX)
    cols.add("Body", (CX0 - 0.15, CYB - 0.15, 0), (CX1 + 0.15, CYF + 0.15, EAVE))
    cols.add("Roof", (CX0 - OV, CYB - OV, EAVE), (CX1 + OV, CYF + OV, ridge - 1.0))
    cols.add("Step", (CCX - 2.0, CYF, 0), (CCX + 2.0, CYF + 1.4, FLOOR))
    cols.add("Canopy", (ax0, CYF, az - 0.25), (ax1, ay1, az + 1.9))
    cols.add("Bench", (CX0 + 1.1, CYF + 0.15, 0), (CX0 + 5.3, CYF + 1.5, SLAB + 2.9))
    cols.add("SkiRack", (rx0 - 0.2, ry - 0.45, 0), (rx1 + 0.2, ry + 0.5, SLAB + 4.6))
    return dict(cols=cols, markers=markers, expect=(40.0, TOP, 28.0), attrs={"Stage": 2},
                groups_doc=["**Club des moniteurs** : chalet bas de 16,6 × 12 studs au fond à droite (sur la dalle de l'étape 1, "
                            "hors de la butte et du tapis), soubassement de pierre, murs enduits **blancs** (`Plaster`), "
                            "poteaux d'angle et sablière de bois, toit d'ardoise à 30° enneigé à **pignon bleu** vers la façade "
                            "(nouvelle clé `PaintBlue` #2F6FD6 Wood, bois peint aux couleurs des moniteurs, Art Bible §29), "
                            "rives blanches, glaçons.",
                            "Porte bleue de 7 studs sur une marche, fenêtres à **volets bleus** ouverts, vitres chaudes.",
                            "**Enseigne vierge** `MET_School_Annex_2_Sign_WoodLight` (6,4 × 1,3 studs, face vers −Z) posée "
                            "sur l'auvent de la porte, bandeau lumineux chaud dessous et 2 lampes col-de-cygne (`Lights_1`) : "
                            "repère `Sign`, SurfaceGui « Club des moniteurs » posé par le jeu ; plafonnier de l'auvent "
                            "(`Lights_2`), lumière intérieure `Lights_3`.",
                            "Pastille `MET_School_Annex_2_Picto_White` dans le pignon (repère `Picto`), comme l'école ; "
                            "cheminée (`Smoke_1`) ; banc, râtelier de 4 paires de skis des moniteurs (bleu et blanc) ; "
                            "`Door`, `Instructor_1`, `Instructor_2`."])


# ------------------------------------------------------------------------------------------------ rendu
def import_fbx(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=path, axis_forward="-Z", axis_up="Y")
    return [o for o in bpy.data.objects if o not in before]


def render(sc, built, mdir):
    s1, s2 = (b["objs"] for b in built)
    V.apply_preview_materials(root, s1 + s2)
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    ref = V.person(extra, -4.8, 13.4)
    paths = []
    mn, mx = (-20, -14, 0), (20, 14, 16)
    for tag, show1, show2 in (("etape1", True, False), ("etape2_seule", False, True), ("empilees", True, True)):
        for o in s1:
            o.hide_render = not show1
        for o in s2:
            o.hide_render = not show2
        paths += V.render_views(root, sc, mn, mx, [(tag, (0.55, 1.0, 0.5), 40)], os.path.join(mdir, "school_l2_tmp"),
                                res=(760, 620), zoom=1.3)
    paths += V.render_views(root, sc, mn, mx, [("vue55", (0.35, 0.6, 1.0), 40), ("arriere", (-0.75, -0.9, 0.5), 40)],
                            os.path.join(mdir, "school_l2_tmp"), res=(760, 620), zoom=1.3)
    V.composite_row(paths, os.path.join(mdir, "school_l2_sheet.png"))
    # contexte : l'ecole finie (etapes 1 a 3, sans echafaudage) a 40 studs devant l'annexe (+Y Blender = -Z Roblox)
    bdir = os.path.join(root, "assets", "models", "v1")
    temp = []
    for f in ("school_1", "school_2", "school_3"):
        objs = import_fbx(os.path.join(bdir, f + ".fbx"))
        for o in objs:
            o.matrix_world = K.mat4((0.0, 40.0 * V.U, 0.0)) @ o.matrix_world
            if "_Worksite_" in o.name:
                o.hide_render = True
        temp += objs
    V.apply_preview_materials(root, [o for o in temp if o.type == "MESH"])
    for o in ref:
        o.hide_render = True
    cpaths = V.render_views(root, sc, (-24, -14, 0), (24, 60, 26), [("contexte", (1.0, -0.35, 0.6), 40),
                                                                      ("contexte55", (0.45, -0.55, 1.0), 40)],
                            os.path.join(mdir, "school_l2_tmp"), res=(900, 640), zoom=1.25)
    V.composite_row(cpaths, os.path.join(mdir, "school_l2_context.png"))
    for o in temp:
        bpy.data.objects.remove(o, do_unlink=True)
    return ["assets/models/v1/school_l2_sheet.png", "assets/models/v1/school_l2_context.png"]


FICHE = dict(
    intro=["Commande : `docs/design/CONTENU_V1.md` §3.6 (école niv. 2 : « 2e tapis et jardin des neiges », puis « Club des "
           "moniteurs ») et `src/shared/Config/V1Look.luau`, bloc `SCHOOL_L2` (lot V1-6) : **annexe** posée derrière l'école "
           "finie (+Z local, centre à 40 studs du pivot de l'école, 6 studs d'écart), emprise **40 × 28 studs** (16 × 11,2 m), "
           "façade vers −Z comme l'école. Noms attendus par le code : `School/MET_School_Annex_1` et `_2` (les boîtes grises "
           "de repli disparaissent dès que `ReplicatedStorage.MET_Assets.School` contient ces Models). Aucun texte, aucune "
           "marque.", "",
           "Les deux étapes partagent la boîte `_Anchor` (40 × 17 × 28 studs) : même `FinishImport`, **même pivot** (centre de "
           "l'emprise, au sol) ; elles s'empilent sans rien remplacer (le club est posé sur la dalle de l'étape 1, dans une "
           "zone laissée libre). Planche `school_l2_sheet.png` : étape 1 seule, étape 2 seule, étapes empilées (même angle), "
           "vue de la caméra de construction (55°), arrière ; silhouette rouge = avatar de 5 studs. Planche "
           "`school_l2_context.png` : l'annexe derrière l'école finie (FBX de `MET_School_Building_1..3` posés à 40 studs)."],
    sections=[("Écarts avec les boîtes de repli (`V1Look.SCHOOL_L2`)", [
        "- Les boîtes grises donnent l'emprise et les volumes ; le modèle les respecte (dalle 40 × 28, tapis de 3,2 × 19 "
        "studs à x = −4,8 au lieu de −8, club de 16,6 × 12 studs, 16 studs au sommet de la cheminée, au lieu de 22 × 8,4 × 16 + toit) mais **déplace la "
        "haie de neige** : la boîte `box(10, 1.5, -4, 14, 1.6, 4)` est sous le club (boîte `box(5, 5, 4, …)`), les haies "
        "sont donc sur le pourtour (devant à gauche, devant à droite, côté droit) et le club est au fond à droite "
        "(x de 1,5 à 18,1, z Roblox de 0,6 à 12,6). Aucun changement de code nécessaire : seules les pièces nommées comptent.",
        "- Le tapis monte une **petite butte** (2 studs, 13 %) au lieu d'être à plat : un tapis d'enfants sert à remonter "
        "une pente douce. Si le code veut le faire tourner : `driveBelt(piece)` sur `MET_School_Annex_1` (Parts `Belt_1..3`, "
        "repères `Belt_0..3`, comme `MET_School_Carpet_A`)."]),
        ("Emplacement", [
            "- `School_B` (cran 12) : l'annexe déborde de 1,6 m la zone Building, sur la bande plate du village "
            "(commentaire de `V1Look`). La dalle (0,8 stud) et le soubassement du club descendent jusqu'au sol du modèle "
            "(y = 0) : `Footings.TryApply` comble un éventuel vide de pente comme pour les autres bâtiments V1."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` (textures PBR déjà envoyées) ; enduit `Plaster` et bois "
            "peint `PaintBlue` sans texture ; occlusion ambiante non cuite.",
            "Nouvelle clé `PaintBlue` (#2F6FD6, Wood) : absente de la copie Studio d'ApplyPalette, posée par le script de "
            "finition (table `EXTRA`).",
            "Collisions approchées : la pente de la butte est une plaque inclinée, ses talus latéraux ne sont collisionnés "
            "que le long du replat (un avatar qui marche sur le talus le long de la pente peut s'enfoncer de quelques "
            "dixièmes de stud).",
            "Pas d'intérieur : le club ne se visite pas (vitres chaudes, `Lights_3`)."])


V.run_pipeline(root, "model_v1_school_l2.py", "school_l2", "École niv. 2, annexe (`MET_School_Annex_1`, `_2`)",
               [dict(name="MET_School_Annex_1", builder=build_annex1, folder="School", budget=4500, file="school_l2_1"),
                dict(name="MET_School_Annex_2", builder=build_annex2, folder="School", budget=4000, file="school_l2_2")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="annexe de l'école niv. 2",
               category="v1", fiche_prefix="import-v1", finish_prefix="finish_v1")
