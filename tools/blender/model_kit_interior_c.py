# model_kit_interior_c.py : KIT INTERIEURS, suite (lot C de l'agent Art permanent, DEC-084, DEC-087, DEC-088).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_kit_interior_c.py -- <racine> [--no-render]
# Produit : assets/blender/kit_interior/kit_interior_c.blend, assets/models/kit_interior/<piece>.fbx (+ _parts.json),
#   planches kit_interior_c_sheet.png (objets etiquetes, avatar de 5 studs) et kit_interior_c_rooms.png (chambre,
#   mezzanine, coin du loueur et cave composes), tools/blender/finish_kit_interior_c_studio.luau,
#   docs/reports/import-kit-interior-c-<date>.md, assets/models/kit_interior/kit_c_summary.json
#
# Commande : lot C de docs/reports/art-inventaire-planches-2026-12-09.md : planche 55 (lit, tables de nuit et lampes,
# armoire, skis anciens, cadres, plante, peau de mouton, lanterne, lampadaire du coin lecture), planche 76 (mezzanine a
# balustres decoupes : garde-corps, plancher, poteau), planche 79 (cave d'affinage), planche 104 (etabli de fartage,
# etagere a casques, ratelier a chaussures : location niv. 3). Aucun texte, logo ni marque (DEC-050) : les photos des
# cadres sont des aplats vierges (groupe `Picture`, image ou Decal posee par le jeu si besoin).
#
# GRILLE (Art Bible §35.1) : pivot au centre, au sol ; l'avant = +Y Blender = -Z Roblox. Objets muraux (cadres, skis,
# etagere a casques) : dos contre le mur cote -Y Blender (+Z Roblox). Mezzanine : modules de 8 studs, dessus du plancher
# a 12 studs (hauteur d'etage du kit village).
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
CAT = "kit_interior"
SLUG = "kit_interior_c"
PFX = "MET_KitIn_"

KEYS = {
    "Duvet": ("E8DEC9", "Fabric", 0.95, 0.0, False, "couette et draps creme (planche 55)"),
    "Cushion": ("E6DCC6", "Fabric", 0.95, 0.0, False, "oreillers creme"),
    "Fleece": ("F1EADB", "Fabric", 1.00, 0.0, False, "peau de mouton (planche 55)"),
    "Leaf": ("4E7A3A", "Grass", 0.85, 0.0, False, "feuilles de la plante d'interieur"),
    "Terracotta": ("B0643C", "SmoothPlastic", 0.85, 0.0, False, "pot de terre cuite"),
    "Sepia": ("8A7A62", "SmoothPlastic", 0.80, 0.0, False, "photo ancienne vierge des cadres (image posee par le jeu)"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton : poignees, lanterne"),
    "Cheese": ("E0A23E", "SmoothPlastic", 0.55, 0.0, False, "croute doree des meules (cave d'affinage)"),
}
S.register_keys(KEYS)
SOFT = {"Duvet", "Cushion", "Fleece", "Leaf"}
_build = V.build_objects


def build_soft(a, coll):
    objs = _build(a, coll)
    for o in objs:
        if o.name.rsplit("_", 1)[-1] in SOFT:
            for e in o.data.edges:
                e.use_edge_sharp = False
            for p in o.data.polygons:
                p.use_smooth = True
    return objs


V.build_objects = build_soft


def cols_box(mn, mx, name="Body"):
    c = V.Cols()
    c.add(name, mn, mx)
    return c


def legs4(a, key, x, y, h, w=0.22):
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.bx(key, (sx * x - w / 2, sy * y - w / 2, 0), (sx * x + w / 2, sy * y + w / 2, h))


def slab(a, key, pts, z0, z1):
    """Dalle de contour quelconque (x, y), de z0 a z1 (polygone simple, concave permis)."""
    n = len(pts)
    vs = [(x, y, z0) for x, y in pts] + [(x, y, z1) for x, y in pts]
    faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    return a.faces(key, vs, faces)


def ski_flat(a, key, x0, x1, y, z, w=0.36, t=0.1, tip=0.9):
    """Ski couche le long de X (spatule relevee cote +X), dessous a z."""
    prof = [(x0, z), (x1 - tip, z), (x1 - tip * 0.45, z + 0.12), (x1, z + 0.42), (x1 - 0.12, z + 0.45),
            (x1 - tip * 0.5, z + t + 0.1), (x1 - tip, z + t), (x0, z + t)]
    b = a.bm(key)
    a0 = [b.verts.new(Vector((px, y - w / 2, pz))) for px, pz in prof]
    a1 = [b.verts.new(Vector((px, y + w / 2, pz))) for px, pz in prof]
    b.faces.new(a0)
    b.faces.new(list(reversed(a1)))
    n = len(prof)
    for i in range(n):
        j = (i + 1) % n
        b.faces.new((a0[i], a1[i], a1[j], a0[j]))


def ski_up(a, key, x, y, z0, L=7.0, w=0.42, t=0.1, tilt=0.0, bind="Leather"):
    """Ski ancien debout (spatule recourbee vers +Y), talon en (x, y, z0), penche vers l'arriere de `tilt`."""
    Lb = L - 0.6
    Rc = 0.7
    C = (y + Rc, z0 + Lb)
    prof = [(y, z0), (y + t, z0)]
    for ph in (0.0, 25.0, 50.0, 70.0):
        p = R(ph)
        prof.append((C[0] - (Rc - t) * math.cos(p), C[1] + (Rc - t) * math.sin(p)))
    for ph in (70.0, 50.0, 25.0, 0.0):
        p = R(ph)
        prof.append((C[0] - Rc * math.cos(p), C[1] + Rc * math.sin(p)))
    vs = a.prism_x(key, prof, x - w / 2, x + w / 2)
    M = S.about((x, y, z0), rx=tilt)
    S.xform(vs, M)
    if bind:
        bv = a.box("Iron", (w + 0.06, 0.16, 0.5), (x, y + t + 0.07, z0 + 2.9))
        S.xform(bv, M)
        bv = a.box(bind, (w + 0.1, 0.22, 0.24), (x, y + t + 0.1, z0 + 3.25))
        S.xform(bv, M)
        bv = a.box(bind, (w + 0.1, 0.2, 0.2), (x, y + t + 0.1, z0 + 2.25))
        S.xform(bv, M)


# =========================================================================================================
# 1. LIT DOUBLE (planche 55)
def b_bed(a):
    W, L = 3.2, 4.6
    for sx in (-1, 1):
        a.bx("WoodDark", (sx * W - 0.25, -L - 0.25, 0), (sx * W + 0.25, -L + 0.25, 5.4), grain=(0, 0, 1))
        a.bx("WoodDark", (sx * W - 0.25, L - 0.25, 0), (sx * W + 0.25, L + 0.25, 3.0), grain=(0, 0, 1))
        a.bx("WoodDark", (sx * W - 0.32, -L - 0.32, 5.4), (sx * W + 0.32, -L + 0.32, 5.6))
        a.bx("WoodDark", (sx * W - 0.32, L - 0.32, 3.0), (sx * W + 0.32, L + 0.32, 3.2))
        a.bx("WoodDark", (sx * W - 0.12, -L + 0.25, 0.9), (sx * W + 0.12, L - 0.25, 1.6), grain=(0, 1, 0))
    for z0, z1 in ((1.9, 2.7), (2.8, 3.6), (3.7, 4.5)):
        a.bx("WoodLight", (-W + 0.25, -L - 0.1, z0), (W - 0.25, -L + 0.1, z1), grain=(1, 0, 0))
    a.bx("WoodDark", (-W + 0.25, -L - 0.15, 4.6), (W - 0.25, -L + 0.15, 5.0), grain=(1, 0, 0))
    for z0, z1 in ((1.2, 1.9), (2.0, 2.7)):
        a.bx("WoodLight", (-W + 0.25, L - 0.1, z0), (W - 0.25, L + 0.1, z1), grain=(1, 0, 0))
    a.bx("Timber", (-W + 0.1, -L + 0.3, 1.25), (W - 0.1, L - 0.3, 1.5))
    a.box("Duvet", (2 * W - 0.4, 2 * L - 0.7, 0.9), (0, 0, 1.95), bevel=0.2, smooth=True)
    yd = -1.6
    a.box("Duvet", (2 * W - 0.1, L - yd - 0.25, 0.4), (0, (yd + L - 0.25) / 2, 2.5), bevel=0.15, smooth=True)
    for sx in (-1, 1):
        a.box("Duvet", (0.2, L - yd - 0.25, 1.1), (sx * (W - 0.12), (yd + L - 0.25) / 2, 1.95), bevel=0.08, smooth=True)
    S.rod(a, "Duvet", (-W + 0.05, yd, 2.62), (W - 0.05, yd, 2.62), 0.32, seg=8)
    for x in (-1.4, 1.4):
        a.box("Cushion", (2.4, 1.3, 0.7), (x, -3.5, 2.85), rot=(R(-14), 0, 0), bevel=0.28, smooth=True)
    return dict(cols=cols_box((-W - 0.32, -L - 0.32, 0), (W + 0.32, L + 0.32, 2.7)),
                markers={"Sleep": ((0, -1.0, 2.7), (0, 1, 0))},
                groups_doc=["Lit double à colonnes de bois sombre : tête de lit à 3 planches claires, pied de lit à 2 "
                            "planches, longerons, couette crème retournée (`_Duvet`, normales lissées), 2 oreillers. "
                            "Repère `Sleep` (milieu de la couette)."])


# =========================================================================================================
# 2. TABLE DE NUIT ET LAMPE (planche 55)
def b_nightstand(a):
    W, D, H = 1.05, 0.95, 2.4
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.bx("WoodDark", (sx * W - 0.12 - (0.0 if sx > 0 else 0), sy * D - 0.12, 0), (sx * W + 0.12, sy * D + 0.12, H),
                 grain=(0, 0, 1))
    a.bx("WoodDark", (-W, -D, 2.2 - 0.6), (W, D - 0.12, 2.2))
    a.bx("WoodDark", (-W + 0.1, -D, 0.35), (W - 0.1, D - 0.1, 0.5))
    a.bx("WoodDark", (-W + 0.1, -D, 0.5), (W - 0.1, -D + 0.1, 1.6))
    for sx in (-1, 1):
        a.bx("WoodDark", (sx * W - 0.05, -D + 0.1, 0.5), (sx * W + 0.05, D - 0.1, 1.6))
    a.bx("WoodLight", (-W + 0.15, D - 0.12, 1.65), (W - 0.15, D + 0.02, 2.15))
    a.uvsphere("Brass", 0.08, (0, D + 0.07, 1.9), seg=6, rings=4)
    a.bx("WoodLight", (-W - 0.15, -D - 0.15, H), (W + 0.15, D + 0.15, H + 0.18), bevel=0.04, grain=(1, 0, 0))
    z = H + 0.18
    a.cyl("WoodLight", 0.32, 0.12, (0, -0.15, z), seg=10)
    a.uvsphere("WoodLight", 0.36, (0, -0.15, z + 0.48), scale=(1, 1, 1.05), seg=10, rings=6)
    a.cyl("Brass", 0.06, 0.45, (0, -0.15, z + 0.8), seg=6)
    a.cyl("Glass", 0.62, 0.7, (0, -0.15, z + 1.05), r2=0.36, seg=12)
    return dict(cols=cols_box((-W - 0.15, -D - 0.15, 0), (W + 0.15, D + 0.15, H + 0.18)),
                markers={"Light": ((0, -0.15, z + 1.4), None)},
                groups_doc=["Table de nuit : tiroir à bouton de laiton, niche ouverte, plateau clair ; lampe à pied "
                            "tourné et abat-jour ambré `_Glass` (lueur chaude la nuit par le code des vitres). Repère "
                            "`Light` (PointLight éventuelle, posée par le code)."])


# =========================================================================================================
# 3. ARMOIRE (planche 55)
def b_wardrobe(a):
    W, D, H = 2.4, 1.1, 8.2
    a.bx("Timber", (-W, -D, 0), (W, D, 0.4))
    a.bx("WoodDark", (-W + 0.05, -D + 0.05, 0.4), (W - 0.05, D - 0.08, H - 0.4))
    a.bx("WoodLight", (-W - 0.2, -D - 0.1, H - 0.4), (W + 0.2, D + 0.2, H - 0.1), grain=(1, 0, 0))
    a.bx("WoodDark", (-W - 0.3, -D - 0.15, H - 0.1), (W + 0.3, D + 0.3, H), grain=(1, 0, 0))
    for sx in (-1, 1):
        a.bx("WoodDark", (sx * W - 0.22, D - 0.08, 0.4), (sx * W + 0.22, D + 0.06, H - 0.4), grain=(0, 0, 1))
    a.bx("WoodLight", (-W + 0.25, D - 0.08, 0.6), (W - 0.25, D + 0.04, 1.6), grain=(1, 0, 0))
    a.bx("WoodDark", (-1.0, D + 0.04, 0.95), (1.0, D + 0.08, 1.25))
    for sx in (-1, 1):
        x0, x1 = (0.04, W - 0.25) if sx > 0 else (-W + 0.25, -0.04)
        a.bx("WoodLight", (x0, D - 0.08, 1.75), (x1, D + 0.04, H - 0.6), grain=(0, 0, 1))
        for z0, z1 in ((2.15, 4.4), (4.75, H - 1.0)):
            a.bx("WoodDark", (x0 + 0.3, D + 0.04, z0), (x1 - 0.3, D + 0.1, z1), grain=(0, 0, 1))
        a.cyl("Brass", 0.08, 0.14, (sx * 0.25, D + 0.04, 4.6), rot=(R(-90), 0, 0), seg=6)
    return dict(cols=cols_box((-W - 0.3, -D - 0.15, 0), (W + 0.3, D + 0.3, H)),
                groups_doc=["Armoire à 2 portes à panneaux (bois clair sur bâti sombre), tiroir bas, corniche, socle, "
                            "boutons de laiton. Dos à poser contre le mur (+Z Roblox)."])


# =========================================================================================================
# 4. SKIS ANCIENS CONTRE LE MUR (planche 55)
def b_skis_wall(a):
    for x in (-0.3, 0.3):
        ski_up(a, "WoodLight", x, 0.15, 0.0, L=7.2, tilt=R(9))
    a.bx("Leather", (-0.6, -0.45, 4.9), (0.6, -0.35, 5.2))
    return dict(cols=None,
                groups_doc=["Paire de skis anciens en bois à spatules recourbées, fixations à câble (fer et cuir), "
                            "appuyés contre le mur (pied à 0,6 stud du mur, haut contre le mur). Sans collision."])


# =========================================================================================================
# 5-6. CADRES (planche 55)
def frame(a, w, h, d=0.22, m=0.3):
    y0 = 0.0
    for z0, z1 in ((0, m), (h - m, h)):
        a.bx("WoodDark", (-w / 2, y0, z0), (w / 2, y0 + d, z1), grain=(1, 0, 0))
    for sx in (-1, 1):
        a.bx("WoodDark", (sx * w / 2 - (m if sx > 0 else 0), y0, m), (sx * w / 2 + (0 if sx > 0 else m), y0 + d, h - m),
             grain=(0, 0, 1))
    a.bx("Cushion", (-w / 2 + m, y0 + 0.04, m), (w / 2 - m, y0 + 0.1, h - m))
    g = a.group
    a.group = "Picture"
    a.bx("Sepia", (-w / 2 + m + 0.25, y0 + 0.1, m + 0.25), (w / 2 - m - 0.25, y0 + 0.12, h - m - 0.25))
    a.group = g
    a.cyl("Iron", 0.06, 0.25, (0, -0.02, h + 0.35), rot=(R(-90), 0, 0), seg=5)
    for sx in (-1, 1):
        a.beam("Iron", (0, 0.02, h + 0.35), (sx * (w / 2 - 0.4), 0.02, h - 0.1), 0.04, 0.04)
    return dict(cols=None, markers={"Picture": ((0, 0.12, h / 2), (0, 1, 0))},
                groups_doc=[f"Cadre de bois sombre {w:g} × {h:g} studs, passe-partout crème, photo VIERGE "
                            "(`_Picture_Sepia`, aplat sépia : une image ou un Decal se pose par le jeu sur le repère "
                            "`Picture`), clou et fil de fer. Pivot au bas du cadre, dos contre le mur. Sans collision."])


def b_frame_l(a):
    return frame(a, 2.4, 3.0)


def b_frame_s(a):
    return frame(a, 1.6, 1.4, m=0.24)


# =========================================================================================================
# 7. PLANTE EN POT (planche 55)
def b_plant(a):
    a.cyl("Terracotta", 0.62, 1.25, (0, 0, 0), r2=0.85, seg=12)
    a.cyl("Terracotta", 0.95, 0.25, (0, 0, 1.2), seg=12)
    a.cyl("Bark", 0.8, 0.06, (0, 0, 1.36), seg=12)
    n = 9
    for i in range(n):
        ang = 2 * math.pi * i / n + (0.3 if i % 2 else 0.0)
        up = R(28 + 22 * ((i * 5) % 3))
        L = 1.6 + 0.35 * ((i * 7) % 3)
        d = Vector((math.cos(ang) * math.sin(up), math.sin(ang) * math.sin(up), math.cos(up)))
        base = Vector((0, 0, 1.38))
        S.rod(a, "Leaf", base, base + d * L * 0.35, 0.05, seg=4)
        c = base + d * (L * 0.35 + L * 0.42)
        q = d.to_track_quat("Y", "Z").to_euler()
        a.uvsphere("Leaf", 1.0, tuple(c), scale=(0.32, L * 0.45, 0.06), rot=tuple(q), seg=8, rings=4)
    return dict(cols=cols_box((-0.95, -0.95, 0), (0.95, 0.95, 1.45)),
                groups_doc=["Plante d'intérieur en pot de terre cuite à bord roulé : 9 feuilles lancéolées (`_Leaf`, "
                            "normales lissées) en gerbe."])


# =========================================================================================================
# 8. PEAU DE MOUTON (planche 55)
def b_sheepskin(a):
    pts = []
    n = 28
    for i in range(n):
        t = 2 * math.pi * i / n
        r = 1.0 + 0.08 * math.sin(5 * t + 0.4) + 0.05 * math.sin(11 * t)
        for k in (0.0, math.pi / 2, math.pi, 3 * math.pi / 2):
            dd = abs(((t - k - 0.7) + math.pi) % (2 * math.pi) - math.pi)
            if dd < 0.22:
                r += 0.32 * (1 - dd / 0.22)
        pts.append((2.1 * r * math.cos(t), 1.45 * r * math.sin(t)))
    slab(a, "Fleece", pts, 0.0, 0.14)
    for x, y, s in ((-0.6, 0.2, 0.7), (0.5, -0.3, 0.8), (0.1, 0.5, 0.6), (1.0, 0.4, 0.5), (-1.1, -0.4, 0.55)):
        a.uvsphere("Fleece", s, (x, y, 0.1), scale=(1.0, 0.8, 0.12), seg=8, rings=4)
    return dict(cols=None, groups_doc=["Peau de mouton crème au contour irrégulier (4 pattes), toison en légers reliefs "
                                       "(`_Fleece`, normales lissées). Sans collision."])


# =========================================================================================================
# 9. LANTERNE TEMPETE (planche 55, coin lecture de la planche 76)
def b_lantern(a):
    a.cyl("Iron", 0.5, 0.18, (0, 0, 0), seg=12)
    a.cyl("Brass", 0.42, 0.32, (0, 0, 0.18), r2=0.38, seg=12)
    a.uvsphere("Glass", 0.38, (0, 0, 0.95), scale=(1, 1, 1.25), seg=10, rings=6)
    a.cyl("Iron", 0.06, 0.12, (0, 0, 0.5), seg=6)
    for i in range(4):
        ang = R(45 + 90 * i)
        x, y = 0.46 * math.cos(ang), 0.46 * math.sin(ang)
        a.beam("Iron", (x, y, 0.45), (x * 0.85, y * 0.85, 1.5), 0.06, 0.06)
    a.cyl("Iron", 0.48, 0.1, (0, 0, 1.45), seg=12)
    a.cone("Iron", 0.45, 0.35, (0, 0, 1.55), seg=12, rtop=0.16)
    a.cyl("Iron", 0.16, 0.12, (0, 0, 1.9), seg=8)
    prev = None
    for i in range(9):
        t = R(180 * i / 8)
        p = Vector((0.55 * math.cos(t), 0, 1.6 + 0.75 * math.sin(t)))
        if prev is not None:
            a.beam("Iron", tuple(prev), tuple(p), 0.06, 0.06)
        prev = p
    return dict(cols=None, markers={"Light": ((0, 0, 0.95), None), "Handle": ((0, 0, 2.35), (0, 1, 0))},
                groups_doc=["Lanterne tempête : réservoir de laiton, globe ambré `_Glass`, 4 montants et chapeau de fer, "
                            "anse. Se pose sur une table ou se pend (repère `Handle`). Sans collision."])


# =========================================================================================================
# 10. LAMPADAIRE DU COIN LECTURE (planche 55, détails)
def b_floor_lamp(a):
    for i in range(3):
        ang = R(90 + 120 * i)
        a.beam("WoodDark", (0.95 * math.cos(ang), 0.95 * math.sin(ang), 0.0), (0, 0, 1.6), 0.16, 0.16)
    a.cyl("WoodDark", 0.12, 5.2, (0, 0, 1.4), seg=8)
    a.cyl("Brass", 0.16, 0.2, (0, 0, 1.45), seg=8)
    a.cyl("Brass", 0.1, 0.4, (0, 0, 6.5), seg=6)
    a.cyl("Glass", 0.95, 1.1, (0, 0, 6.3), r2=0.55, seg=12)
    return dict(cols=cols_box((-0.3, -0.3, 0), (0.3, 0.3, 7.4)),
                markers={"Light": ((0, 0, 6.8), None)},
                groups_doc=["Lampadaire sur trépied de bois sombre, abat-jour ambré `_Glass` à 6,3 studs. Repère `Light`."])


# =========================================================================================================
# 11-13. MEZZANINE A BALUSTRES DECOUPES (planche 76)
RAIL_PROFILE = [(0.5, 0.0), (0.5, 0.3), (0.3, 0.55), (0.17, 0.85), (0.2, 1.05), (0.36, 1.2), (0.5, 1.32), (0.5, 1.48),
                (0.32, 1.62), (0.16, 1.85), (0.24, 2.05), (0.42, 2.2), (0.5, 2.32), (0.5, 2.6)]


def baluster(a, x, z0, y=0.0, t=0.2, key="WoodLight"):
    right = [(x + px, z0 + pz) for px, pz in RAIL_PROFILE]
    left = [(x - px, z0 + pz) for px, pz in reversed(RAIL_PROFILE)]
    a.prism_y(key, right + left, y - t / 2, y + t / 2)


def b_railing(a):
    L = 4.0
    a.bx("WoodDark", (-L, -0.22, 0.0), (L, 0.22, 0.4), grain=(1, 0, 0))
    for i in range(8):
        baluster(a, -L + 0.5 + i, 0.4)
    a.bx("WoodDark", (-L, -0.22, 3.0), (L, 0.22, 3.3), grain=(1, 0, 0))
    a.bx("WoodDark", (-L, -0.32, 3.3), (L, 0.32, 3.55), bevel=0.05, grain=(1, 0, 0))
    c = V.Cols()
    c.add("Rail", (-L, -0.32, 0), (L, 0.32, 3.55))
    return dict(cols=c, markers={"Snap_L": ((-L, 0, 0), (0, 1, 0)), "Snap_R": ((L, 0, 0), (0, 1, 0))},
                groups_doc=["Garde-corps de mezzanine (planche 76), module de 8 studs : 8 balustres de planche "
                            "découpés (profil à doubles festons : les découpes de deux planches voisines dessinent les "
                            "jours en forme de vase), lisse basse, main courante. Hauteur 3,55 studs. Pivot au bas, au milieu "
                            "de l'épaisseur ; se pose au bord du plancher (`Rail` du module `Mezzanine_8`) ou sur un balcon. "
                            "Sert aussi en extérieur (balcons, passerelles)."])


DECK_Z = 12.0


def post(a, x, y, h, braces=True):
    a.bx("Timber", (x - 0.45, y - 0.45, 0), (x + 0.45, y + 0.45, h), grain=(0, 0, 1))
    a.bx("Timber", (x - 0.55, y - 0.55, 0), (x + 0.55, y + 0.55, 0.3))
    if braces:
        for sx in (-1, 1):
            a.beam("Timber", (x + sx * 0.4, y, h - 2.6), (x + sx * 2.2, y, h - 0.1), 0.45, 0.45)


def b_mezzanine(a):
    L = 4.0
    top = DECK_Z
    beam_b = top - 0.5 - 1.3
    a.bx("Timber", (-L, L - 0.9, beam_b), (L, L, top - 0.5), grain=(1, 0, 0))
    for x in (-L + 0.4, 0.0, L - 0.4):
        if abs(x) < 0.1:
            a.bx("Timber", (x - 0.35, -L, top - 1.3), (x + 0.35, L - 0.9, top - 0.5), grain=(0, 1, 0))
    for x in (-L + 0.35, L - 0.35):
        a.bx("Timber", (x - 0.35, -L, top - 1.3), (x + 0.35, L - 0.9, top - 0.5), grain=(0, 1, 0))
    for i in range(8):
        x0 = -L + i
        a.bx("WoodLight", (x0 + 0.02, -L, top - 0.5), (x0 + 0.98, L, top), grain=(0, 1, 0))
    a.bx("WoodDark", (-L, L - 0.05, top - 0.55), (L, L + 0.1, top + 0.05), grain=(1, 0, 0))
    post(a, -L, L - 0.45, beam_b, braces=False)
    a.beam("Timber", (-L + 0.4, L - 0.45, beam_b - 2.6), (-L + 2.2, L - 0.45, beam_b - 0.1), 0.45, 0.45)
    c = V.Cols()
    c.add("Deck", (-L, -L, top - 0.5), (L, L, top))
    c.add("Post", (-L - 0.45, L - 0.9, 0), (-L + 0.45, L, beam_b))
    return dict(cols=c, markers={"Rail": ((0, L - 0.22, top), (0, 1, 0)), "Floor": ((0, 0, top), None)},
                groups_doc=["Module de mezzanine 8 × 8 studs (planche 76) : plancher de planches claires (dessus à 12 "
                            "studs = hauteur d'étage), 3 solives, poutre de rive sombre côté vide (+Y Blender = −Z Roblox), "
                            "poteau de bois à la gauche (vu du vide) avec aisselier. Modules côte à côte tous les 8 studs ; "
                            "le dernier reçoit `Mezzanine_Post` à droite. Repère `Rail` = pose du garde-corps `Railing_Carved_8`."])


def b_mezz_post(a):
    L = 4.0
    beam_b = DECK_Z - 0.5 - 1.3
    post(a, 0, 0, beam_b, braces=False)
    a.beam("Timber", (-0.4, 0, beam_b - 2.6), (-2.2, 0, beam_b - 0.1), 0.45, 0.45)
    return dict(cols=cols_box((-0.45, -0.45, 0), (0.45, 0.45, beam_b), "Post"),
                groups_doc=["Poteau de fin de mezzanine avec aisselier vers l'intérieur (−X) : se pose au bord droit du "
                            "dernier module (`Mezzanine_8` + 4 studs en X, 3,55 studs vers le vide en Y)."])


# =========================================================================================================
# 14. CAVE D'AFFINAGE (planche 79)
def b_cheese_cellar(a):
    W, D = 3.2, 1.2
    levels = (0.5, 2.1, 3.7, 5.3, 6.9)
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.bx("Timber", (sx * W - 0.18, sy * D - 0.18, 0), (sx * W + 0.18, sy * D + 0.18, 8.6), grain=(0, 0, 1))
        a.bx("Timber", (sx * W - 0.12, -D, 8.3), (sx * W + 0.12, D, 8.6), grain=(0, 1, 0))
    for z in levels:
        for y0, y1 in ((-D + 0.1, -0.05), (0.05, D - 0.1)):
            a.bx("WoodLight", (-W - 0.1, y0, z - 0.18), (W + 0.1, y1, z), grain=(1, 0, 0))
    k = 0
    for li, z in enumerate(levels):
        xs = (-2.2, -0.75, 0.75, 2.2)
        for i, x in enumerate(xs):
            if (li + i) % 5 == 3:
                continue
            r = 0.62 + 0.06 * ((k * 3) % 3)
            a.cyl("Cheese", r, 0.48, (x, 0.0, z), seg=12)
            k += 1
    a.bx("Iron", (W - 0.6, D + 0.05, 4.6), (W - 0.2, D + 0.12, 6.2))
    return dict(cols=cols_box((-W - 0.2, -D - 0.2, 0), (W + 0.2, D + 0.2, 8.6)),
                markers={f"Shelf_{i + 1}": ((0, 0, z), (0, 1, 0)) for i, z in enumerate(levels)},
                groups_doc=["Rayonnage de cave d'affinage (planche 79) : 4 montants, 5 tablettes de planches d'épicéa "
                            "(`_WoodLight`), 18 meules dorées `_Cheese` (3 tailles, des places vides). Repères `Shelf_1` à "
                            "`Shelf_5` (dessus des tablettes). Double face : s'adosse ou se place au milieu de la cave."])


# =========================================================================================================
# 15. ETABLI DE FARTAGE (planche 104, palier 3)
def b_wax_bench(a):
    W, D, H = 3.2, 0.95, 3.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.beam("Timber", (sx * (W - 0.4), sy * (D - 0.1), H - 0.2), (sx * (W - 0.1), sy * (D + 0.25), 0.0), 0.32, 0.32)
        a.bx("Timber", (sx * (W - 0.55) - 0.12, -D, 0.9), (sx * (W - 0.55) + 0.12, D, 1.15))
    a.bx("Timber", (-W + 0.5, -0.12, 0.9), (W - 0.5, 0.12, 1.15))
    a.bx("WoodDark", (-W, -D - 0.1, H - 0.3), (W, D + 0.1, H), grain=(1, 0, 0))
    for x in (-1.9, 1.9):
        a.bx("Iron", (x - 0.3, -0.35, H), (x + 0.3, 0.35, H + 0.45))
        for sy in (-1, 1):
            a.bx("Iron", (x - 0.3, sy * 0.3 - 0.06, H + 0.45), (x + 0.3, sy * 0.3 + 0.06, H + 0.8))
        a.cyl("Iron", 0.05, 0.6, (x, 0.35, H + 0.62), rot=(R(-90), 0, 0), seg=6)
    ski_flat(a, "Red", -3.4, 3.6, 0.0, H + 0.45)
    a.bx("White", (-3.0, -0.18, H + 0.55), (-0.2, 0.18, H + 0.56))
    a.bx("Iron", (0.6, -0.75, H), (1.4, -0.35, H + 0.25), bevel=0.04)
    a.bx("Red", (0.75, -0.65, H + 0.25), (1.25, -0.45, H + 0.6), bevel=0.05)
    a.bx("PisteBlue", (-1.2, 0.5, H), (-0.5, 0.8, H + 0.35))
    a.bx("White", (2.4, 0.4, H), (2.9, 0.8, H + 0.05))
    return dict(cols=cols_box((-W, -D - 0.25, 0), (W, D + 0.25, H)),
                markers={"Work": ((0, 1.6, 0), (0, -1, 0))},
                groups_doc=["Établi de fartage (planche 104, palier 3) : plateau sombre sur pieds écartés, 2 étaux de "
                            "fer tenant un ski rouge, fer à farter, pain de fart bleu, racloir. Repère `Work` (place du "
                            "loueur, devant l'établi)."])


# =========================================================================================================
# 16. ETAGERE A CASQUES (planche 104)
def b_helmet_shelf(a):
    W, D = 2.4, 0.75
    levels = (1.4, 3.2, 5.0)
    for sx in (-1, 1):
        a.bx("WoodLight", (sx * W - 0.12, -D, 0), (sx * W + 0.12, D, 6.6), grain=(0, 0, 1))
    a.bx("WoodDark", (-W, -D, 0), (W, -D + 0.12, 6.6))
    for z in levels + (6.6,):
        a.bx("WoodLight", (-W, -D, z - 0.15), (W, D, z), grain=(1, 0, 0))
    cols_ = (("Red", "White", "PisteBlue"), ("Gear", "Orange", "White"), ("PisteBlue", "Red", "Gear"))
    for li, z in enumerate(levels):
        for i, x in enumerate((-1.5, 0.0, 1.5)):
            key = cols_[li][i]
            a.uvsphere(key, 0.6, (x, -0.05, z + 0.22), scale=(1.0, 1.15, 1.05), seg=10, rings=6)
            a.box("Gear", (1.05, 0.2, 0.32), (x, 0.58, z + 0.36), rot=(R(-12), 0, 0))
            a.box("Lens", (0.85, 0.06, 0.24), (x, 0.69, z + 0.36), rot=(R(-12), 0, 0))
    return dict(cols=cols_box((-W - 0.12, -D, 0), (W + 0.12, D, 6.6)),
                groups_doc=["Étagère murale à casques (planche 104) : 3 niveaux, 9 casques de couleurs (rouge, blanc, "
                            "bleu, sombre, orange) avec masque. Dos contre le mur."])


# =========================================================================================================
# 17. RATELIER A CHAUSSURES (planche 104)
def boot(a, x, y, z, key, buckle="Iron", tilt=0.0):
    vs = a.box("Gear", (0.55, 1.0, 0.5), (x, y + 0.15, z + 0.25))
    vs += a.box(key, (0.6, 0.65, 1.15), (x, y - 0.12, z + 0.8))
    vs += a.box("Rubber", (0.58, 1.05, 0.12), (x, y + 0.15, z + 0.06))
    vs += a.box(buckle, (0.64, 0.5, 0.1), (x, y - 0.05, z + 0.75))
    S.xform(vs, S.about((x, y, z), rx=tilt))


def b_boot_rack(a):
    W, D = 2.6, 1.1
    for sx in (-1, 1):
        a.prism_x("WoodLight", [(-D, 0), (D, 0), (D, 0.3), (-0.2, 2.9), (-D, 2.9)], sx * W - 0.12, sx * W + 0.12)
    a.bx("WoodLight", (-W, -D, 0.25), (W, D - 0.1, 0.45), grain=(1, 0, 0))
    a.bx("WoodLight", (-W, -D, 1.65), (W, 0.0, 1.85), grain=(1, 0, 0))
    a.bx("WoodDark", (-W, -D, 1.85), (W, -D + 0.12, 2.9))
    keys = ("Red", "PisteBlue", "Gear", "White")
    for i, x in enumerate((-1.8, -0.6, 0.6, 1.8)):
        for dx in (-0.32, 0.32):
            boot(a, x + dx, 0.0, 0.45, keys[i])
            boot(a, x + dx, -0.55, 1.85, keys[(i + 2) % 4])
    return dict(cols=cols_box((-W - 0.12, -D, 0), (W + 0.12, D, 2.9)),
                groups_doc=["Râtelier à chaussures de ski (planche 104) : 2 rangs, 8 paires (coques de couleur, "
                            "semelles, 2 boucles)."])


# =========================================================================================================
SPECS = []
ROLE = {}


def add(short, fn, budget, role):
    def builder(a, fn=fn):
        info = fn(a) or {}
        if info.get("cols") is None:
            info["cols"] = V.Cols()
        S.center_box(a)
        return info
    SPECS.append(dict(name=PFX + short, builder=builder, folder="KitInterior", budget=budget, file=short.lower(), short=short))
    ROLE[short] = role


add("Bed_Double", b_bed, 1000, "lit double à colonnes (planche 55)")
add("Nightstand_Lamp", b_nightstand, 600, "table de nuit et lampe (planche 55)")
add("Wardrobe", b_wardrobe, 600, "armoire à 2 portes (planche 55)")
add("Skis_Wall", b_skis_wall, 500, "skis anciens contre le mur (planche 55)")
add("Frame_L", b_frame_l, 200, "grand cadre, photo vierge (planche 55)")
add("Frame_S", b_frame_s, 200, "petit cadre, photo vierge (planche 55)")
add("Plant_Pot", b_plant, 700, "plante en pot (planche 55)")
add("Sheepskin", b_sheepskin, 500, "peau de mouton (planche 55)")
add("Lantern_Storm", b_lantern, 500, "lanterne tempête (planches 55, 76)")
add("FloorLamp", b_floor_lamp, 300, "lampadaire du coin lecture (planche 55)")
add("Railing_Carved_8", b_railing, 1400, "garde-corps à balustres découpés, module 8 (planche 76)")
add("Mezzanine_8", b_mezzanine, 600, "plancher de mezzanine 8 × 8, poteau (planche 76)")
add("Mezzanine_Post", b_mezz_post, 200, "poteau de fin de mezzanine (planche 76)")
add("CheeseCellar_Rack", b_cheese_cellar, 1500, "rayonnage de cave d'affinage (planche 79)")
add("WaxBench", b_wax_bench, 900, "établi de fartage (planche 104)")
add("HelmetShelf", b_helmet_shelf, 1600, "étagère à casques (planche 104)")
add("BootRack", b_boot_rack, 1200, "râtelier à chaussures de ski (planche 104)")


# =========================================================================================================
def box_prev(coll, mn, mx, hexc, tag):
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.active_object
    for c in list(o.users_collection):
        c.objects.unlink(o)
    coll.objects.link(o)
    o.scale = (Vector(mx) - Vector(mn)) * U
    o.location = (Vector(mn) + Vector(mx)) * U / 2
    o.data.materials.append(V.simple_mat("M_Room_prev_" + tag, hexc, 0.8))
    return o


def compose(sc, built, out):
    by = {b["spec"]["short"]: b["objs"] for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    coll = bpy.data.collections.new("Compose")
    sc.collection.children.link(coll)
    copies = []

    def put(src, x, y, z=0.0, rz=0.0):
        copies.extend(S.place_copy(by[src], coll, (x, y, z), rz))

    copies.append(box_prev(coll, (-34, -12, -0.2), (34, 10, 0.03), "8C6A4A", "floor"))
    copies.append(box_prev(coll, (-34, -12.6, 0), (34, -12, 18), "D9CDB8", "back"))
    # chambre (planche 55)
    put("Bed_Double", -24, -7.1)
    put("Nightstand_Lamp", -29.0, -10.9)
    put("Nightstand_Lamp", -19.0, -10.9)
    put("Sheepskin", -24, 0.6)
    put("Wardrobe", -14.5, -10.7)
    put("Frame_L", -24, -12.0, 7.2)
    put("Frame_S", -29.0, -12.0, 6.0)
    put("Skis_Wall", -31.8, -11.4)
    put("Plant_Pot", -32.0, -5.0)
    put("FloorLamp", -10.5, -9.0)
    put("Lantern_Storm", -18.4, -10.2, 2.58)
    # mezzanine (planche 76) : 2 modules, poteau de fin, garde-corps
    for i, x in enumerate((-4.0, 4.0)):
        put("Mezzanine_8", x, -8.0)
        put("Railing_Carved_8", x, -4.22, DECK_Z)
    put("Mezzanine_Post", 8.0, -4.45)
    # coin du loueur (planche 104) et cave d'affinage (planche 79)
    put("WaxBench", 16.0, -4.0)
    put("HelmetShelf", 14.0, -11.25)
    put("BootRack", 20.5, -10.9)
    put("CheeseCellar_Rack", 28.5, -10.6)
    put("CheeseCellar_Rack", 28.5, -3.5)
    copies += V.person(coll, 2.0, 2.0)
    copies += V.person(coll, 13.0, -1.5)
    S.render_view(sc, (-34, -12, 0), (34, 6, 16), out, res=(2000, 900), samples=48, direction=(0.0, 1.25, 0.55), lens=35,
                  zoom=1.75)
    for c in copies:
        bpy.data.objects.remove(c)


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
    for b in built:
        for o in b["objs"]:
            if o.name.endswith("_Glass"):
                o.data.materials[0] = V.simple_mat("M_Shade_glow", "FFB65C", 0.4, emit=1.2)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "kc_tmp", ref, res=(560, 430), samples=24)
    W_, H_ = S.save_grid(t, 5, os.path.join(mdir, "kit_interior_c_sheet.png"))
    print(f"SHEET kit_interior_c_sheet.png {W_}x{H_} ({len(t)} objets)", flush=True)
    for o in ref:
        o.hide_render = True
    compose(sc, built, os.path.join(mdir, "kit_interior_c_rooms.png"))
    print("SHEET kit_interior_c_rooms.png 2000x900", flush=True)
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/kit_interior_c_sheet.png", f"assets/models/{CAT}/kit_interior_c_rooms.png"]


models = V.run_pipeline(root, "model_kit_interior_c.py", SLUG, "Kit intérieurs, suite (lot C)", SPECS, render_fn=render,
                        do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                        finish_title="kit intérieurs, suite (lot C)", category=CAT, fiche_prefix="import", finish_prefix="finish")
json.dump({m["name"]: dict(tris=m["rr"]["triangles"], parts=len(m["rr"]["parts"]), size=m["rr"]["size_studio"],
                           kb=m["fbx_kb"], role=ROLE[m["name"].replace(PFX, "")]) for m in models},
          open(os.path.join(root, "assets", "models", CAT, "kit_c_summary.json"), "w", encoding="utf-8"), indent=1,
          ensure_ascii=False)
print(f"KIT_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)


def sections(models):
    rows = ["| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |", "|---|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        short = m["name"].replace(PFX, "")
        rows.append(f"| `{m['name']}` | {ROLE[short]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / {m['budget']} | "
                    f"{len(m['rr']['parts'])} | `{m['fbx']}` |")
    tp = [m["rr"]["triangles"] for m in models]
    rows += ["", f"**{len(models)} objets** : {sum(tp)} triangles en tout, de {min(tp)} à {max(tp)} par objet. La taille Studio "
             "inclut les 2 micro-tétraèdres `_Anchor` (boîte symétrique autour du pivot)."]
    pose = ["- Pivot au centre, au sol ; l'avant (côté pied du lit, portes, côté vide de la mezzanine) regarde −Z Roblox.",
            "- **Muraux** (cadres, skis, étagère à casques, armoire, rayonnage adossé) : dos à +Z Roblox, contre la face "
            "intérieure du mur. Cadres : pivot au bas du cadre (accrocher le pivot à environ 6 studs du sol).",
            "- **Mezzanine** : `Mezzanine_8` tous les 8 studs le long de X (dessus du plancher à 12 studs, poutre de rive côté "
            "vide) ; `Railing_Carved_8` au repère `Rail` de chaque module (même CFrame + (0 ; 12 ; −3,78) Roblox) ; "
            "`Mezzanine_Post` au bout droit de la rangée. Les garde-corps se mettent bout à bout sans poteau (pas de "
            "double face), modules de 8.",
            "- Lumières : abat-jour et globes en `_Glass` (ambre, allumés la nuit comme les vitres) ; aucune PointLight dans "
            "les modèles, repères `Light` pour le code.",
            "- Photos des cadres : aplat sépia vierge (`_Picture_Sepia`) ; une image (photo d'Émile, de la station) se pose "
            "par le jeu en Decal ou SurfaceGui sur le repère `Picture` : aucune photo réelle, aucun visage modélisé."]
    combos = ["- **Chambre de l'auberge ou de l'hôtel** (planche 55) : lit + 2 tables de nuit + peau de mouton + armoire + "
              "cadres + plante ; lampadaire et lanterne pour le coin lecture (avec le fauteuil club du lot B).",
              "- **Grand chalet** (planche 76) : mezzanine (2 à 4 modules + poteau + garde-corps) au-dessus du salon du lot B "
              "(cheminée, canapé, fauteuils, lustre).",
              "- **Boutique de sport niv. 3** (VILLAGE_NIVEAUX §5, planche 104) : établi de fartage + étagère à casques + "
              "râtelier à chaussures + râtelier à skis du lot A.",
              "- **Fromagerie niv. 3** : 2 rayonnages de cave d'affinage dos à dos, tonneau `MET_Prop_Barrel_A`, cloches du lot A.",
              "- Réemplois : le garde-corps découpé pour les balcons et passerelles extérieurs (ajouter la neige par le kit "
              "village), les skis anciens au musée d'Émile, la lanterne tempête sur les tables de terrasse."]
    ps5 = ["- Une MeshPart par matière ; bois texturés par les SurfaceAppearance déjà envoyées (`wood_plank_wall`, "
           "`rough_wood`) : aucune nouvelle image.",
           "- Objets d'intérieur vus de près : `RenderFidelity` Automatic ; petits objets sans collision (skis, cadres, "
           "peau, lanterne)."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Pose et points d'accroche", pose),
            ("Combinaisons proposées", combos), ("Économie PS5", ps5)]


INTRO = ["Commande : agent Art permanent (DEC-088), lot C de `docs/reports/art-inventaire-planches-2026-12-09.md` : la suite "
         "des intérieurs (café niv. 3, sport niv. 3, fromages niv. 3, grand chalet).",
         "", "Planches suivies (`assets/references/objets/`) : **55** (lit, tables de nuit et lampes, armoire, skis, cadres, "
         "plante, peau de mouton, lanterne, lampadaire), **76** (mezzanine à balustres découpés), **79** (cave d'affinage), "
         "**104** (établi de fartage, casques, chaussures). Aucun texte, logo ni marque (DEC-050). Planches de contrôle : "
         "`assets/models/kit_interior/kit_interior_c_sheet.png` (objets étiquetés, avatar de 5 studs) et "
         "`kit_interior_c_rooms.png` (chambre, mezzanine, coin du loueur et cave composés, rendu seulement)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Ressources gratuites (DEC-083) : aucune ne couvre ces objets dans les packs déjà téléchargés ; tout est modélisé.",
          "Balustres : jours en forme de vase dessinés par le profil des planches voisines (pas de trou percé dans chaque "
          "planche) : lecture fidèle à 10 studs, plus simple que la planche de près.",
          "Cadres : photo vierge (aplat sépia), aucune image envoyée.",
          "Aucun bâtiment n'a encore d'intérieur visitable : la pose dépend du code (pièces ouvertes) et du Studio Director."]
d = dict(title="Kit intérieurs, suite (lot C)", script="model_kit_interior_c.py", blend=f"assets/blender/{CAT}/{SLUG}.blend",
         models=models, renders=([f"assets/models/{CAT}/kit_interior_c_sheet.png", f"assets/models/{CAT}/kit_interior_c_rooms.png"]
                                 if DO_RENDER else []),
         finish=f"finish_{SLUG}_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-kit-interior-c-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
