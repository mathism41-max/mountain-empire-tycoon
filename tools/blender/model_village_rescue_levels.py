# model_village_rescue_levels.py : poste de secours du village, NIVEAUX 2 et 3 (le modele actuel `MET_Village_Rescue`
# devient le niveau 1). Proprietaire : art-blender-artist. Demande du Studio Director (2026-12-08) : « plus grand, plus
# beau, realiste stylise », meme logique que la location (un modele complet par niveau qui REMPLACE le precedent, meme
# pivot ; Config/Buildings `levelAssets`) et que la buvette (versions, meme pivot).
#  - niv. 2 `MET_Village_Rescue_2` « poste agrandi » : chalet a etage pignon sur rue (rez rouge, etage et pignon en bois,
#    balcon), garage de la motoneige, abri de la barquette, croix sur le pignon ET pastille sur le toit ; 28 x 22 studs.
#  - niv. 3 `MET_Village_Rescue_3` « centre de secours » : chalet plus haut, garage a deux portes, tour de guet vitree
#    avec manche a air, abri et niche du chien d'avalanche ; 32 x 24 studs.
# Repere (studs, Blender) : origine = centre de l'emprise, au sol ; facade (rue) vers +Y Blender = -Z Roblox. La facade
# reste sur la MEME ligne que le niv. 1 (y = 3,4) : le batiment grandit vers l'arriere et sur les cotes. Boite `_Anchor`
# symetrique (pivot de FinishImport = origine). Aucun texte (enseigne vierge `_Sign`), aucun embleme officiel.
# Usage : blender --background --factory-startup --python tools/blender/model_village_rescue_levels.py -- <racine> [--no-render]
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
YF = 3.4                                   # ligne de facade commune aux 3 niveaux
BOXES = {2: ((-14.0, -11.0, 0.0), (14.0, 11.0, 22.0)), 3: ((-16.0, -12.0, 0.0), (16.0, 12.0, 30.0))}


# ------------------------------------------------------------------------------------------------ pieces
def double_door(a, dx, w=4.6, h=6.8, z0=0.5):
    V.fbox(a, "White", "F", YF, dx - w / 2 - 0.3, dx + w / 2 + 0.3, 0.0, 0.18, z0, z0 + h + 0.4)
    for s0, s1 in ((dx - w / 2, dx - 0.04), (dx + 0.04, dx + w / 2)):
        V.fbox(a, "Timber", "F", YF, s0, s1, 0.18, 0.3, z0, z0 + h, grain="z")
        V.fbox(a, "Glass", "F", YF, s0 + 0.4, s1 - 0.4, 0.3, 0.33, z0 + h * 0.55, z0 + h - 0.5)
        hx = (s0 + s1) / 2 + (0.75 if s0 > dx else -0.75)
        V.fbox(a, "Iron", "F", YF, hx - 0.1, hx + 0.1, 0.3, 0.48, z0 + h * 0.42, z0 + h * 0.42 + 0.9)
    V.fbox(a, "Concrete", "F", YF, dx - w / 2 - 0.6, dx + w / 2 + 0.6, 0.0, 1.8, 0.0, z0, bevel=0.04)


def garage_door(a, face_y, gx, w, h):
    """Porte sectionnelle en bois (lames horizontales, rang de hublots eclaires) dans un mur de facade y = face_y."""
    V.fbox(a, "White", "F", face_y, gx - w / 2 - 0.3, gx + w / 2 + 0.3, 0.0, 0.16, 0.0, h + 0.3)
    V.fbox(a, "WoodLight", "F", face_y, gx - w / 2, gx + w / 2, 0.16, 0.26, 0.0, h)
    for k in (0.25, 0.5, 0.85):
        V.fbox(a, "Timber", "F", face_y, gx - w / 2, gx + w / 2, 0.26, 0.34, h * k - 0.07, h * k + 0.07)
    V.fbox(a, "Glass", "F", face_y, gx - w / 2 + 0.4, gx + w / 2 - 0.4, 0.26, 0.3, h * 0.62, h * 0.76)
    for f in (-0.25, 0.0, 0.25):
        x = gx + f * (w - 0.8)
        V.fbox(a, "Timber", "F", face_y, x - 0.08, x + 0.08, 0.26, 0.36, h * 0.62, h * 0.76, grain="z")


def flood(a, gx, face_y, z):
    """Projecteur du garage (coffret de fer, verre chaud). Renvoie le centre de la lumiere."""
    a.bx("Iron", (gx - 0.5, face_y, z), (gx + 0.5, face_y + 0.7, z + 0.45))
    a.bx("Light", (gx - 0.38, face_y + 0.25, z - 0.08), (gx + 0.38, face_y + 0.62, z + 0.02))
    return (gx, face_y + 0.45, z - 0.1)


def sled(a, bx, by, L=3.5, key="Red"):
    """Barquette de secours sur patins (le long de Y), couverture pliee, brancards."""
    a.hull(key, [(bx + sx * w, by + sy * l, z) for sx in (-1, 1) for sy in (-1, 1)
                 for (w, l, z) in ((0.75, L - 0.5, 0.25), (1.15, L, 1.2))])
    a.bx("FabricCream", (bx - 0.8, by - 1.6, 1.0), (bx + 0.8, by + 0.6, 1.35), bevel=0.08)
    for sx in (-1, 1):
        a.beam("Iron", (bx + sx * 0.9, by + L - 0.1, 1.2), (bx + sx * 0.9, by + L + 2.0, 1.9), 0.1, 0.1)
        a.bx("Iron", (bx + sx * 0.7 - 0.06, by - L + 0.4, 0), (bx + sx * 0.7 + 0.06, by + L - 0.4, 0.25))


def stretcher(a, face, plane, s, key="Orange"):
    """Brancard (cadre d'acier, toile orange) dresse contre un mur."""
    for ds in (-0.9, 0.9):
        a.beam("Steel", tuple(V.wp(face, plane, s + ds, 0.25, 0.0)), tuple(V.wp(face, plane, s + ds, 0.8, 6.4)), 0.14, 0.14)
    a.hull(key, [tuple(V.wp(face, plane, s + ds, p, z)) for ds in (-0.8, 0.8) for p, z in ((0.32, 0.6), (0.75, 6.0))
                 for _ in (0,)] + [tuple(V.wp(face, plane, s, 0.6, 3.3))])


def skis(a, x, y_wall, key="PisteRed"):
    for dx in (-0.17, 0.17):
        a.beam(key, (x + dx, y_wall + 1.0, 0.0), (x + dx * 0.7, y_wall + 0.3, 6.2), 0.3, 0.08)


def bench(a, cols, name, x0, x1, y0):
    a.bx("WoodLight", (x0, y0, 1.5), (x1, y0 + 0.9, 1.75), grain=(1, 0, 0))
    a.bx("WoodLight", (x0, y0 - 0.05, 1.9), (x1, y0 + 0.15, 3.0), grain=(1, 0, 0))
    for x in (x0 + 0.3, x1 - 0.3):
        a.bx("Timber", (x - 0.15, y0 + 0.1, 0.0), (x + 0.15, y0 + 0.8, 1.5), grain=(0, 0, 1))
    cols.add(name, (x0, y0, 0.0), (x1, y0 + 0.9, 1.75))


def pastille_roof(a, cx, cy, hw, eave, pitch, th, sn, r):
    """Disque rouge cercle de blanc et croix blanche (groupe Cross) dans le plan du pan +X d'un toit faitage selon Y."""
    p = R(pitch)
    u = hw * 0.48
    nrm = Vector((math.sin(p), 0, math.cos(p)))
    top = eave + math.tan(p) * (hw - u) + (th + sn) / math.cos(p)
    c = Vector((cx + u, cy, top)) - nrm * 0.12
    a.cyl("Red", r, 0.3, tuple(c), rot=(0, p, 0), seg=16)
    a.cyl("White", r + 0.25, 0.2, tuple(c - nrm * 0.05), rot=(0, p, 0), seg=16)
    g = a.group
    a.group = "Cross"
    cc = c + nrm * 0.36
    a.box("White", (r * 1.25, r * 0.38, 0.14), tuple(cc), rot=(0, p, 0))
    a.box("White", (r * 0.38, r * 1.25, 0.14), tuple(cc), rot=(0, p, 0))
    a.group = g
    return tuple(cc + nrm * 1.5)


def pastille_gable(a, cx, zc, r):
    """Disque et croix sur le pignon de facade (face +Y)."""
    a.cyl("White", r + 0.22, 0.16, (cx, YF + 0.02, zc), rot=(-R(90), 0, 0), seg=16)
    a.cyl("Red", r, 0.28, (cx, YF + 0.02, zc), rot=(-R(90), 0, 0), seg=16)
    g = a.group
    a.group = "Cross"
    a.box("White", (r * 1.25, 0.12, r * 0.38), (cx, YF + 0.34, zc))
    a.box("White", (r * 0.38, 0.12, r * 1.25), (cx, YF + 0.34, zc))
    a.group = g
    return (cx, YF + 1.5, zc)


# ------------------------------------------------------------------------------------------------ batiment
def build_rescue(a, lvl):
    L3 = lvl == 3
    cols, markers = V.Cols(), {}
    X0, X1 = (-13.0, 3.0) if L3 else (-11.0, 3.0)
    YB = -10.0 if L3 else -9.0
    GF, EAVE, PITCH, OV, TH, SN = 8.6, (12.0 if L3 else 11.0), 38.0, 1.3, 0.55, 0.8
    CX, CY, HW = (X0 + X1) / 2, (YB + YF) / 2, (X1 - X0) / 2
    tp = math.tan(R(PITCH))
    # --- corps principal : soubassement de pierre, rez rouge, bandeau blanc, etage et pignon en bois
    a.bx("Stone", (X0 - 0.12, YB - 0.12, 0), (X1 + 0.12, YF + 0.12, 1.2))
    a.bx("Red", (X0, YB, 1.2), (X1, YF, GF))
    a.bx("White", (X0 - 0.15, YB - 0.15, GF), (X1 + 0.15, YF + 0.15, GF + 0.4))
    a.bx("WoodDark", (X0, YB, GF + 0.4), (X1, YF, EAVE))
    for x in (X0, X1):
        for y in (YB, YF):
            a.bx("White", (x - 0.3, y - 0.3, 1.2), (x + 0.3, y + 0.3, GF), bevel=0.03)
            a.bx("Timber", (x - 0.35, y - 0.35, GF + 0.4), (x + 0.35, y + 0.35, EAVE), grain=(0, 0, 1))
    a.gable_roof(2 * HW, YF - YB, EAVE, PITCH, overhang=OV, thick=TH, snow=SN, ridge_axis="Y", cx=CX, cy=CY,
                 roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    eave_z = EAVE - tp * OV
    yfr = YF + OV
    ridge_u = EAVE + tp * HW
    for sg in (-1, 1):
        a.beam("Timber", (CX + sg * (HW + OV), yfr - 0.15, eave_z + 0.2), (CX, yfr - 0.15, ridge_u + 0.2), 0.3, 0.6)
        lz = lambda d: eave_z + 0.2 + (ridge_u - eave_z) * (HW + OV - d) / (HW + OV) - 0.6
        T.lace(a, (CX + sg * (HW + OV - 0.4), yfr - 0.05, lz(HW + OV - 0.4)), (CX + sg * 0.9, yfr - 0.05, lz(0.9)),
               6 if L3 else 5, depth=0.65, t=0.14, board=0.4)
        V.icicles_y(a, YB - OV + 0.4, yfr - 0.4, CX + sg * (HW + OV - 0.25), eave_z + 0.15, 8 if L3 else 7, hmax=1.3, seed=sg)
    # croix : pastille sur le pan +X (lisible du dessus) et sur le pignon (lisible de la rue)
    markers["Lights_CrossRoof"] = (pastille_roof(a, CX, CY - 0.6, HW, EAVE, PITCH, TH, SN, 3.0 if L3 else 2.7), None)
    markers["Lights_Cross"] = (pastille_gable(a, CX, 14.8 if L3 else 13.5, 1.7 if L3 else 1.5), (0, 1, 0))
    # --- facade : porte a deux battants, enseigne pendue sous le balcon, fenetres, lanterne
    double_door(a, CX)
    wx = (-10.6, 0.6) if L3 else (-9.0, 1.0)
    for x in wx:
        V.window(a, "F", YF, x, 3.0, 2.4, 3.2, frame="White", sill="Stone")
        T.lintel(a, "F", YF, x, 6.55, 3.4, key="Stone", depth=0.4, hgt=0.45)
    markers["Lights_1"] = (V.wall_lantern(a, "F", YF, -8.25 if L3 else -7.06, 4.6), None)
    # balcon de l'etage (bois clair, planches decoupees) devant une porte-fenetre et deux fenetres a volets
    bx0, bx1 = (X0 + 0.4, X1 - 0.4)
    brk = (-12.2, -8.0, -2.0, 2.2) if L3 else (-10.2, -7.1, -0.9, 2.2)
    y1, zr = T.balcony_f(a, bx0, bx1, YF + 0.15, 2.0, GF + 0.4, h=2.5, brackets=brk, bracket_drop=1.3, key="WoodLight")
    uz, uh = (GF + 0.8, 1.7) if L3 else (GF + 0.65, 1.3)
    V.window(a, "F", YF, CX, GF + 0.5, 2.0, 2.3, frame="WoodLight")
    for x in wx:
        V.window(a, "F", YF, x, uz, 1.8, uh, frame="WoodLight")
        T.shutters_open(a, "F", YF, x, uz, 1.8, uh, sw=0.7)
    sc = V.sign_board(a, (CX, y1 - 0.35, GF - 0.62), 5.0, 1.0, t=0.2, snow=False)
    for dx in (-2.0, 2.0):
        a.beam("Iron", (CX + dx, y1 - 0.35, GF - 0.1), (CX + dx, y1 - 0.35, GF + 0.1), 0.08, 0.08)
    markers["Sign"] = (sc, (0, 1, 0))
    # --- cotes et arriere
    for ys in ((-7.5,) if L3 else (-6.0, -1.0)):
        V.window(a, "L", X0, ys, 3.0, 2.4, 3.2, frame="White", sill="Stone")
    for ys in ((-2.0, -7.0) if L3 else (-3.5,)):
        V.window(a, "L", X0, ys, uz, 1.8, uh, frame="WoodLight")
        T.shutters_open(a, "L", X0, ys, uz, 1.8, uh, sw=0.7)
        T.flower_box(a, "L", X0, ys, GF + 0.42, 2.4, depth=0.85, hgt=0.55, p_snow=0.6)
    V.window(a, "R", X1, -3.5, uz, 1.8, uh, frame="WoodLight")
    V.window(a, "B", YB, CX, 3.0, 2.4, 3.2, frame="White", sill="Stone")
    V.window(a, "B", YB, CX, GF + 0.8, 2.0, 1.7, frame="WoodLight")
    # cheminee de pierre et antenne radio
    if L3:
        ch = (-1.0, -7.5)
        smoke = V.chimney(a, ch[0], ch[1], EAVE + tp * (HW - abs(ch[0] - CX)) - 1.0, 20.2, w=1.8)
    else:
        ch = (-8.0, -6.0)
        smoke = V.chimney(a, ch[0], ch[1], EAVE + tp * (HW - abs(ch[0] - CX)) - 1.0, 18.6, w=1.8)
    markers["Smoke_1"] = (smoke, None)
    # --- garage de la motoneige (L2 : une porte ; L3 : deux portes), toit pignon sur rue plus bas
    GX0, GX1 = X1, (14.0 if L3 else 11.0)
    GYB, GYF, GEAVE = YB, YF - 1.0, 7.2 if L3 else 7.0
    gcx, gcy, ghw = (GX0 + GX1) / 2, (GYB + GYF) / 2, (GX1 - GX0) / 2
    a.bx("Stone", (GX0, GYB - 0.1, 0), (GX1 + 0.1, GYF + 0.1, 1.0))
    a.bx("WoodDark", (GX0, GYB, 1.0), (GX1, GYF, GEAVE))
    for y in (GYB, GYF):
        a.bx("Timber", (GX1 - 0.35, y - 0.35, 1.0), (GX1 + 0.35, y + 0.35, GEAVE), grain=(0, 0, 1))
    a.gable_roof(2 * ghw, GYF - GYB, GEAVE, 30.0, overhang=0.9, thick=0.45, snow=0.65, ridge_axis="Y", cx=gcx, cy=gcy,
                 roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    g_eave = GEAVE - math.tan(R(30)) * 0.9
    V.icicles_y(a, GYB - 0.5, GYF + 0.5, GX1 + 0.65, g_eave + 0.1, 6, hmax=1.0, seed=2)
    doors = (5.85, 11.15) if L3 else (7.0,)
    dw = 4.2 if L3 else 5.4
    for i, gx in enumerate(doors):
        garage_door(a, GYF, gx, dw, 5.6)
        markers[f"Lights_{i + 2}"] = (flood(a, gx, GYF, 6.15), None)
        markers[f"Garage_{i + 1}"] = ((gx, GYF + 3.0, 0.0), (0, 1, 0))
    gt = GEAVE + math.tan(R(30)) * ghw
    a.bx("WoodLight", (gcx - 0.9, GYF + 0.02, gt - 2.0), (gcx + 0.9, GYF + 0.2, gt - 0.8))    # aeration du pignon
    if L3:
        # antenne radio sur le faitage du garage
        a.cyl("Steel", 0.12, 5.2, (gcx, GYB + 1.0, gt + 0.4), seg=6)
        for z, w in ((gt + 3.6, 1.8), (gt + 4.6, 1.2)):
            a.bx("Steel", (gcx - w / 2, GYB + 0.95, z), (gcx + w / 2, GYB + 1.05, z + 0.1))
    else:
        a.cyl("Steel", 0.12, 5.4, (CX, YB + 1.0, ridge_u - 0.2), seg=6)
        for z, w in ((ridge_u + 3.6, 1.8), (ridge_u + 4.4, 1.2)):
            a.bx("Steel", (CX - w / 2, YB + 0.95, z), (CX + w / 2, YB + 1.05, z + 0.1))
    # --- abri de la barquette : a droite du garage (L2) ou a gauche du chalet, avec la niche du chien (L3)
    if L3:
        sx0, sx1, sy0, sy1, zh, zl = -15.6, X0, -4.0, 3.0, 7.0, 5.5
        for y in (sy0 + 0.3, sy1 - 0.4):
            a.bx("Timber", (sx0 + 0.15, y - 0.3, 0), (sx0 + 0.75, y + 0.3, zl), grain=(0, 0, 1))
        a.prism_y("Roof", [(sx1, zh), (sx0 - 0.3, zl - 0.3), (sx0 - 0.3, zl), (sx1, zh + 0.3)], sy0 - 0.5, sy1 + 0.6)
        a.prism_y("Snow", [(sx1, zh + 0.3), (sx0 - 0.25, zl), (sx0 - 0.25, zl + 0.45), (sx1, zh + 0.75)], sy0 - 0.45, sy1 + 0.55)
        V.icicles_y(a, sy0, sy1, sx0 - 0.2, zl - 0.2, 4, hmax=0.9, seed=4)
        bxs, bys = -14.5, -0.5
        sled(a, bxs, bys, L=3.0)
        stretcher(a, "L", X0, -9.0)
        skis(a, 2.5, YF)
        cols.add("ShedPostF", (sx0 + 0.15, sy1 - 0.7, 0), (sx0 + 0.75, sy1 - 0.1, zl))
        cols.add("ShedPostB", (sx0 + 0.15, sy0, 0), (sx0 + 0.75, sy0 + 0.6, zl))
        # niche du chien d'avalanche (le chien lui-meme n'est pas modelise)
        kx, ky = -14.2, -8.0
        a.bx("WoodDark", (kx - 1.2, ky - 1.3, 0), (kx + 1.2, ky + 1.3, 1.9))
        a.gable_roof(2.4, 2.6, 1.9, 35.0, overhang=0.25, thick=0.18, snow=0.25, ridge_axis="Y", cx=kx, cy=ky,
                     roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
        a.bx("Iron", (kx - 0.5, ky + 1.28, 0.1), (kx + 0.5, ky + 1.34, 1.3))
        markers["Kennel"] = ((kx, ky + 2.0, 0.0), (0, 1, 0))
        cols.add("Kennel", (kx - 1.2, ky - 1.3, 0), (kx + 1.2, ky + 1.3, 2.6))
        bench(a, cols, "Bench", -12.2, -9.6, YF + 0.6)
    else:
        sx0, sx1, sy0, sy1, zh, zl = GX1, 13.9, YB + 0.6, GYF - 0.8, 6.6, 5.1
        for y in (sy0 + 0.3, sy1 - 0.4):
            a.bx("Timber", (sx1 - 0.6, y - 0.3, 0), (sx1, y + 0.3, zl), grain=(0, 0, 1))
        a.prism_y("Roof", [(sx0, zh), (sx1 + 0.1, zl - 0.3), (sx1 + 0.1, zl), (sx0, zh + 0.3)], sy0 - 0.5, sy1 + 0.6)
        a.prism_y("Snow", [(sx0, zh + 0.3), (sx1 + 0.05, zl), (sx1 + 0.05, zl + 0.45), (sx0, zh + 0.75)], sy0 - 0.45, sy1 + 0.55)
        V.icicles_y(a, sy0, sy1, sx1 - 0.15, zl - 0.2, 4, hmax=0.9, seed=4)
        bxs, bys = 12.45, -3.6
        sled(a, bxs, bys, L=3.2)
        stretcher(a, "R", GX1, -7.2)
        skis(a, 3.6, GYF)
        cols.add("ShedPostF", (sx1 - 0.6, sy1 - 0.7, 0), (sx1, sy1 - 0.1, zl))
        cols.add("ShedPostB", (sx1 - 0.6, sy0, 0), (sx1, sy0 + 0.6, zl))
        bench(a, cols, "Bench", -10.4, -7.9, YF + 0.6)
    markers["Sled"] = ((bxs, bys, 0.0), (0, 1, 0))
    cols.add("Sled", (bxs - 1.15, bys - 3.5, 0), (bxs + 1.15, bys + 3.5, 1.3))
    # --- tour de guet (L3) : fut de pierre, vigie vitree eclairee, toit en pavillon, manche a air
    if L3:
        tx0, tx1, ty0, ty1 = -13.3, -8.1, -10.3, -5.1
        tcx, tcy = (tx0 + tx1) / 2, (ty0 + ty1) / 2
        a.bx("Stone", (tx0, ty0, 0), (tx1, ty1, 19.0))
        a.bx("WoodDark", (tx0 - 0.2, ty0 - 0.2, 19.0), (tx1 + 0.2, ty1 + 0.2, 19.6))
        a.bx("Glass", (tx0 + 0.15, ty0 + 0.15, 19.6), (tx1 - 0.15, ty1 - 0.15, 22.4))
        for x in (tx0, tx1):
            for y in (ty0, ty1):
                a.bx("White", (x - 0.22, y - 0.22, 19.6), (x + 0.22, y + 0.22, 22.4))
        for x, y, sx, sy in ((tcx, ty1, 0.16, 0.3), (tcx, ty0, 0.16, 0.3), (tx0, tcy, 0.3, 0.16), (tx1, tcy, 0.3, 0.16)):
            a.bx("White", (x - sx, y - sy, 19.6), (x + sx, y + sy, 22.4))
        a.bx("WoodDark", (tx0 - 0.25, ty0 - 0.25, 22.4), (tx1 + 0.25, ty1 + 0.25, 23.0))
        # galerie de la vigie : plancher en debord, poteaux, lisse, neige
        g = 0.9
        a.bx("WoodLight", (tx0 - g, ty0 - g, 19.3), (tx1 + g, ty1 + g, 19.6), grain=(1, 0, 0))
        for x in (tx0 - g + 0.15, tx1 + g - 0.15):
            for y in (ty0 - g + 0.15, ty1 + g - 0.15):
                a.bx("WoodLight", (x - 0.15, y - 0.15, 19.6), (x + 0.15, y + 0.15, 21.0), grain=(0, 0, 1))
        for (p0, p1) in (((tx0 - g, ty1 + g - 0.15), (tx1 + g, ty1 + g - 0.15)), ((tx0 - g, ty0 - g + 0.15), (tx1 + g, ty0 - g + 0.15)),
                         ((tx0 - g + 0.15, ty0 - g), (tx0 - g + 0.15, ty1 + g)), ((tx1 + g - 0.15, ty0 - g), (tx1 + g - 0.15, ty1 + g))):
            a.beam("WoodLight", (p0[0], p0[1], 20.85), (p1[0], p1[1], 20.85), 0.24, 0.22)
            a.beam("WoodLight", (p0[0], p0[1], 20.1), (p1[0], p1[1], 20.1), 0.12, 0.14)
            T.pillow(a, (p0[0], p0[1], 20.96), (p1[0], p1[1], 20.96), 0.3, 0.16)
        for x in (tx0 + 0.6, tx1 - 0.6):
            a.beam("WoodLight", (x, ty1, 17.9), (x, ty1 + g - 0.2, 19.3), 0.22, 0.26)
        rr = (tx1 - tx0) / 2 * math.sqrt(2) + 1.1
        a.cone("Roof", rr, 3.6, (tcx, tcy, 23.0), seg=4, twist=R(45), smooth=False)
        a.cone("Snow", rr * 0.92, 3.5, (tcx, tcy, 23.3), seg=4, twist=R(45), smooth=False)
        T.icicles(a, (tx0 - 0.9, ty1 + 0.9, 22.8), (tx1 + 0.9, ty1 + 0.9, 22.8), 5, hmax=0.9, key="SnowShade")
        mz = 26.6
        a.cyl("Steel", 0.12, 3.0, (tcx, tcy, mz), seg=6)
        a.cyl("Steel", 0.45, 0.08, (tcx + 0.45, tcy, mz + 2.55), rot=(0, R(90), 0), seg=8, caps=False)
        for i, (key, r0, r1) in enumerate((("Red", 0.45, 0.39), ("White", 0.39, 0.33), ("Red", 0.33, 0.27))):
            a.cyl(key, r0, 0.9, (tcx + 0.5 + i * 0.9, tcy, mz + 2.55), rot=(0, R(90), 0), seg=8, r2=r1, caps=False,
                  smooth=True)
        markers["Lights_Tower"] = ((tcx, tcy, 21.0), None)
        markers["Windsock"] = ((tcx, tcy, mz + 2.55), (1, 0, 0))
        cols.add("Tower", (tx0, ty0, 0), (tx1, ty1, 19.0))
    # --- neige au sol
    if not L3:
        T.drift(a, (X0 - 0.6, YB + 2.5, 0.0), 0.9, 2.6, 0.7)
    T.drift(a, (CX + 1.0, YB - 0.6, 0.0), 3.5, 0.9, 0.75)
    T.drift(a, (GX1 + 0.2, GYF + 0.4, 0.0), 0.9, 0.9, 0.5)
    markers["Door"] = ((CX, YF + 2.8, 0.0), (0, 1, 0))
    V.anchor(a, *BOXES[lvl])
    cols.add("Body", (X0, YB, 0), (X1, YF, EAVE))
    cols.add("Garage", (GX0, GYB, 0), (GX1, GYF, GEAVE))
    cols.add("Step", (CX - 2.9, YF, 0), (CX + 2.9, YF + 1.8, 0.5))
    (bmn, bmx) = BOXES[lvl]
    return dict(cols=cols, markers=markers, expect=(bmx[0] - bmn[0], bmx[2], bmx[1] - bmn[1]), sleep_glass=False,
                attrs={"CrossLit": "false", "RescueLevel": str(lvl)},
                groups_doc=[f"Emprise proposée **{bmx[0] - bmn[0]:.0f} × {bmx[1] - bmn[1]:.0f} studs** (niv. 1 : 24 × 20), "
                            "pivot au centre, façade sur la même ligne que le niv. 1 (y Blender 3,4 = 3,4 studs devant le "
                            "pivot côté rue) : la plaque et la sortie devant la façade ne bougent pas ; le bâtiment grandit "
                            "vers l'arrière et sur les côtés.",
                            "Croix : `…_Cross_White` (2 croix : pignon de façade et pastille du pan +X) — même règle que le "
                            "niv. 1 (`VillageDetailsController.setupCross` passe les pièces `_Cross_` en Neon, sans PointLight).",
                            "Enseigne vierge `…_Sign_WoodLight` (5 × 1 studs) pendue sous le balcon, face −Z (texte « Secours » "
                            "posé par le jeu, comme au niv. 1).",
                            "Repères gardés du niv. 1 : `Sign`, `Lights_1`, `Lights_Cross`, `Door`, `Sled` (+ `Lights_CrossRoof`, "
                            "`Smoke_1`, `Lights_2`" + (", `Lights_3`, `Garage_1`, `Garage_2`, `Lights_Tower`, `Windsock`, "
                            "`Kennel`)." if L3 else ", `Garage_1`).")])


# ------------------------------------------------------------------------------------------------ rendu
def render(sc, built, mdir):
    r2, r3 = built[0]["objs"], built[1]["objs"]
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(mdir, "rescue.fbx"), axis_forward="-Z", axis_up="Y")
    r1 = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    V.apply_preview_materials(root, r1 + r2 + r3)
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    people = V.person(extra, 5.0, 8.0)
    allo = r1 + r2 + r3
    out = []
    for sheet, d in (("rescue_levels_sheet", (0.55, 1.0, 0.42)), ("rescue_levels_back", (-0.8, -0.75, 0.5))):
        paths = []
        for tag, objs in (("niv1", r1), ("niv2", r2), ("niv3", r3)):
            for o in allo:
                o.hide_render = True
            for o in objs:
                o.hide_render = o.name.endswith("_Anchor")
            paths += V.render_views(root, sc, (-16, -12, 0), (16, 12, 28), [(tag, d, 40)], os.path.join(mdir, "rescue_lv_tmp"),
                                    res=(760, 640), zoom=1.25)
        V.composite_row(paths, os.path.join(mdir, sheet + ".png"))
        out.append(f"assets/models/village/{sheet}.png")
    for o in r1 + people:
        bpy.data.objects.remove(o, do_unlink=True)
    return out


FICHE = dict(
    intro=["Demande du Studio Director (2026-12-08, photo du test PS5 du créateur) : le poste de secours actuel "
           "(`MET_Village_Rescue`, `docs/reports/import-village-rescue-*.md`) devient le **niveau 1** ; niveaux 2 et 3 "
           "« plus grands, plus beaux, réaliste stylisé », sur la logique des bâtiments à niveaux existants (location : un "
           "modèle complet par niveau qui remplace le précédent, `Config/Buildings` `levelAssets` ; buvette : versions au "
           "même pivot). Aucun texte, aucun emblème officiel (croix grecque blanche générique, comme le niv. 1).", "",
           "- **Niv. 2 `MET_Village_Rescue_2`, « poste agrandi »** (28 × 22 studs, budget 5 000) : chalet à étage, pignon "
           "sur rue, rez peint en rouge sur soubassement de pierre, étage et pignon en madriers, balcon à planches découpées "
           "et enseigne pendue dessous, croix sur le pignon et pastille sur le toit, porte à deux battants, garage de la "
           "motoneige (porte sectionnelle à hublots, projecteur), abri de la barquette, brancard, skis, antenne radio, "
           "cheminée, banc.",
           "- **Niv. 3 `MET_Village_Rescue_3`, « centre de secours »** (32 × 24 studs, budget 7 500) : chalet plus haut, "
           "balcon sur toute la façade, garage à deux portes avec antenne, **tour de guet** de pierre à vigie vitrée "
           "éclairée, toit en pavillon et manche à air rouge et blanche (repère visible de tout le village), abri de la "
           "barquette et **niche du chien d'avalanche** sur le côté gauche.", "",
           "Planches : `rescue_levels_sheet.png` (niv. 1 / 2 / 3, même caméra et même cadrage : la croissance se lit) et "
           "`rescue_levels_back.png` (3/4 arrière). Rendus Blender, pas des captures Studio."],
    sections=[("Pour le Lead : branchement des niveaux", [
        "- Les 3 modèles partagent le **même pivot** (origine au sol, au centre de l'emprise, façade vers −Z) : remplacer le "
        "modèle du niveau précédent au même CFrame, comme la location niv. 1 → niv. 2.",
        "- **Emprises** à déclarer (ValleyTemplate `Rescue`, aujourd'hui `villageSite(13, -275.2, 6, 24, 20, 8)`) : niv. 2 "
        "**28 × 22**, niv. 3 **32 × 24** studs, centre inchangé. La façade reste à 3,4 studs devant le pivot à tous les "
        "niveaux (marche jusqu'à 5,2) : la bande avant de 8 studs où se pose la plaque (`plaque = centre + façade × "
        "(demi-profondeur − 4)`) reste libre. Attention : avec la profondeur 22 ou 24, cette formule recule la plaque de 1 "
        "ou 2 studs vers la façade ; pour garder la plaque au même endroit qu'au niv. 1, garder `d = 20` pour la plaque.",
        "- Voisins (mesurés sur ValleyTemplate) : `Lodge2` à 13,6 m (34 studs) dans l'axe de la largeur, écart restant "
        "10 → 6 studs au niv. 3 ; restaurant `V_Resto_B` à 36 → 32 studs. Rien ne déborde côté rue.",
        "- Croix : 2 pièces `_Cross_` (pignon + toit), même attribut `CrossLit`. Lumières : aucune PointLight posée par le "
        "modèle ; repères `Lights_*` fournis si le budget de lumières du village le permet.",
        "- Économie des niveaux (prix, effet, plaques) : à demander au Game & Economy Designer."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Rouge, blanc, vitres et lumières en couleurs plates ; bois et pierre texturés (images déjà envoyées).",
            "Pas d'intérieur : vitres chaudes opaques. Le chien d'avalanche n'est pas modélisé (repère `Kennel`).",
            "La manche à air est fixe (pointe vers +X) : la faire tourner serait du code (repère `Windsock`)."])


V.run_pipeline(root, "model_village_rescue_levels.py", "rescue_levels", "Poste de secours, niveaux 2 et 3 "
               "(`MET_Village_Rescue_2`, `MET_Village_Rescue_3`)",
               [dict(name="MET_Village_Rescue_2", builder=build_rescue, folder="Village", budget=5000, file="rescue_2", args=(2,)),
                dict(name="MET_Village_Rescue_3", builder=build_rescue, folder="Village", budget=7500, file="rescue_3", args=(3,))],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="poste de secours niveaux 2 et 3")
