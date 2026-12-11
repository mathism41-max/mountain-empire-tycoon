# model_heritage_steve.py : HERITAGE DE STEVE (calendrier v3, DEC-147) : skis de Steve en 5 skins de rarete, trainee de
# poudreuse (4 skins), cabine-oeuf (monument) et chien de Steve (compagnon Mythique).
# Proprietaire : art-blender-artist (DEC-088). Blender 5.3 headless, rien a la main, rien telecharge, aucune IA.
# Usage : blender --background --factory-startup --python tools/blender/model_heritage_steve.py -- <racine> [--no-render]
# Produit :
#   assets/textures/skis/MET_SkiTop_Steve<Rarete>.png (+ _Metal, _Rough pour Legendaire, Mythique, Divin)
#   assets/textures/fx/MET_FX_PowderTrail.png, MET_FX_CrystalShard.png
#   assets/models/heritage_steve/{egg_cabin,skis_steve_aurora,steve_dog}.fbx, anim_steve_dog_{sit,joy}.fbx, *_parts.json,
#     trail_skins.json, ski_skins.json
#   assets/blender/heritage_steve/heritage_steve.blend
#   tools/blender/finish_heritage_steve_studio.luau (finition Studio, generee)
#   docs/reports/import-heritage-steve-<date>.md (fiche d'import, ecrite apres relecture des FBX)
#   docs/reports/heritage-steve-planche-<date>.jpg (planche avec avatar de 5 studs)
# Contrats : skis = MET_Skis_Emile (model_skis_emile.py, lu ici sans etre relance) ; chien = squelette de
# MET_Animal_SledDog_Run (glisse_dog.py, memes 17 os : ses animations Idle, Walk, Run deja envoyees sont reutilisees).
import bpy, bmesh, sys, os, math, json
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import chalet_kit as C
import tex_tools as T
import dog_kit as D
import model_animals as A
import rig_finish as RF
import glisse_dog as GD
import heritage_steve_tex as HT
from dog_kit import COAT, LIGHT

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
FPS = 30
CAT = "heritage_steve"
MDIR = os.path.join(root, "assets", "models", CAT)
os.makedirs(MDIR, exist_ok=True)
DATE = "2026-12-11"

EGG = "MET_Heritage_EggCabin"
AUR = "MET_Skis_Steve_Aurora"
DOG = "MET_Companion_SteveDog"

KEYS = {
    "CabinRed": ("B8262E", "SmoothPlastic", 0.30, 0.0, True, "laque rouge de la cabine-oeuf de Steve (annees 1960, restauree par Marcel)"),
    "PhotoPrint": ("D9CCB0", "SmoothPlastic", 0.60, 0.0, False, "photo (image ou SurfaceGui posee par le jeu)"),
    "Aurora": ("F0C85A", "Neon", 0.30, 0.0, False, "piece Divine : couleur animee par le code (7 cles de l'aurore, §47.2)"),
    "Ember": ("E8343F", "Neon", 0.30, 0.0, False, "braise Mythique : lisere et medaillon du collier du chien de Steve"),
}
DOG_KEYS = {
    "DogCoat": ("7E3B27", "Fabric", 0.95, 0.0, False, "robe du chien de Steve : roux cuivre profond (husky rouge, Mythique)"),
    "DogLight": ("F1E6D6", "Fabric", 0.95, 0.0, False, "masque, ventre, pattes : creme chaud"),
    "DogNose": ("1E1B1A", "SmoothPlastic", 0.30, 0.0, False, "truffe et yeux"),
    "Fabric": ("5E1A1E", "Leather", 0.55, 0.0, False, "collier de cuir rouge sombre"),
}

# ---------------------------------------------------------------------------------------------------------
# Geometrie des skis d'Emile : lue dans model_skis_emile.py (bloc KEYS ... SPECS), sans relancer son lot
def load_skis():
    src = open(os.path.join(HERE, "model_skis_emile.py"), encoding="utf-8").read()
    i0 = src.index("KEYS = {")
    i1 = src.index("SPECS = [")
    ns = dict(math=math, Vector=Vector, Matrix=Matrix, R=R, S=S, V=V, K=K, T=T, np=np)
    exec(src[i0:i1], ns)
    return ns


SK = load_skis()
S.register_keys(KEYS)
S.register_keys(DOG_KEYS)

# =========================================================================================================
# 1. Images
SKIN_INFO = {
    # rarete : (nom, bande Stripe (hex, matiere Roblox), mode d'image, signature)
    "Rare": ("Rare", ("E6DCC3", "SmoothPlastic"), "TextureID", "laque bleue, double filet crème, flocons"),
    "Epic": ("Épique", ("B08D57", "Metal"), "TextureID", "laque violette, filets de laiton, volutes de fer forgé"),
    "Legendary": ("Légendaire", ("E2B03C", "Metal"), "SurfaceAppearance", "bois verni, feuille d'or gravée d'étoiles, soleil d'or ; scintillement Glint aux spatules"),
    "Mythic": ("Mythique", ("E8343F", "Neon"), "SurfaceAppearance", "laque rouge, flammes d'or à cœur de braise, liseré Neon rouge ; braises aux talons"),
    "Divine": ("Divin", ("E9BF52", "Metal"), "SurfaceAppearance", "nacre, dégradé de l'aurore, rayons d'or, soleil de cristal ; carres d'aurore animées et poussière de cristal"),
}


def make_images():
    out = {}
    tdir = os.path.join(root, "assets", "textures", "skis")
    for rk, fn in HT.SKINS:
        col, metal, rough = fn()
        files = {}
        p = os.path.join(tdir, f"MET_SkiTop_Steve{rk}.png")
        T.save_png(col, p)
        files["Color"] = p
        if metal is not None:
            p = os.path.join(tdir, f"MET_SkiTop_Steve{rk}_Metal.png")
            T.save_png(metal, p)
            files["Metal"] = p
            p = os.path.join(tdir, f"MET_SkiTop_Steve{rk}_Rough.png")
            T.save_png(rough, p)
            files["Rough"] = p
        out[rk] = files
        for k, p in files.items():
            print(f"TEX {os.path.relpath(p, root)} {k}", flush=True)
    fx = os.path.join(root, "assets", "textures", "fx")
    for name, fn in (("MET_FX_PowderTrail.png", HT.powder_trail), ("MET_FX_CrystalShard.png", HT.crystal_shard)):
        p = os.path.join(fx, name)
        w, h = T.save_png(fn(), p)
        out[name] = p
        print(f"TEX {os.path.relpath(p, root)} {w}x{h}", flush=True)
    return out


IMG = make_images()

# =========================================================================================================
# 2. Carres d'aurore des skis Divins (piece `_Aurora` posee sur MET_Skis_Emile, meme pivot)
def skis_extent():
    ta = V.VAsset("MET_TmpSkis")
    SK["b_skis"](ta)
    hx = hy = zt = 0.0
    for b in ta.bms.values():
        for v in b.verts:
            hx, hy, zt = max(hx, abs(v.co.x)), max(hy, abs(v.co.y)), max(zt, v.co.z)
        b.free()
    return hx, hy, zt


SKI_EXT = skis_extent()


def b_aurora(a):
    P, SEC, GAP = SK["P"], SK["SEC"], SK["GAP"]
    a.keep_normals.add("Aurora")
    e = 0.006
    marks = {}
    for side, x in (("L", -GAP / 2), ("R", GAP / 2)):
        for s in (-1, 1):
            b = a.bm("Aurora")
            rows = []
            for sec in SEC:
                hw, th = sec[2], sec[3]
                prof = [(s * (hw + e), th * 0.35), (s * (hw + e), th * 0.78 + e * 0.5), (s * hw * 0.84, th + e)]
                rows.append([b.verts.new(P(x, sec, l, u)) for l, u in prof])
            for r0, r1 in zip(rows, rows[1:]):
                for j in range(2):
                    f = (r0[j], r1[j], r1[j + 1], r0[j + 1]) if s > 0 else (r0[j], r0[j + 1], r1[j + 1], r1[j])
                    b.faces.new(f)
        tip = SEC[-3]                       # spatule a 58 deg : le cristal reste dans la boite des skis
        c = Vector(P(x, tip, 0.0, tip[3] + 0.045))
        r = 0.06
        a.hull("Aurora", [c + Vector(d) * r for d in ((1, 0, 0), (-1, 0, 0), (0, 1.4, 0), (0, -1.4, 0), (0, 0, 1.2), (0, 0, -0.6))])
        marks[f"Glint_{side}"] = (tuple(c + Vector((0, 0, 0.06))), (0, 1, 0))
        tail = SEC[0]
        marks[f"Dust_{side}"] = (P(x, tail, 0.0, tail[3] + 0.08), (0, -1, 0))
    hx, hy, zt = SKI_EXT
    V.anchor(a, (-hx, -hy, 0.0), (hx, hy, zt))
    return dict(cols=V.Cols(), markers=marks, sep_hosts={"Glint": "Glint", "Dust": "Glint"},
                attrs={"Rarity": "\"Divine\"", "OverlayOf": "\"MET_Skis_Emile\""},
                groups_doc=["`MET_Skis_Steve_Aurora_Aurora` : **la** pièce animée Divine (Art Bible §47.3) : carres lumineuses "
                            "sur les deux chants de chaque ski (du talon à la pointe) et un cristal à facettes au bout de chaque "
                            "spatule. Neon ; couleur qui parcourt les 7 clés de l'aurore (script client commun aux objets "
                            "Divins, 10 mises à jour/s au plus, figé au-delà de 120 studs et si « réduire les mouvements »).",
                            "Se pose **sur** `MET_Skis_Emile` : même boîte `_Anchor` (1,30 × 0,64 × 5,22 studs), même "
                            "`groundOffset` (−0,05) donc **même pivot** : `aurora:PivotTo(skis:GetPivot())` puis soudure "
                            "(`WeldConstraint`) à la pièce racine des skis. Les deux pièces sont silencieuses.",
                            "Repères `Glint_L`, `Glint_R` (au-dessus des cristaux) et `Dust_L`, `Dust_R` (talons) sous une "
                            "Part **séparée** `Glint` (coupée en qualité basse, §55.3)."])


# =========================================================================================================
# 3. Cabine-oeuf de Steve (monument de la place). Studs ; facade (porte) cote +Y Blender = -Z Roblox.
PL_X, PL_Y, PL_H = 4.6, 4.2, 1.2      # socle de pierre (demi-largeur, demi-profondeur, hauteur)
Z0 = 1.5                              # bas de l'oeuf (socle + berceau)
EH, RX, RY = 7.4, 3.0, 3.2            # hauteur, demi-largeur, demi-profondeur de l'oeuf
THK = 0.14                            # epaisseur de la coque
PROF = [(0.00, 0.52), (0.04, 0.74), (0.12, 0.90), (0.24, 0.985), (0.38, 1.00), (0.46, 0.99), (0.54, 0.965),
        (0.68, 0.89), (0.82, 0.74), (0.90, 0.58), (0.96, 0.38), (1.00, 0.0)]
NSEG = 24
POST_X, POST_TOP, CABLE_Z = 4.1, 13.3, 12.6
DOOR_ROWS = range(1, 9)
GLASS_ROWS = (6, 7)
SIDE_GLASS = {45, 60, 75, 105, 120}


def egg_r(t):
    ts = [p[0] for p in PROF]
    rs = [p[1] for p in PROF]
    return float(np.interp(t, ts, rs))


def egg_pt(t, phi):
    r = egg_r(t)
    return Vector((RX * r * math.sin(phi), RY * r * math.cos(phi), Z0 + EH * t))


def egg_normal(t, phi):
    if t >= 0.999:
        return Vector((0, 0, 1))
    et, ep = 1e-3, 1e-3
    dt = egg_pt(min(t + et, 1.0), phi) - egg_pt(max(t - et, 0.0), phi)
    dp = egg_pt(t, phi + ep) - egg_pt(t, phi - ep)
    n = dp.cross(dt)
    if n.dot(Vector((math.sin(phi), math.cos(phi), 0)) * 1.0 + Vector((0, 0, 0.001))) < 0:
        n = -n
    return n.normalized()


def classify(i, k):
    """(cle, porte ?) d'une face de la coque. i = rangee (PROF), k = colonne (0 = face avant)."""
    c = (k * 15 + 180) % 360 - 180
    ac = abs(c)
    door = ac <= 15 and i in DOOR_ROWS
    if i in GLASS_ROWS and (door or ac in SIDE_GLASS):
        key = "Glass"
    elif i == 4 or i >= 9:
        key = "Cream"
    else:
        key = "CabinRed"
    return key, door


def b_egg(a):
    a.keep_normals.update({"CabinRed", "Cream", "Glass"})
    nr = len(PROF)
    phis = [R((j - 0.5) * 15) for j in range(NSEG + 1)]
    # sommets analytiques : (rangee de PROF, bord de colonne) -> point exterieur, point interieur
    outer = {}
    inner = {}
    for i in range(nr):
        t = PROF[i][0]
        for j in range(NSEG + 1):
            p = egg_pt(t, phis[j])
            outer[(i, j)] = p
            inner[(i, j)] = p - egg_normal(t, phis[j]) * THK
    # charniere de la porte (bord droit, phi = +22,5 deg) : rotation de -100 deg autour d'un axe vertical
    hp = [outer[(i, 2)] for i in DOOR_ROWS] + [outer[(DOOR_ROWS[-1] + 1, 2)]]
    hinge = sum(hp, Vector()) / len(hp)
    Md = Matrix.Translation((hinge.x, hinge.y, 0)) @ Matrix.Rotation(R(-100), 4, "Z") @ Matrix.Translation((-hinge.x, -hinge.y, 0))

    def quad(key, pts):
        b = a.bm(key)
        vs = [b.verts.new(p) for p in pts]
        f = b.faces.new(vs)
        f.smooth = True
        return f

    def fix_toward(key, pts, target, away=False):
        """Quad oriente vers (ou a l'oppose de) un point."""
        n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
        mid = sum(pts, Vector()) / len(pts)
        if (n.dot(target - mid) < 0) != away:
            pts = list(reversed(pts))
        q = quad(key, pts)
        q.smooth = False
        return q

    for i in range(nr - 1):
        for k in range(NSEG):
            key, door = classify(i, k)
            j0, j1 = k, k + 1
            if i == nr - 2:   # rangee du sommet : triangles vers l'apex
                po = [outer[(i, j0)], outer[(i + 1, j0)], outer[(i, j1)]]
                pi_ = [inner[(i, j0)], inner[(i + 1, j0)], inner[(i, j1)]]
            else:
                po = [outer[(i, j0)], outer[(i + 1, j0)], outer[(i + 1, j1)], outer[(i, j1)]]
                pi_ = [inner[(i, j0)], inner[(i + 1, j0)], inner[(i + 1, j1)], inner[(i, j1)]]
            if door:
                po = [Md @ p for p in po]
                pi_ = [Md @ p for p in pi_]
            quad(key, po)
            if key != "Glass" and i > 0:
                quad("Cream", list(reversed(pi_)))
    # fond de la coque (dessous, vers le bas)
    c0 = Vector((0, 0, Z0))
    for k in range(NSEG):
        quad("CabinRed", [c0, outer[(0, k)], outer[(0, k + 1)]])
    # chants de l'ouverture de la porte (coque) et de la porte elle-meme (epaisseur)
    door_c = egg_pt(0.45, 0.0) - Vector((0, 0.8, 0))
    i0, i1 = DOOR_ROWS[0], DOOR_ROWS[-1] + 1
    edges = []
    for i in range(i0, i1):
        for j in (-1, 2):
            jj = j % NSEG
            edges.append(((i, jj), (i + 1, jj)))
    for j in (-1, 0, 1):
        for i in (i0, i1):
            edges.append(((i, j % NSEG), (i, (j + 1) % NSEG)))
    for (ka, kb) in edges:
        pts = [outer[ka], outer[kb], inner[kb], inner[ka]]
        fix_toward("CabinRed", pts, Vector((0, RY, Z0 + EH * 0.45)) * 1.0 + Vector((0, 0, 0)))
        dpts = [Md @ p for p in pts]
        dc = Md @ door_c
        fix_toward("CabinRed", dpts, dc, away=True)
    # interieur : plancher, banquette, dossier (initiales), photo encadree, plafonnier
    zf = Z0 + EH * PROF[1][0]
    a.cyl("Timber", 1.0, 0.10, (0, 0, zf - 0.10), seg=16, scale=(RX * 0.74 - 0.22, RY * 0.74 - 0.22, 1.0))
    zs = zf + 1.55
    a.bx("WoodLight", (-1.7, -2.35, zs - 0.18), (1.7, -1.20, zs))
    for sx in (-1.45, 1.45):
        a.bx("Iron", (sx - 0.07, -2.20, zf), (sx + 0.07, -1.35, zs - 0.18))
    a.box("WoodLight", (3.0, 0.15, 1.7), (0, -2.47, zs + 0.95), rot=(R(-8), 0, 0))
    zp = Z0 + 4.35
    a.bx("Timber", (-0.62, -2.86, zp - 0.47), (0.62, -2.78, zp + 0.47))
    a.bx("PhotoPrint", (-0.50, -2.79, zp - 0.36), (0.50, -2.76, zp + 0.36))
    zl = Z0 + EH - THK - 0.30
    a.uvsphere("Light", 0.30, (0, 0, zl), scale=(1, 1, 0.55), seg=10, rings=5)
    a.cyl("Iron", 0.12, 0.20, (0, 0, zl + 0.10), seg=8)
    # poignee de porte (sur la porte ouverte) et marche-pied
    hp_ = Md @ (egg_pt(0.45, R(-17)) + Vector((0, 0.05, 0)))
    a.box("Steel", (0.10, 0.10, 0.55), tuple(hp_))
    # suspente : collier, tige, pince sur le cable ; cable entre deux poteaux coiffes de lanternes
    ztop = Z0 + EH
    a.cyl("Steel", 0.42, 0.22, (0, 0, ztop - 0.14), seg=12)
    a.cyl("Iron", 0.16, CABLE_Z - 0.32 - (ztop - 0.05), (0, 0, ztop - 0.05), seg=8)
    a.box("Iron", (1.5, 0.62, 0.72), (0, 0, CABLE_Z), bevel=0.06)
    for sy in (-1, 1):
        a.box("Steel", (1.2, 0.06, 0.5), (0, sy * 0.34, CABLE_Z + 0.05))
    a.cyl("Steel", 0.11, 2 * POST_X + 0.6, (-POST_X - 0.3, 0, CABLE_Z), rot=(0, R(90), 0), seg=8)
    lamps = {}
    for side, sx in (("L", -1), ("R", 1)):
        x = sx * POST_X
        a.bx("Iron", (x - 0.42, -0.42, PL_H), (x + 0.42, 0.42, PL_H + 0.14))
        a.cyl("Iron", 0.22, POST_TOP - PL_H - 0.14, (x, 0, PL_H + 0.14), seg=8, r2=0.17)
        a.bx("Iron", (x - 0.30, -0.30, CABLE_Z - 0.30), (x + 0.30, 0.30, CABLE_Z + 0.30))
        lamps[side] = V.lantern(a, (x, 0, POST_TOP), s=0.85)
    # socle de pierre, marche, plaque de laiton (vierge), berceau de fer
    a.box("Stone", (2 * PL_X, 2 * PL_Y, PL_H), (0, 0, PL_H / 2), bevel=0.2)
    a.bx("Stone", (-1.6, PL_Y - 0.1, 0), (1.6, PL_Y + 1.2, 0.6))
    a.bx("Brass", (1.55, PL_Y - 0.01, 0.28), (3.55, PL_Y + 0.05, 0.98))
    for sx in (-1.3, 1.3):
        a.bx("Iron", (sx - 0.15, -2.1, PL_H), (sx + 0.15, 2.1, Z0 + 0.02))
    for sy in (-1.4, 1.4):
        a.bx("Iron", (-1.6, sy - 0.12, PL_H), (1.6, sy + 0.12, PL_H + 0.18))
    # neige : calotte sur le toit, congeres aux coins arriere du socle
    a.ico("Snow", 1.0, (0, 0, ztop - 0.30), scale=(1.25, 1.30, 0.40), sub=2)
    for sx in (-1, 1):
        a.ico("Snow", 0.8, (sx * 3.7, -3.4, PL_H), scale=(1.3, 1.0, 0.32), sub=1)
    a.ico("SnowShade", 0.7, (-2.4, -PL_Y - 0.1, 0.0), scale=(2.2, 0.8, 0.55), sub=1)
    # collisions (Parts simples) ; l'ouverture de la porte (2,5 studs) reste libre
    cols = V.Cols()
    cols.add("Plinth", (-PL_X, -PL_Y, 0), (PL_X, PL_Y, PL_H))
    cols.add("Step", (-1.6, PL_Y, 0), (1.6, PL_Y + 1.2, 0.6))
    cols.add("Floor", (-2.0, -2.4, PL_H), (2.0, 2.4, zf))
    zw = Z0 + EH * 0.82
    cols.add("WallL", (-3.1, -2.6, zf), (-2.55, 2.6, zw))
    cols.add("WallR", (2.55, -2.6, zf), (3.1, 2.6, zw))
    cols.add("WallBack", (-2.6, -3.3, zf), (2.6, -2.75, zw))
    cols.add("WallFrontL", (-2.6, 2.65, zf), (-1.25, 3.3, zw))
    cols.add("WallFrontR", (1.25, 2.65, zf), (2.6, 3.3, zw))
    cols.add("Roof", (-2.4, -2.6, zw), (2.4, 2.6, ztop))
    cols.add("Bench", (-1.7, -2.4, zf), (1.7, -1.2, zs))
    for side, sx in (("L", -1), ("R", 1)):
        cols.add(f"Post{side}", (sx * POST_X - 0.25, -0.25, PL_H), (sx * POST_X + 0.25, 0.25, POST_TOP))
    marks = {
        "Seat_L": ((-0.8, -1.75, zs), (0, 1, 0)), "Seat_R": ((0.8, -1.75, zs), (0, 1, 0)),
        "Door": ((0.0, PL_Y + 0.6, 0.6), (0, -1, 0)),
        "Plaque": ((2.55, PL_Y + 0.06, 0.63), (0, 1, 0)),
        "Initials": ((0.0, -2.36, zs + 1.55), (0, 1, 0)),
        "Photo": ((0.0, -2.755, zp), (0, 1, 0)),
        "LampIn": ((0.0, 0.0, zl - 0.2), (0, 0, -1)),
        "Lantern_L": (lamps["L"], None), "Lantern_R": (lamps["R"], None),
        "Grip": ((0.0, 0.0, CABLE_Z), (1, 0, 0)),
        "PhotoSpot": ((0.0, PL_Y + 8.0, 0.0), (0, -1, 0)),
    }
    S.center_box(a)
    return dict(cols=cols, markers=marks, sleep_glass=True, transp={"Glass": 0.45},
                attrs={"Monument": "\"SteveEggCabin\"", "Family": "\"SteveHeritage\"", "NightLights": "true"},
                groups_doc=[
                    "Cabine-œuf 2 places des années 1960, laque rouge `CabinRed` (#B8262E), ceinture et calotte crème `Cream`, "
                    "**porte ouverte** à 100° sur la droite (on entre et on s'assoit : passage libre de 2,5 studs), coque "
                    f"doublée à l'intérieur (crème, épaisseur {V.fr(THK)} stud), banquette de bois au fond, plancher, "
                    "plafonnier, photo encadrée au-dessus du dossier, suspente (collier, tige, pince) sur un tronçon de câble "
                    "tendu entre deux poteaux de fer coiffés de lanternes ; socle de pierre, marche, berceau de fer, plaque de "
                    "laiton **vierge** (texte en SurfaceGui, DEC-050), neige sur le toit et aux coins du socle.",
                    "Vitres (`_Glass`, 12 carreaux dont 2 sur la porte) : **éteintes le jour** (verre sombre, transparence "
                    "0,45 : on voit la banquette et la photo), attribut `GlowColor` #FFB65C pour la nuit (même mécanisme que "
                    "les chalets). `_Light` : ampoules des 2 lanternes et plafonnier (Neon) : à allumer la nuit par le code.",
                    "Repères : `Seat_L`, `Seat_R` (assise, regard vers la porte), `Door` (sur la marche), `Plaque` (plaque du "
                    "socle, SurfaceGui), `Initials` (haut du dossier : initiales gravées, SurfaceGui de l'ui-ux), `Photo` "
                    "(cadre au-dessus du dossier : image de Steve posée par le jeu, `Decal` ou SurfaceGui), `LampIn`, "
                    "`Lantern_L`, `Lantern_R` (ampoules), `Grip` (pince, regard = sens du câble), `PhotoSpot` (au sol à "
                    "8 studs devant le socle : où les clients se placent pour la photo, regard vers la cabine)."])


# =========================================================================================================
# 4. Chien de Steve (Mythique) : geometrie du chien debout de model_sled_dogs.py, sans harnais, collier de cuir a
#    lisere de braise et medaillon ; squelette et poids de glisse_dog.py (17 os, meme noms).
def dog_body(a, dog, res=0.05, tris=560):
    """Copie de dog_kit.build (harnais retire) + lisere `Ember` sur le collier et medaillon `Ember`."""
    b = dog.body_mesh(res, tris)
    a.keep_normals.update({COAT, LIGHT, "DogNose", "Fabric", "Ember"})
    groups = {COAT: [], LIGHT: []}
    for f in b.faces:
        c = f.calc_center_median()
        e = dog.dominant(c)
        key = e["rule"](c, f.normal) if e else COAT
        groups[key].append(f)
    for key, fs in groups.items():
        D.copy_faces(fs, a.bm(key))
    D.BODY_N[a.name] = [(v.co.copy(), v.normal.copy()) for v in b.verts]
    bvh = BVHTree.FromBMesh(b)
    h = dog.head
    hc, pitch = Vector(h["c"]), h.get("pitch", 0.0)
    Rh = Matrix.Rotation(pitch, 3, "X")

    def H(v):
        return hc + Rh @ Vector(v)
    for s in (-1, 1):
        p, n = D.surface_point(bvh, H((s * 0.15, 0.22, 0.05)))
        a.uvsphere("DogNose", 0.055, tuple(p - n * 0.015), scale=(1, 0.8, 0.8), seg=6, rings=4)
    p, n = D.surface_point(bvh, H((0, 0.30, -0.10)), outward=Rh @ Vector((0, 1, 0.15)))
    a.uvsphere("DogNose", 0.075, tuple(p - n * 0.02), scale=(1.0, 0.8, 0.75), seg=8, rings=4)
    for s in (-1, 1):
        base = H((s * 0.16, -0.08, 0.2))
        bp, bn = D.surface_point(bvh, base)
        tip = H((s * 0.23, -0.16, 0.52))
        D.ear(a, bp - bn * 0.03, tip, Rh @ Vector((-s * 0.25, 1.0, 0.0)))
    pt, nm = dog.neck_plane
    D.clip_copy(b, D.slab(pt, nm, 0.075), a.bm("Fabric"), offset=0.035, center=pt, radius=0.6)
    D.clip_copy(b, D.slab(pt, nm, 0.018), a.bm("Ember"), offset=0.05, center=pt, radius=0.6)
    nn = Vector(nm).normalized()
    fwd = Vector((0, nn.z, -nn.y))           # vers l'avant et le bas, dans le plan du collier
    tp, tn = D.surface_point(bvh, Vector(pt) + fwd * 0.30, outward=fwd)
    med = tp + tn * 0.06 + Vector((0, 0.0, -0.10))
    face = Vector((0, 1.0, -0.25)).normalized()
    a.cyl("Ember", 0.11, 0.035, tuple(med - face * 0.0175), rot=tuple(face.to_track_quat("Z", "Y").to_euler()), seg=10)
    a.cyl("Fabric", 0.04, 0.10, tuple(tp + tn * 0.03), rot=(R(90), 0, 0), seg=6)
    b.free()
    return dict(body_tris=sum(len(v) for v in groups.values()), medallion=tuple(med), head=tuple(hc))


# Animations neuves (memes conventions que glisse_dog.py : rotations en degres dans le repere de l'armature)
SIT = dict(theta=32.0, drop=0.72, dy=0.07, b1=37.6, b2=-70.0, b3=82.0, f1=-30.0)


def kf(f, rots, off=None):
    return (f, rots, off)


def anims_new():
    th, d, dy = SIT["theta"], SIT["drop"] * U, SIT["dy"] * U
    Ls = 60
    fr = list(range(0, Ls, 4)) + [Ls]

    def hold(rots_fn, off=None):
        return [kf(f + 1, rots_fn(f / Ls), off) for f in fr]
    sn = lambda t, c=1, ph=0.0: math.sin(2 * math.pi * (c * t + ph))
    sit = {
        "Root": hold(lambda t: [("X", 0)], (0, dy, -d)),
        "Hips": hold(lambda t: [("X", th + 0.6 * sn(t, 2))]),
        "Spine": hold(lambda t: [("X", 1.0 * sn(t, 2, 0.1))]),
        "Neck": hold(lambda t: [("X", -8 + 1.5 * sn(t, 2, 0.2))]),
        "Head": hold(lambda t: [("X", -18), ("Z", 9 * sn(t, 1))]),
        "Tail1": hold(lambda t: [("X", -62), ("Z", 38)]),
        "Tail2": hold(lambda t: [("X", -18), ("Z", 22 + 9 * sn(t, 1, 0.25))]),
    }
    for sd in ("L", "R"):
        sit[f"LegF1.{sd}"] = hold(lambda t: [("X", SIT["f1"])])
        sit[f"LegF2.{sd}"] = hold(lambda t: [("X", 0)])
        sit[f"LegB1.{sd}"] = hold(lambda t: [("X", SIT["b1"])])
        sit[f"LegB2.{sd}"] = hold(lambda t: [("X", SIT["b2"])])
        sit[f"LegB3.{sd}"] = hold(lambda t: [("X", SIT["b3"])])
    # Joy : deux bonds sur place, queue qui fouette vite, tete levee, deux petits aboiements (hochements), 1,5 s, une fois
    Lj = 45
    hb = 1.75 * U
    up = [(1, 0.0), (8, 0.0), (14, 0.42), (19, 0.48), (24, 0.0), (28, 0.0), (33, 0.25), (37, 0.0), (46, 0.0)]
    joy = {"Root": [kf(f, [("X", 0)], (0, 0, hh * hb)) for f, hh in up]}

    def tuck(a_):
        return [kf(1, [("X", 0)]), kf(8, [("X", 0)]), kf(14, [("X", a_)]), kf(22, [("X", a_)]), kf(26, [("X", 0)]),
                kf(31, [("X", a_ * 0.6)]), kf(36, [("X", 0)]), kf(46, [("X", 0)])]
    for sd in ("L", "R"):
        joy[f"LegF1.{sd}"] = tuck(28)
        joy[f"LegF2.{sd}"] = tuck(-45)
        joy[f"LegB1.{sd}"] = tuck(-24)
        joy[f"LegB2.{sd}"] = tuck(-30)
        joy[f"LegB3.{sd}"] = tuck(20)
    joy["Hips"] = [kf(1, [("X", 0)]), kf(8, [("X", -6)]), kf(14, [("X", 8)]), kf(24, [("X", 0)]), kf(46, [("X", 0)])]
    joy["Neck"] = [kf(1, [("X", 0)]), kf(10, [("X", 14)]), kf(30, [("X", 14)]), kf(46, [("X", 0)])]
    joy["Head"] = [kf(1, [("X", 0)]), kf(12, [("X", 8), ("Z", 10)]), kf(24, [("X", 8), ("Z", -10)]),
                   kf(28, [("X", -6)]), kf(31, [("X", 8)]), kf(34, [("X", -4)]), kf(37, [("X", 6)]), kf(46, [("X", 0)])]
    joy["Tail1"] = [kf(f + 1, [("X", 10), ("Z", 32 * math.sin(2 * math.pi * 6 * f / Lj))]) for f in range(0, Lj + 1)]
    joy["Tail2"] = [kf(f + 1, [("Z", 26 * math.sin(2 * math.pi * (6 * f / Lj + 0.1)))]) for f in range(0, Lj + 1)]
    return [("MET_Anim_SteveDog_Sit", Ls, sit), ("MET_Anim_SteveDog_Joy", Lj, joy)]


def build_dog(coll):
    ns = GD.load_poses(root)
    T.add_uv_hook(D.normals_hook(U))
    a = V.VAsset(DOG)
    d = ns["dog_standing"]()
    info = dog_body(a, d)
    S.center_box(a)
    V.to_metres(a)
    objs = V.build_objects(a, coll)
    arm = A.make_armature(DOG, GD.BONES_M, Vector((0, 0, 0)), coll)
    skinned = []
    for ob in objs:
        if T.key_of(ob) == "Anchor":
            continue
        ob.parent = arm
        m = ob.modifiers.new("Armature", "ARMATURE")
        m.object = arm
        GD.weigh(ob)
        skinned.append(ob)
    olds = [(n, Ln, A.make_action(arm, n, Ln, tr)) for n, Ln, tr in GD.anims()]
    news = [(n, Ln, A.make_action(arm, n, Ln, tr)) for n, Ln, tr in anims_new()]
    arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.rotation_quaternion, pb.location = (1, 0, 0, 0), (0, 0, 0)
    marks = {"Head": (info["head"], (0, 1, 0)), "Medallion": (info["medallion"], (0, 1, 0))}
    return dict(objs=objs, rig=arm, skinned=skinned, acts_old=olds, acts=news, info=info, marks=marks)


def sit_check(b, sc):
    """Mesure (Blender) de la pose assise : hauteur des pattes et de la croupe, rien sous le sol."""
    arm = b["rig"]
    arm.animation_data.action = b["acts"][0][2]
    sc.frame_set(1)
    dg = bpy.context.evaluated_depsgraph_get()
    zmin, low = 1e9, None
    for o in b["skinned"]:
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        mw = o.matrix_world
        for v in me.vertices:
            w = mw @ v.co
            if w.z < zmin:
                zmin, low = w.z, (T.key_of(o), tuple(round(c / U, 2) for c in w))
        ev.to_mesh_clear()
    print("SIT_LOW", low, flush=True)
    tails = {pb.name: (arm.matrix_world @ pb.tail) / U for pb in arm.pose.bones}
    arm.animation_data.action = None
    sc.frame_set(1)
    out = dict(zmin=round(zmin / U, 3), pawF=round(tails["LegF2.L"].z, 3), hock=round(tails["LegB2.L"].z, 3),
               pawB=round(tails["LegB3.L"].z, 3), head=round(tails["Head"].z, 3))
    print("SIT_CHECK", out, flush=True)
    return out


# =========================================================================================================
# 5. Construction, export
sc = K.reset_scene()
sc.render.fps = FPS
top = bpy.data.collections.new("MET_heritage_steve")
sc.collection.children.link(top)
SPECS = [dict(name=EGG, builder=b_egg, folder="Heritage", budget=4000, file="egg_cabin", short="EggCabin"),
         dict(name=AUR, builder=b_aurora, folder="Skis", budget=400, file="skis_steve_aurora", short="Skis_Steve_Aurora",
              ground_offset=-0.05)]
built = []
for s in SPECS:
    bb = V.make(s["name"], s["builder"], top)
    bb.update(spec=s)
    mn, mx = V.bbox_studs(bb["objs"])
    print(f"BUILT {s['name']} tris={bb['tris']} parts={len(bb['objs'])} size_studio=({mx.x - mn.x:.2f}, {mx.z - mn.z:.2f}, "
          f"{mx.y - mn.y:.2f}) min=({mn.x:.2f}, {mn.y:.2f}, {mn.z:.2f})", flush=True)
    bb["fbx_rel"] = f"assets/models/{CAT}/{s['file']}.fbx"
    V.export_fbx(bb["objs"], os.path.join(root, bb["fbx_rel"]))
    built.append(bb)

dcoll = bpy.data.collections.new("SteveDog")
sc.collection.children.link(dcoll)
dog = build_dog(dcoll)
SITC = sit_check(dog, sc)
dog_fbx = os.path.join(MDIR, "steve_dog.fbx")
anchor = [o for o in dog["objs"] if T.key_of(o) == "Anchor"]
A.export_fbx(dog_fbx, [dog["rig"]] + dog["skinned"] + anchor, False)
coat = next(o for o in dog["skinned"] if T.key_of(o) == "DogCoat")
anim_files = []
for n, Ln, act in dog["acts"]:
    dog["rig"].animation_data.action = act
    sc.frame_start, sc.frame_end = 1, Ln + 1
    p = os.path.join(MDIR, f"anim_steve_dog_{n.rsplit('_', 1)[-1].lower()}.fbx")
    A.export_fbx(p, [dog["rig"], coat], True)
    anim_files.append((n, Ln, p))
dog["rig"].animation_data.action = None
sc.frame_set(1)
print("EXPORTED", [b["fbx_rel"] for b in built], os.path.relpath(dog_fbx, root), [os.path.basename(p) for *_, p in anim_files], flush=True)

# =========================================================================================================
# 6. Planche de rendu (avatar de 5 studs pour chaque objet)
SKIS_FBX = "assets/models/skis/skis_emile.fbx"
JPG = os.path.join(root, "docs", "reports", f"heritage-steve-planche-{DATE}.jpg")


def node_mat(name, color_png, metal_png=None, rough_png=None, rough=0.35):
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")

    def tex(p, color):
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(p, check_existing=True)
        if not color:
            t.image.colorspace_settings.name = "Non-Color"
        t.interpolation = "Cubic"
        return t
    nt.links.new(tex(color_png, True).outputs["Color"], bsdf.inputs["Base Color"])
    if metal_png:
        nt.links.new(tex(metal_png, False).outputs["Color"], bsdf.inputs["Metallic"])
        nt.links.new(tex(rough_png, False).outputs["Color"], bsdf.inputs["Roughness"])
    else:
        bsdf.inputs["Roughness"].default_value = rough
    return m


def rainbow_mat(name, axis=1, emit=2.6):
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    nt.links.new(tc.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs[axis], ramp.inputs["Fac"])
    els = ramp.color_ramp.elements
    keys = HT.AURORA_KEYS
    while len(els) < len(keys):
        els.new(0.5)
    for i, h in enumerate(keys):
        els[i].position = i / (len(keys) - 1)
        els[i].color = (*K.hex_rgb(h), 1.0)
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = emit
    return m


def skin_mats(rk):
    f = IMG[rk]
    top_m = node_mat(f"M_SkiTop_{rk}", f["Color"], f.get("Metal"), f.get("Rough"), rough=0.3)
    hx, mat = SKIN_INFO[rk][1]
    if mat == "Neon":
        st = V.simple_mat(f"M_Stripe_{rk}", hx, 0.3, emit=3.0)
    elif mat == "Metal":
        st = V.simple_mat(f"M_Stripe_{rk}", hx, 0.25)
        bs = next(n for n in st.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bs.inputs["Metallic"].default_value = 1.0
    else:
        st = V.simple_mat(f"M_Stripe_{rk}", hx, 0.35)
    return {"SkiTop": top_m, "Red": st}


def place(objs, coll, M, mats=None):
    out = []
    for o in objs:
        if o.name.split(".")[0].endswith("_Anchor"):
            continue
        c = o.copy()
        k = T.key_of(o)
        if mats and k in mats:
            c.data = o.data.copy()
            c.data.materials[0] = mats[k]
        coll.objects.link(c)
        c.matrix_world = M @ o.matrix_world
        c.hide_render = False
        out.append(c)
    return out


def Mt(x, y, z=0.0, rz=0.0, rx=0.0):
    return Matrix.Translation(Vector((x, y, z)) * U) @ Matrix.Rotation(R(rz), 4, "Z") @ Matrix.Rotation(R(rx), 4, "X")


def clear(objs):
    for o in objs:
        if o.name in bpy.data.objects:
            bpy.data.objects.remove(o)


def set_night(on):
    w = sc.world
    bg = w.node_tree.nodes.get("Background")
    sun = bpy.data.objects.get("Sun")
    if on:
        bg.inputs["Color"].default_value = (*K.hex_rgb("1B2A4E"), 1.0)
        bg.inputs["Strength"].default_value = 0.35
        if sun:
            sun.data.energy = 0.25
            sun.data.color = K.hex_rgb("A9C6EC")
    else:
        bg.inputs["Color"].default_value = (*K.hex_rgb("A9C6EC"), 1.0)
        bg.inputs["Strength"].default_value = 0.9
        if sun:
            sun.data.energy = 3.2
            sun.data.color = K.hex_rgb("FFE2B8")


def puff(coll, name, c, r, mat, sub=1, scale=(1, 1, 0.7)):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r * U, matrix=Matrix.Identity(4))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    ob.location = Vector(c) * U
    ob.scale = scale
    return ob


def ribbon(coll, name, pts, w, cols, emit=2.2):
    """Ruban (trainee Divine) : segments colores le long du chemin (studs)."""
    out = []
    for i, (p0, p1) in enumerate(zip(pts, pts[1:])):
        p0, p1 = Vector(p0), Vector(p1)
        d = (p1 - p0).normalized()
        side = d.cross(Vector((0, 0, 1))).normalized() * (w / 2)
        vs = [(p0 - side) * U, (p0 + side) * U, (p1 + side) * U, (p1 - side) * U]
        me = bpy.data.meshes.new(f"{name}_{i}")
        me.from_pydata(vs, [], [(0, 1, 2, 3)])
        h = cols[min(len(cols) - 1, int(i * len(cols) / max(1, len(pts) - 1)))]
        me.materials.append(V.simple_mat(f"M_{name}_{i}", h, 0.4, emit=emit * (1 - 0.7 * i / len(pts)),
                                         alpha=max(0.25, 0.85 - 0.6 * i / len(pts))))
        ob = bpy.data.objects.new(f"{name}_{i}", me)
        coll.objects.link(ob)
        out.append(ob)
    return out


def dcopy(b, coll, loc, act):
    out = GD.dog_copy(b, coll, loc, act)
    for o in out:
        o.hide_render = o.type != "MESH"
    return out


def render_sheet():
    tiles = []
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    tdir = os.path.join(root, "docs", "reports")
    for bb in built:
        S.preview_materials(root, bb["objs"])
        for o in bb["objs"]:
            o.hide_render = True
    for o in dog["objs"] + [dog["rig"]]:
        o.hide_render = True
    skis = S.import_fbx_piece(root, SKIS_FBX, prev)
    for o in skis:
        o.hide_render = True
    skins = [rk for rk, _ in HT.SKINS]
    mats = {rk: skin_mats(rk) for rk in skins}
    aur = next(b for b in built if b["spec"]["name"] == AUR)
    aur_mat = rainbow_mat("M_Aurora_rainbow", axis=1)
    tmp = lambda n: os.path.join(tdir, f"hs_tmp_{n}.png")
    RES = (960, 600)
    # 1. les 5 skins, trois-quarts, avatar de 5 studs a cote
    cp = []
    for i, rk in enumerate(skins):
        cp += place(skis, prev, Mt(i * 2.3, 0), mats[rk])
    cp += place(aur["objs"], prev, Mt(4 * 2.3, 0), {"Aurora": aur_mat})
    cp += V.person(prev, 12.2, 0.0)
    tiles.append(C.shot(sc, (-1.0, -2.8, 0), (13.4, 2.8, 5.0), tmp(1), res=RES, samples=32, direction=(0.55, -1.0, 0.75),
                        lens=50, zoom=1.45, label="Skis de Steve : Rare, Épique, Légendaire, Mythique, Divin (+ carres d'aurore) · avatar 5 studs"))
    clear(cp)
    # 2. dessus des skins (vue de dessus)
    cp = []
    for i, rk in enumerate(skins):
        cp += place(skis, prev, Mt(i * 1.6, 0), mats[rk])
    cp += place(aur["objs"], prev, Mt(4 * 1.6, 0), {"Aurora": aur_mat})
    tiles.append(C.shot(sc, (-0.9, -2.7, 0), (7.3, 2.9, 0.7), tmp(2), res=RES, samples=32, direction=(0.0, -0.12, 1.0),
                        lens=50, zoom=1.08, label="Dessus des 5 skins (images 512 × 128 + bande Stripe : crème, laiton, or, Neon rouge, or pâle)"))
    clear(cp)
    # 3. Divin en gros plan : carres d'aurore, cristaux, eclats (maquette des particules)
    cp = place(skis, prev, Mt(0, 0), mats["Divine"])
    cp += place(aur["objs"], prev, Mt(0, 0), {"Aurora": aur_mat})
    shard = V.simple_mat("M_Shard", "FFFFFF", 0.2, emit=4.0)
    rng = np.random.default_rng(3)
    for k in range(18):
        ang = rng.random() * 6.28
        rr = 0.2 + rng.random() * 0.5
        sx = (-1 if k % 2 else 1) * 0.45
        y = 2.2 + rng.random() * 0.5 if k < 10 else -2.3 - rng.random() * 0.5
        mshard = V.simple_mat(f"M_Shard_{k}", HT.AURORA_KEYS[k % 6], 0.2, emit=4.0)
        cp.append(puff(prev, f"Shard_{k}", (sx + rr * math.cos(ang) * 0.4, y, 0.35 + rng.random() * 0.5), 0.05 + rng.random() * 0.04,
                       mshard, sub=1, scale=(1, 1, 1.6)))
    tiles.append(C.shot(sc, (-1.0, -2.8, 0), (1.0, 3.0, 1.0), tmp(3), res=RES, samples=32, direction=(1.0, 0.7, 0.6),
                        lens=50, zoom=1.25, label="Divin : carres d'aurore animées (pièce _Aurora), cristaux de spatule, éclats (maquette)"))
    clear(cp)
    # 4. trainee de poudreuse, 4 skins (maquette Blender ; rendu final = particules et Trail Roblox)
    cp = []
    white = V.simple_mat("M_Powder", "F4F7FB", 0.95)
    trail = [("Epic", "CDB8EE", None), ("Legendary", "F4F7FB", "FFD27A"), ("Mythic", "F4E9E4", "E8343F"), ("Divine", "F4F7FB", "aur")]
    for i, (rk, tint, acc) in enumerate(trail):
        x0 = i * 7.0
        cp += place(skis, prev, Mt(x0, 0), mats[rk if rk != "Epic" else "Epic"])
        if rk == "Divine":
            cp += place(aur["objs"], prev, Mt(x0, 0), {"Aurora": aur_mat})
        cp += [o for o in V.person(prev, x0, 0.0)]
        for o in cp[-3:]:
            o.location.z += 0.12 * U
        pm = V.simple_mat(f"M_Powder_{rk}", tint, 0.95)
        path = [(x0 + 1.2 * math.sin(s * 2.6), -2.4 - s * 13.0, 0.0) for s in np.linspace(0, 1, 16)]
        for k, (px, py, _) in enumerate(path):
            s_ = k / 15
            for m_ in range((2 if s_ < 0.6 else 1) if rk != "Divine" else (1 if k % 2 else 0)):
                r = (0.35 + 0.55 * s_ + rng.random() * 0.15) * (0.7 if rk == "Divine" else 1.0)
                cp.append(puff(prev, f"Puff_{rk}_{k}_{m_}", (px + (rng.random() - 0.5) * 0.9, py + rng.random() * 0.6, r * 0.55),
                               r, pm if (k + m_) % 3 else white, sub=1))
        if rk == "Divine":
            for sx in (-0.45, 0.45):
                cp += ribbon(prev, f"Rib_{sx}", [(p[0] + sx, p[1], 0.25) for p in path[:13]], 0.45, HT.AURORA_KEYS)
        if acc:
            for k in range(14):
                s_ = rng.random()
                px, py, _ = path[int(s_ * 14)]
                if acc == "aur":
                    am = V.simple_mat(f"M_Acc_{rk}_{k}", HT.AURORA_KEYS[k % 6], 0.2, emit=4.0)
                else:
                    am = V.simple_mat(f"M_Acc_{rk}_{k}", acc, 0.2, emit=4.0)
                cp.append(puff(prev, f"Acc_{rk}_{k}", (px + (rng.random() - 0.5) * 1.6, py + (rng.random() - 0.5), 0.6 + rng.random() * 1.6),
                               0.07 + rng.random() * 0.06, am, sub=1, scale=(1, 1, 1.5)))
    tiles.append(C.shot(sc, (-2.0, -16.0, 0), (23.0, 2.0, 5.0), tmp(4), res=RES, samples=32, direction=(0.35, 1.0, 0.75),
                        lens=45, zoom=1.15, label="Traînée de poudreuse de Steve : Épique, Légendaire, Mythique, Divin (maquette ; rendu = particules)"))
    clear(cp)
    # 5-6. cabine-oeuf de jour et de nuit
    egg = next(b for b in built if b["spec"]["name"] == EGG)
    gl_day = V.simple_mat("M_Glass_day", "2B3A4F", 0.05, alpha=0.5)
    gl_night = V.simple_mat("M_Glass_night", "FFB65C", 0.3, emit=2.0)
    lt_day = V.simple_mat("M_Light_day", "F2E6CF", 0.5)
    lt_night = V.simple_mat("M_Light_night", "FFB65C", 0.3, emit=6.0)
    red = V.simple_mat("M_CabinRed", "B8262E", 0.3)
    cream = V.simple_mat("M_Cream", "E6DCC3", 0.45)
    photo = V.simple_mat("M_Photo", "D9CCB0", 0.6)
    base = {"CabinRed": red, "Cream": cream, "PhotoPrint": photo}
    day = dict(base, Glass=gl_day, Light=lt_day)
    night = dict(base, Glass=gl_night, Light=lt_night)
    cp = place(egg["objs"], prev, Mt(0, 0), day)
    cp += V.person(prev, 6.6, 3.0)
    tiles.append(C.shot(sc, (-5.6, -5.0, 0), (7.6, 9.6, 14.6), tmp(5), res=RES, samples=40, direction=(0.75, 1.0, 0.45),
                        lens=45, zoom=1.05, label="Cabine-œuf de Steve (monument), porte ouverte · avatar 5 studs"))
    clear(cp)
    cp = place(egg["objs"], prev, Mt(0, 0), night)
    cp += V.person(prev, -2.2, 7.5)
    set_night(True)
    if S._TXT_MAT:
        bs_ = next(n for n in S._TXT_MAT[0].node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bs_.inputs["Base Color"].default_value = (1, 1, 1, 1)
        bs_.inputs["Emission Color"].default_value = (1, 1, 1, 1)
        bs_.inputs["Emission Strength"].default_value = 1.0
    tiles.append(C.shot(sc, (-5.6, -5.0, 0), (5.6, 9.6, 14.6), tmp(6), res=RES, samples=40, direction=(-0.55, 1.0, 0.35),
                        lens=45, zoom=1.05, label="La nuit : vitres et lanternes allumées (le code allume _Glass et _Light)"))
    set_night(False)
    if S._TXT_MAT:
        bs_ = next(n for n in S._TXT_MAT[0].node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bs_.inputs["Base Color"].default_value = (*K.hex_rgb("1B2A4E"), 1)
        bs_.inputs["Emission Strength"].default_value = 0.0
    clear(cp)
    # 7. interieur : coupe (moitie avant cachee) avec un avatar assis
    cp = place(egg["objs"], prev, Mt(0, 0), day)
    for o in list(cp):
        k = T.key_of(o)
        if k in ("CabinRed", "Cream", "Glass", "Iron", "Steel", "Light", "Snow"):
            bm = bmesh.new()
            bm.from_mesh(o.data)
            mw = o.matrix_world
            kill = [f for f in bm.faces if (mw @ f.calc_center_median()).y > -0.2 * U or abs((mw @ f.calc_center_median()).x) > 3.6 * U
                    or (mw @ f.calc_center_median()).z > (Z0 + EH + 0.4) * U]
            bmesh.ops.delete(bm, geom=kill, context="FACES")
            bm.to_mesh(o.data)
            bm.free()
    sit = V.person(prev, -0.95, -1.75)
    zs = Z0 + EH * PROF[1][0] + 1.55
    for o in sit:
        o.scale.z = 0.62
        o.location.z += zs * U - 0.3 * U
    cp += sit
    tiles.append(C.shot(sc, (-3.4, -3.4, Z0), (3.4, 0.5, Z0 + 7.6), tmp(7), res=RES, samples=40, direction=(0.2, 1.0, 0.2),
                        lens=45, zoom=0.92, label="Intérieur (coupe) : banquette, initiales (dossier), photo encadrée, plafonnier"))
    clear(cp)
    # 8-9. chien de Steve (Mythique)
    ember = V.simple_mat("M_Ember", "E8343F", 0.3, emit=3.5)
    dogm = {"Ember": ember}
    for o in dog["skinned"]:
        k = T.key_of(o)
        if k in dogm:
            o.data.materials[0] = dogm[k]
    acts_old = {n.rsplit("_", 1)[-1]: a for n, _, a in dog["acts_old"]}
    acts_new = {n.rsplit("_", 1)[-1]: a for n, _, a in dog["acts"]}
    cp = dcopy(dog, prev, (0, 0, 0), acts_old["Idle"])
    cp += V.person(prev, 2.6, -0.4)
    sc.frame_set(1)
    tiles.append(C.shot(sc, (-1.2, -2.0, 0), (3.6, 2.4, 5.0), tmp(8), res=RES, samples=40, direction=(1.0, 0.85, 0.45),
                        lens=50, zoom=1.0, label="Chien de Steve, Mythique : robe roux cuivre, collier à liseré de braise, médaillon · avatar 5 studs"))
    clear(cp)
    cp = []
    cp += dcopy(dog, prev, (0, -4.4, 0), acts_new["Sit"])
    cp += dcopy(dog, prev, (0, 0, 0), acts_new["Joy"])
    cp += dcopy(dog, prev, (0, 4.4, 0), acts_old["Walk"])
    cp += V.person(prev, 0.0, 8.0)
    sc.frame_set(17)
    tiles.append(C.shot(sc, (-1.0, -6.4, 0), (1.0, 8.6, 5.0), tmp(9), res=RES, samples=40, direction=(1.0, -0.12, 0.22),
                        lens=50, zoom=1.15, label="Animations : Sit (neuve), Joy (neuve, au sommet du bond), Walk (existante) · avatar 5 studs"))
    sc.frame_set(1)
    clear(cp)
    png = os.path.join(tdir, "hs_tmp_sheet.png")
    W_, H_ = S.save_grid(tiles, 3, png)
    im = bpy.data.images.load(png)
    sc.render.image_settings.file_format = "JPEG"
    sc.render.image_settings.quality = 88
    im.save_render(JPG, scene=sc)
    bpy.data.images.remove(im)
    os.remove(png)
    sc.render.image_settings.file_format = "PNG"
    print(f"SHEET {os.path.relpath(JPG, root)} {W_}x{H_}", flush=True)
    return [os.path.relpath(JPG, root).replace(os.sep, "/")]


renders = render_sheet() if DO_RENDER else []
blend_rel = f"assets/blender/{CAT}/heritage_steve.blend"
V.save_blend(os.path.join(root, blend_rel))

# =========================================================================================================
# 7. Relecture des FBX (scene vide), finition, fiche
models = []
for bb in built:
    s = bb["spec"]
    rr = V.reread(os.path.join(root, bb["fbx_rel"]))
    info = bb["info"]
    ok = rr["triangles"] == bb["tris"] and rr["triangles"] <= s["budget"] and not rr["below_ground"]
    print(f"FBX_REREAD {s['name']} tris={rr['triangles']} parts={len(rr['parts'])} size_studio={rr['size_studio']} "
          f"budget={s['budget']} ok={ok}", flush=True)
    models.append(dict(name=s["name"], folder=s["folder"], fbx=bb["fbx_rel"],
                       fbx_kb=os.path.getsize(os.path.join(root, bb["fbx_rel"])) // 1024, budget=s["budget"], rr=rr,
                       cols=info.get("cols", V.Cols()), markers=info.get("markers", {}), hidden_groups=[],
                       attrs=info.get("attrs", {}), groups_doc=info.get("groups_doc", []), size=rr["size_studio"],
                       parts=len(rr["parts"]), sleep_glass=info.get("sleep_glass", False), transp=info.get("transp", {}),
                       sep_hosts=info.get("sep_hosts", {}), ground_offset=s.get("ground_offset"), ok=ok))
    with open(os.path.join(MDIR, f"{s['file']}_parts.json"), "w", encoding="utf-8") as f:
        json.dump(dict(name=s["name"], triangles=rr["triangles"], parts=rr["parts"], size_studio=rr["size_studio"],
                       markers={k: [round(c, 3) for c in V.rb(p)] for k, (p, _) in info.get("markers", {}).items()},
                       colliders=[c["name"] for c in info.get("cols", [])], date=DATE), f, indent=1, ensure_ascii=False)

drr = A.reread(dog_fbx)
dog_ok = not drr["below_ground"] and drr["max_influences"] <= 4 and drr["triangles"] <= 2500 and len(drr["parts"]) <= 6
print(f"FBX_REREAD {DOG} tris={drr['triangles']} parts={len(drr['parts'])} bones={drr['bones']} skinned={len(drr['skinned'])} "
      f"maxinf={drr['max_influences']} size_studio={drr['size_studio']} below={drr['below_ground']} ok={dog_ok}", flush=True)
an = []
for n, Ln, p in anim_files:
    ra = A.reread(p)
    fr = list(ra["frames"].values())
    print(f"ANIM_REREAD {n} file={os.path.basename(p)} actions={len(ra['actions'])} frames={fr} bones={ra['bones']}", flush=True)
    an.append(dict(name=n, file=os.path.relpath(p, root).replace(os.sep, "/"), length=Ln, frames=fr,
                   seconds=round(Ln / FPS, 2), bones=ra["bones"]))
K.reset_scene()
bpy.ops.import_scene.fbx(filepath=dog_fbx, axis_forward="-Z", axis_up="Y")
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.name.split(".")[0].endswith("_Anchor")]
mn, mx = K.world_bbox(meshes)
dd = (mx - mn) / U
DOG_SIZE = [round(dd.x, 2), round(dd.z, 2), round(dd.y, 2)]
print(f"DOG_BODY_SIZE {DOG_SIZE} (sans _Anchor)", flush=True)

import heritage_steve_docs as HD
HD.write_all(root, DATE, models, dict(rr=drr, size=DOG_SIZE, anims=an, sit=SITC, marks=dog["marks"], ok=dog_ok,
                                      fbx=os.path.relpath(dog_fbx, root).replace(os.sep, "/"),
                                      fbx_kb=os.path.getsize(dog_fbx) // 1024, keys=DOG_KEYS, name=DOG),
             IMG, SKIN_INFO, renders, blend_rel, KEYS)
print(f"HERITAGE_DONE ok={all(m['ok'] for m in models) and dog_ok} renders={len(renders)}", flush=True)
