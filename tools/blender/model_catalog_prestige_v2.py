# model_catalog_prestige_v2.py : OBJETS RARE ET EPIQUE RELEVES A LEUR PALIER DE PRESTIGE (DEC-097, Art Bible §55.5).
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main, rien telecharge.
# Usage : blender --background --factory-startup --python tools/blender/model_catalog_prestige_v2.py -- <racine> [--no-render]
# Produit : assets/blender/catalog/catalog_prestige_v2.blend, assets/models/catalog/<piece>.fbx (+ _parts.json),
#   planches catalog_prestige_v2_sheet.png et catalog_prestige_v2_contexte.png,
#   tools/blender/finish_catalog_prestige_v2_studio.luau, docs/reports/import-catalog-prestige-v2-<date>.md
#
# Decision du Studio Director (2026-12-09) : les 13 objets sous leur palier (8 Epiques, 5 Rares) sont RELEVES (pas de
# changement de rarete). Les modeles deja importes (lots Rare et Epique) recoivent une NOUVELLE VERSION, suffixe `_V2`
# (FinishImport ne remplace jamais un modele deja range) ; le remplacement dans Studio se fera apres le « oui » du createur.
# Les builders d'origine sont reutilises tels quels (model_catalog_epic.py, model_catalog_rare.py, importes sans effet) :
# chaque V2 = la piece d'origine + les ajouts, avec la meme boite `_Anchor` (meme pivot).
import bpy, sys, os, math, json, importlib
import numpy as np
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import tex_tools as T
import chalet_kit as C

E = importlib.import_module("model_catalog_epic")        # builders Epiques (BOX des bases deja mesurees)
RA = importlib.import_module("model_catalog_rare")       # builders Rare
LG = importlib.import_module("model_catalog_legendary")  # profils des skis (FLAT, CURVE, top_at, shell, star)

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "catalog"
S.register_keys({"IceLight": ("BFE6FF", "Neon", 0.30, 0.0, False, "glace lumineuse bleu pale (reprise du lot Rare)"),
                 "Ice": ("B4D7EC", "Ice", 0.12, 0.0, True, "glace translucide (reprise du village)")})

# boites des nouvelles bases d'habillage (FBX du depot, studs Blender)
PLANTER = "assets/models/kit_street/planter_long.fbx"
BANNER = "assets/models/kit_slope/bannerpole_a.fbx"
BOX = {"planter": E.fbx_box(PLANTER), "banner": E.fbx_box(BANNER)}


# =========================================================================================================
def v2(fn, extra, *args, shift_z=0.0):
    """Builder V2 : piece d'origine (sans son ancre), ajouts, puis la MEME ancre qu'a l'origine (meme pivot)."""
    def b(a):
        cap = {}
        oa, oc = E.anchor_about, S.center_box
        E.anchor_about = lambda a_, box: cap.setdefault("box", box)
        S.center_box = lambda a_: cap.setdefault("center", True)
        try:
            info = fn(a, *args)
        finally:
            E.anchor_about, S.center_box = oa, oc
        more = extra(a) or {}
        if shift_z:
            for bm in a.bms.values():
                S.xform(bm.verts, Matrix.Translation((0, 0, shift_z)))
            info["markers"] = {k: ((p[0], p[1], p[2] + shift_z), lk) for k, (p, lk) in info.get("markers", {}).items()}
        if "box" in cap:
            oa(a, cap["box"])
        elif "center" in cap:
            oc(a)
        info.setdefault("markers", {}).update(more.get("markers", {}))
        info["groups_doc"] = more.get("doc", []) + info.get("groups_doc", [])
        if "transp" in more:
            info["transp"] = more["transp"]
        return info
    return b


def bulbs(a, pts, size=0.22, group="Lights"):
    g = a.group
    a.group = group
    for p in pts:
        a.box("Light", (size, size, size * 1.25), tuple(p), rot=(0, 0, R(45)))
    a.group = g


# =========================================================================================================
# 1. DeckchairPlaid (Epique) : capote de toile rayee au-dessus du dossier (S3) + ampoules ambre au bord (L2)
def x_deckchair(a):
    H = E.BK0.lerp(E.BK1, 0.55)            # (y, z) charniere de la capote sur les montants du dossier
    HX, RAD = 1.12, 1.35
    phis = [R(d) for d in (-12, 14, 38, 60)]
    nt = 6

    def P(phi, t, dr=0.0):
        r = RAD * math.sin(t) + dr
        return Vector((HX * math.cos(t) * (1 + dr / RAD), H.x + r * math.sin(phi), H.y + r * math.cos(phi)))
    for phi in phis:                       # arceaux de bois cintre
        pts = [P(phi, math.pi * k / nt) for k in range(nt + 1)]
        for p, q in zip(pts, pts[1:]):
            a.beam("Timber", tuple(p), tuple(q), 0.08, 0.08)
    for s in (-1, 1):
        a.cyl("Timber", 0.12, 0.12, (s * (HX + 0.02), H.x, H.y), rot=(0, R(90), 0), seg=8)
    a.keep_normals.update({"PlaidRed", "FabricCream"})
    for i in range(len(phis) - 1):         # toile rayee (bandes rouge et creme), deux faces
        for j in range(nt):
            key = "PlaidRed" if j % 2 == 0 else "FabricCream"
            b = a.bm(key)
            for off, sg in ((0.02, 1), (-0.02, -1)):
                q = [P(phis[i], math.pi * j / nt, off), P(phis[i + 1], math.pi * j / nt, off),
                     P(phis[i + 1], math.pi * (j + 1) / nt, off), P(phis[i], math.pi * (j + 1) / nt, off)]
                c = sum(q, Vector()) / 4
                out = (c - Vector((c.x, H.x, H.y))) * sg
                f = b.faces.new([b.verts.new(v) for v in q])
                f.normal_update()
                if f.normal.dot(out) < 0:
                    f.normal_flip()
                f.smooth = True
    # 5 ampoules ambre sous l'arceau avant (lueur chaude de l'Epique, §55.2)
    bulbs(a, [P(phis[-1], math.pi * k / 6, -0.12) - Vector((0, 0, 0.06)) for k in range(1, 6)], size=0.18)
    return dict(doc=["**V2 (2026-12-09, palier Épique)** : **capote de toile rayée** rouge et crème sur 4 arceaux de bois cintré, "
                     "au-dessus du dossier (nouvelle silhouette), et 5 **ampoules ambre** sous l'arceau avant (`Lights_Light`, "
                     "Neon #FFB65C, aucune PointLight). Prestige 3/3/2/0/0/0 = 8 (V1 : 5)."])


# 2. CafeAlpine (Epique) : ampoules ambre sous les rives (la lumiere dessine le pignon, L3) + 1 lanterne de fer par pignon
def x_cafe(lvl):
    def f(a):
        c = E.CAFE[lvl]
        M = E.M
        gx, rx = (c["W"] / 2 - 0.01) * M, (c["W"] / 2 + c["ov"]) * M
        cy, hd, wt, ov = c["cy"] * M, c["D"] / 2 * M, c["wt"] * M, c["ov"] * M
        tn = math.tan(R(c["pitch"]))

        def under(y):
            return wt + tn * (hd - abs(y - cy))
        pts = []
        for s in (-1, 1):
            xr = s * (rx + 0.16)
            for sg in (-1, 1):
                p0 = Vector((xr, cy + sg * (hd + ov - 0.05), 0))
                p1 = Vector((xr, cy + sg * 0.05, 0))
                p0.z, p1.z = under(p0.y) + 0.22, under(cy) + 0.22
                for i in range(7):                       # sous la pointe de chaque dent du lambrequin
                    q = p0.lerp(p1, (i + 0.5) / 7)
                    pts.append(Vector((q.x, q.y, q.z - 0.22 - 0.55 - 0.16)))
            V.wall_lantern(a, "R" if s > 0 else "L", s * gx, cy + hd - 0.9, wt - 2.6, s_=0.7)
        bulbs(a, pts, size=0.2)
        return dict(doc=[f"**V2 (2026-12-09, palier Épique)** : 28 **ampoules ambre** sous les pointes des rives découpées "
                         "(`Lights_Light`, Neon #FFB65C, aucune PointLight) : la lumière dessine les deux pignons ; une "
                         "**lanterne de fer forgé** sur potence à chaque pignon, près de l'angle avant. Prestige 2/3/3/0/0/0 = 8 "
                         "(V1 : 5)."])
    return f


# 3. GroomerHangar (Epique) : rampe d'ampoules ambre sous les rives du pignon avant (L3)
def x_hangar(a):
    GWT, PY = 13.2, 13.35
    tn = math.tan(R(32))
    y = PY + 0.5
    pts = []
    for s in (-1, 1):
        xs = [s * (8.0 - k * 0.78) for k in range(10)]
        line = [Vector((x, y, GWT + tn * (9.0 - abs(x)) - 0.25)) for x in xs]
        for p, q in zip(line, line[1:]):
            a.beam("Iron", tuple(p + Vector((0, 0, 0.14))), tuple(q + Vector((0, 0, 0.14))), 0.04, 0.04)
        pts += line
    bulbs(a, pts, size=0.26)
    return dict(doc=["**V2 (2026-12-09, palier Épique)** : **rampe de 20 ampoules ambre** sur un fil de fer sous les rives du "
                     "pignon avant (`Lights_Light`, Neon #FFB65C, aucune PointLight) : la lumière dessine la silhouette du "
                     "garage ; au-dessus du bandeau rouge et du panneau, devant les jambes de force de la version 3. "
                     "Prestige 2/3/3/0/0/0 = 8 (V1 : 7)."])


# 4. HatFur (Epique) : queue de fourrure qui pend dans le dos (S3) + plaque de laiton a cabochon ambre lumineux (L2)
def x_hatfur(a):
    path = [Vector(p) for p in ((0.0, -0.62, 1.0), (0.02, -0.9, 0.76), (0.08, -1.02, 0.42), (0.14, -0.98, 0.05),
                                (0.2, -0.88, -0.3))]
    rad = [0.17, 0.18, 0.16, 0.13, 0.1]
    for i in range(len(path) - 1):
        d = path[i + 1] - path[i]
        rot = d.normalized().to_track_quat("Z", "Y").to_euler()
        a.cyl("FurHat", rad[i], d.length, tuple(path[i]), rot=tuple(rot), seg=8, r2=rad[i + 1], caps=False)
        if i:
            a.ico("FurHat", rad[i], tuple(path[i]), sub=1)
    d = path[-1] - path[-2]
    rot = d.normalized().to_track_quat("Z", "Y").to_euler()
    a.cone("FabricCream", rad[-1], 0.36, tuple(path[-1]), rot=tuple(rot), seg=8)       # bout clair de la queue
    shield = [(-0.16, 0.12), (0.16, 0.12), (0.16, -0.06), (0.0, -0.2), (-0.16, -0.06)]
    a.prism("Brass", shield, 0.04, (0, 0.85, 0.6))
    a.ico("Light", 0.065, (0, 0.88, 0.62), sub=1)
    return dict(markers={"HatAttachment": ((0, 0, 0.55 + 0.55), (0, 1, 0))},
                doc=["**V2 (2026-12-09, palier Épique)** : **queue de fourrure** qui pend dans le dos jusqu'à la nuque (bout "
                     "crème, nouvelle silhouette), **plaque de laiton** sur le rabat avant avec un **cabochon ambre lumineux** "
                     "(`Light`, Neon #FFB65C). Toute la chapka est remontée de 0,55 stud (rien sous le sol) : le repère "
                     "`HatAttachment` suit (sommet de la tête). Prestige 3/3/2/0/0/0 = 8 (V1 : 5)."])


# 5. PisteSignIron (Epique) : couronne de volutes au sommet du cadre (S3) + petite lanterne de fer sur potence (L2)
def x_sign(a):
    e = E.PH + 0.08
    top, y = E.PZ + e, E.PY
    for s in (-1, 1):
        E.spiral_xz(a, "Iron", (s * 0.34, top + 0.36), y, 0.03, 0.3, R(270 if s > 0 else 270), 0.85 * s, w=0.08, seg=7)
        E.spiral_xz(a, "Iron", (s * 0.72, top + 0.16), y, 0.03, 0.16, R(180 if s > 0 else 0), -0.8 * s, w=0.06, seg=5)
    a.cyl("Iron", 0.05, 0.7, (0, y, top), seg=6)
    a.ico("Iron", 0.12, (0, y, top + 0.82), sub=1)
    a.cone("Iron", 0.05, 0.32, (0, y, top + 0.9), seg=6)
    za = top - 0.25
    a.beam("Iron", (e + 0.04, y, za), (e + 0.95, y, za), 0.08, 0.08)
    E.spiral_xz(a, "Iron", (e + 0.32, za - 0.24), y, 0.02, 0.2, R(90), 0.8, w=0.05, seg=5)
    a.box("Iron", (0.05, 0.05, 0.14), (e + 0.85, y, za - 0.11))
    V.lantern(a, (e + 0.85, y, za - 0.18 - 1.55 * 0.5), s=0.5, light_group="Lantern")
    return dict(doc=["**V2 (2026-12-09, palier Épique)** : **couronne de volutes** et épi de fer au sommet du cadre (nouvelle "
                     "silhouette), **petite lanterne de fer** sur potence à droite du panneau (`Lantern_Light`, Neon #FFB65C). "
                     "Prestige 3/3/2/0/0/0 = 8 (V1 : 4)."])


# 6. ArchGarland (Rare) : ampoules chaudes dans les festons (L2)
def x_arch_garland(a):
    zt = RA.BEAM_Z0 - 0.1
    xs = (-RA.POST_X, -RA.POST_X / 3, RA.POST_X / 3, RA.POST_X)
    pts = []
    for face in (-1, 1):
        y = face * (RA.FACE_Y + 0.45)
        for x0, x1 in zip(xs, xs[1:]):
            sw = RA.swag(x0, x1, y, zt, 1.3)
            for k in (1, 3, 5):
                p = Vector(sw[k])
                pts.append(Vector((p.x, y + face * 0.12, p.z - 0.55)))
    bulbs(a, pts, size=0.26)
    return dict(doc=["**V2 (2026-12-09, palier Rare)** : 18 **ampoules chaudes** accrochées sous les festons de sapin "
                     "(`Lights_Light`, Neon #FFB65C, aucune PointLight). Prestige 1/2/2/0/0/0 = 5 (V1 : 3)."])


# 7. InnFlowerBox (Rare) : guirlande de sapin a petites ampoules sur la jardiniere (nouvelle piece, au pivot du bac)
def b_planter_garland(a):
    W, D, H = 6.0, 2.6, 2.0
    y = D / 2 + 0.16
    pts = []
    for x0, x1 in ((-2.85, 0.0), (0.0, 2.85)):
        sw = RA.swag(x0, x1, y, H + 0.05, 0.5, n=6)
        RA.fir_rope(a, sw, r=0.2)
        pts += [Vector((p[0], y + 0.1, p[2] - 0.24)) for p in sw[1:6:2]]
    for x in (-2.85, 0.0, 2.85):
        a.ico("Red", 0.16, (x, y + 0.12, H + 0.1), sub=1)
        for s in (-1, 1):
            a.ico("Red", 1.0, (x + s * 0.16, y + 0.1, H + 0.12), scale=(0.17, 0.06, 0.11), rot=(0, R(-s * 18), 0), sub=1)
    bulbs(a, pts, size=0.18)
    E.anchor_about(a, BOX["planter"])
    return dict(cols=V.Cols(), markers={}, attrs={"OverlayOf": '"MET_KitStreet_Planter_Long"'}, groups_doc=[
        "**Nouvelle pièce (2026-12-09, palier Rare de `InnFlowerBox`)** : habillage de `MET_KitStreet_Planter_Long` (même "
        "pivot : boîte `_Anchor` centrée sur le bac, même hauteur) : 2 festons de sapin sur la face avant du bac, 3 nœuds "
        "rouges, 6 **petites ampoules chaudes** (`Lights_Light`, Neon #FFB65C). Avec les rideaux `MET_Facade_Curtains_A` "
        "(inchangés). Prestige de l'objet : 1/2/2/0/0/0 = 5 (avant : 3).", "Aucune collision (celle du bac suffit)."])


# 8. GateBanners (Rare) : fanion a deux pointes en haut du mat, frange et glands au bas de la banniere (D2)
def b_banner_trim(a):
    a.cyl("Iron", 0.05, 1.3, (0, 0, 12.88), seg=6)
    a.prism("Red", [(0.06, 0.0), (1.65, -0.2), (1.25, -0.36), (1.65, -0.52), (0.06, -0.72)], 0.04, (0, 0, 14.12))
    a.box("FabricCream", (2.3, 0.12, 0.1), (1.475, 0, 6.3))
    for k in range(10):
        x = 0.45 + k * 0.23
        a.cone("FabricCream", 0.045, 0.42, (x, 0, 6.27), rot=(R(180), 0, 0), seg=4, smooth=False)
    for x in (0.38, 2.57):
        a.ico("Brass", 0.1, (x, 0, 6.18), sub=1)
        a.cone("Rope", 0.11, 0.62, (x, 0, 6.1), rot=(R(180), 0, 0), seg=6)
    E.anchor_about(a, BOX["banner"])
    return dict(cols=V.Cols(), markers={}, attrs={"OverlayOf": '"MET_KitSlope_BannerPole_A"'}, groups_doc=[
        "**Nouvelle pièce (2026-12-09, palier Rare de `GateBanners`)** : habillage de `MET_KitSlope_BannerPole_A` (même pivot) : "
        "**fanion rouge à deux pointes** sur une hampe au-dessus de la pomme du mât, **frange crème** et 2 **glands** (laiton et "
        "corde) au bas de la bannière. Un habillage par mât (2 mâts par portique). Prestige de l'objet : 2/2/0/0/0/0 = 4 "
        "(avant : 3).", "Aucune collision."])


# 9. SkisGlacier (Rare) : carres de glace translucides et cristaux de glace lumineux (nouvelle piece, au CFrame des skis)
def ski_edges(a, key, x, w, h, out=0.02, z_frac=0.55, tip=True):
    for s_ in (-1, 1):
        for (ya, hwa, ta), (yb, hwb, tb) in zip(LG.FLAT[1:], LG.FLAT[2:]):
            a.beam(key, (x + s_ * (hwa + out), ya, LG.LIFT + ta * z_frac), (x + s_ * (hwb + out), yb, LG.LIFT + tb * z_frac), w, h)
        if tip:
            prev = Vector((x + s_ * (LG.FLAT[-1][1] + out), LG.FLAT[-1][0], LG.LIFT + LG.FLAT[-1][2] * z_frac))
            for d, hw, th in LG.CURVE[:3]:
                cy_ = LG.Y_BEND + LG.RT * math.sin(R(d))
                cz = LG.LIFT + LG.RT * (1 - math.cos(R(d))) + th * z_frac * math.cos(R(d))
                q = Vector((x + s_ * (hw + out), cy_ - th * z_frac * math.sin(R(d)), cz))
                a.beam(key, tuple(prev), tuple(q), w, h)
                prev = q


def b_skis_glacier(a):
    for x in (-LG.GAP / 2, LG.GAP / 2):
        ski_edges(a, "Ice", x, 0.04, 0.06)
        t = LG.top_at(1.25)
        for k, (dx, dy, h, tilt) in enumerate(((0.0, 0.0, 0.2, 0), (-0.06, 0.05, 0.13, -22), (0.06, -0.04, 0.12, 24))):
            a.cone("IceLight", 0.05, h, (x + dx, 1.25 + dy, t), rot=(0, R(tilt), 0), seg=6, smooth=False)
    V.anchor(a, *LG.SKI_BOX)
    return dict(cols=V.Cols(), markers={}, transp={"Ice": 0.3}, groups_doc=[
        "**Nouvelle pièce (2026-12-09, palier Rare de `SkisGlacier`)** : se pose **au même CFrame** que `MET_Skis_Emile` "
        "(même boîte `_Anchor`, `FinishImport` avec `groundOffset = -0.05`) : **carres de glace translucides** le long des deux "
        "chants de chaque ski jusqu'à la spatule (`Ice`, transparence 0,3 posée par la finition) et un **bouquet de 3 cristaux "
        "de glace lumineux** devant la fixation (`IceLight`, Neon bleu pâle). Avec l'image `MET_SkiTop_Glacier.png` (inchangée). "
        "Prestige 1/2/2/0/0/0 = 5 (avant : 1, égal aux Communs)."])


# 10. SkisCarbon (Epique) : kit carbone (spatule en pointe, plaques et fixations noir et laiton, filets ambre lumineux)
def b_skis_carbon(a):
    tip = [((LG.Y_BEND + LG.RT * math.sin(R(d)), LG.LIFT + LG.RT * (1 - math.cos(R(d)))), (-math.sin(R(d)), math.cos(R(d))),
            hw, th) for d, hw, th in LG.CURVE]
    tail = [((y, LG.LIFT), (0.0, 1.0), hw, th) for y, hw, th in LG.FLAT[:2]]
    for x in (-LG.GAP / 2, LG.GAP / 2):
        LG.shell(a, "Iron", x, tip)
        LG.shell(a, "Iron", x, tail)
        d = R(72)
        tp = Vector((x, LG.Y_BEND + LG.RT * math.sin(d), LG.LIFT + LG.RT * (1 - math.cos(d))))
        a.cone("Iron", 0.055, 0.1, tuple(tp), rot=(R(-18), 0, 0), seg=6, smooth=False)       # pointe de la spatule
        a.cone("Iron", 0.06, 0.1, (x, -2.36, LG.LIFT + 0.03), rot=(R(90), 0, 0), seg=6, smooth=False)  # pointe du talon
        top = LG.top_at(0.2)
        a.bx("Iron", (x - 0.15, -0.55, top - 0.004), (x + 0.15, 0.72, top + 0.03))           # plaque de fixation
        for s in (-1, 1):
            a.bx("Brass", (x + s * 0.165 - 0.02, 0.29, top + 0.03), (x + s * 0.165 + 0.02, 0.63, top + 0.19))
        a.bx("Brass", (x - 0.16, 0.62, top + 0.03), (x + 0.16, 0.7, top + 0.09))
        a.bx("Brass", (x - 0.14, -0.52, top + 0.03), (x + 0.14, -0.06, top + 0.06))
        ski_edges(a, "Light", x, 0.016, 0.022, out=0.012, z_frac=0.5)
    V.anchor(a, (-0.65, -2.65, 0.0), (0.65, 2.65, 0.64))   # pointe de spatule : boite symetrique (meme pivot)
    return dict(cols=V.Cols(), markers={}, groups_doc=[
        "**Nouvelle pièce (2026-12-09, palier Épique de `SkisCarbon`)** : se pose **au même CFrame** que `MET_Skis_Emile` "
        "(boîte `_Anchor` centrée sur celle des skis, allongée à 5,30 studs pour les pointes : même pivot ; `groundOffset = -0.05`) : "
        "spatules et talons gainés de **carbone noir** (`Iron`) terminés en "
        "**pointe**, plaques de fixation noires, joues, butées et talonnières de **laiton**, **filets ambre lumineux** le long "
        "des deux chants (`Light`, Neon #FFB65C) : la lumière dessine le ski. Avec l'image `MET_SkiTop_Carbon.png` "
        "(inchangée). Prestige 2/3/3/0/0/0 = 8 (avant : 2).", "Même vitesse que les skis offerts (apparence seulement, DEC-087)."])


# =========================================================================================================
SPECS, ROLE, REPL = [], {}, {}


def add(name, fn, budget, role, replaces=None, args=()):
    SPECS.append(dict(name=name, builder=fn, folder="Catalog", budget=budget, file=name.replace("MET_", "").lower(), short=name,
                      args=args))
    ROLE[name] = role
    if replaces:
        REPL[name] = replaces


add("MET_Decor_Deckchair_Plaid_V2", v2(E.b_deckchair, x_deckchair), 1700,
    "`DeckchairPlaid` (Épique, Decor) : capote rayée et ampoules", "MET_Decor_Deckchair_Plaid")
add("MET_Facade_CafeAlpine_L1_V2", v2(E.b_cafe_alpine, x_cafe("L1"), "L1"), 1600,
    "`CafeAlpine` (Épique, Facade) : café niv. 2, rives lumineuses et lanternes", "MET_Facade_CafeAlpine_L1")
add("MET_Facade_CafeAlpine_L2_V2", v2(E.b_cafe_alpine, x_cafe("L2"), "L2"), 1600,
    "`CafeAlpine` (Épique, Facade) : café niv. 3, rives lumineuses et lanternes", "MET_Facade_CafeAlpine_L2")
add("MET_Facade_GroomerHangar_V2", v2(E.b_groomer_hangar, x_hangar), 2600,
    "`GroomerHangar` (Épique, Facade) : rampe d'ampoules du pignon", "MET_Facade_GroomerHangar")
add("MET_Acc_HatFur_V2", v2(E.b_hat_fur, x_hatfur, shift_z=0.55), 1300,
    "`HatFur` (Épique, Outfit) : queue de fourrure et cabochon", "MET_Acc_HatFur")
add("MET_Sign_PisteIron_Frame_V2", v2(E.b_sign_iron, x_sign), 1200,
    "`PisteSignIron` (Épique, Sign) : couronne de volutes et lanterne", "MET_Sign_PisteIron_Frame")
add("MET_Decor_ArchGarland_V2", v2(RA.b_arch_garland, x_arch_garland), 1700,
    "`ArchGarland` (Rare, Sign) : festons à ampoules", "MET_Decor_ArchGarland")
add("MET_Decor_PlanterGarland_A", b_planter_garland, 900, "`InnFlowerBox` (Rare, Facade) : guirlande lumineuse des jardinières")
add("MET_Decor_BannerTrim_A", b_banner_trim, 500, "`GateBanners` (Rare, Sign) : fanion, frange et glands")
add("MET_Skis_Glacier_Kit", b_skis_glacier, 700, "`SkisGlacier` (Rare, Skis) : carres de glace et cristaux")
add("MET_Skis_Carbon_Kit", b_skis_carbon, 900, "`SkisCarbon` (Épique, Skis) : kit carbone")

OLD_FBX = {"MET_Decor_Deckchair_Plaid_V2": "assets/models/catalog/decor_deckchair_plaid.fbx",
           "MET_Sign_PisteIron_Frame_V2": "assets/models/catalog/sign_pisteiron_frame.fbx",
           "MET_Acc_HatFur_V2": "assets/models/catalog/acc_hatfur.fbx"}


# =========================================================================================================
def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
        for o in b["objs"]:
            k = T.key_of(o)
            if k == "IceLight":
                o.data.materials[0] = V.simple_mat("M_IceLight_glow", "BFE6FF", 0.3, emit=2.5)
            if k == "Ice":
                o.data.materials[0] = V.simple_mat("M_Ice_prev", "B4D7EC", 0.1, alpha=0.7)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "pv_tmp", ref, res=(560, 430), samples=24)
    S.save_grid(t, 4, os.path.join(mdir, "catalog_prestige_v2_sheet.png"))
    print("SHEET catalog_prestige_v2_sheet.png", flush=True)
    for o in ref:
        o.hide_render = True
    by = {b["spec"]["name"]: b["objs"] for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    tiles, junk = [], []

    def show(objs, on=True):
        for o in objs:
            o.hide_render = (not on) or o.name.split(".")[0].endswith("_Anchor")

    def pair(old_rel, name, dx, mn, mx, label, base_rel=None, direction=(0.9, 1.0, 0.55), lens=45, extra_hide=()):
        """V1 (ou base) a gauche, V2 a droite (sur sa base si base_rel)."""
        objs = []
        if old_rel:
            if base_rel:
                for o in S.import_fbx_piece(root, base_rel, prev):
                    o.location.x -= dx * U
                    objs.append(o)
            for o in S.import_fbx_piece(root, old_rel, prev):
                o.location.x -= dx * U
                objs.append(o)
        if base_rel:
            objs += S.import_fbx_piece(root, base_rel, prev)
        for o in objs:
            o.hide_render = o.name.split(".")[0].endswith("_Anchor") or any(h in o.name for h in extra_hide)
        show(by[name])
        out = C.shot(sc, mn, mx, os.path.join(mdir, f"pv_ctx_{name}.png"), label=label, res=(700, 560), samples=32,
                     direction=direction, lens=lens, zoom=1.0)
        for o in objs:
            o.hide_render = True
        show(by[name], False)
        junk.extend(objs)
        tiles.append(out)
    pair("assets/models/catalog/decor_deckchair_plaid.fbx", "MET_Decor_Deckchair_Plaid_V2", 3.4, (-4.8, -2.6, 0), (1.6, 2.6, 4.0),
         "DeckchairPlaid : V2 (à gauche) · V1")
    # cafe : la base seule sous la V2
    base = S.import_fbx_piece(root, E.BASES["cafe_l1"], prev)
    show(by["MET_Facade_CafeAlpine_L1_V2"])
    for o in base:
        o.hide_render = o.name.split(".")[0].endswith("_Anchor")
    (mn, mx) = E.BOX["cafe_l1"]
    tiles.append(C.shot(sc, mn, mx, os.path.join(mdir, "pv_ctx_cafe.png"), res=(700, 560), samples=32,
                        direction=(1.0, 0.75, 0.45), lens=40, zoom=1.05, label="CafeAlpine V2 sur Cafe_L1"))
    for o in base:
        o.hide_render = True
    show(by["MET_Facade_CafeAlpine_L1_V2"], False)
    junk += base
    base = S.import_fbx_piece(root, E.BASES["garage"], prev)
    E.tint_wooddark(base, E.BURNT)
    ov = by["MET_Facade_GroomerHangar_V2"]
    E.tint_wooddark(ov, E.BURNT)
    show(ov)
    for o in base:
        o.hide_render = o.name.split(".")[0].endswith("_Anchor")
    (mn, mx) = E.BOX["garage"]
    tiles.append(C.shot(sc, mn, mx, os.path.join(mdir, "pv_ctx_garage.png"), res=(700, 560), samples=32,
                        direction=(0.6, 1.0, 0.45), lens=40, zoom=1.0, label="GroomerHangar V2 sur le garage v3"))
    for o in base:
        o.hide_render = True
    show(ov, False)
    junk += base
    # panneau : V1 a gauche, V2 a droite (chacun sur le panneau vert)
    sg = []
    for dx in (-3.0, 3.0):
        for o in S.import_fbx_piece(root, "assets/models/signage/sign_piste_green.fbx", prev):
            o.location.x += dx * U
            sg.append(o)
    for o in S.import_fbx_piece(root, "assets/models/catalog/sign_pisteiron_frame.fbx", prev):
        o.location.x -= 3.0 * U
        sg.append(o)
    for o in sg:
        o.hide_render = o.name.split(".")[0].endswith("_Anchor")
    v2c = S.place_copy(by["MET_Sign_PisteIron_Frame_V2"], prev, (3.0, 0, 0), 0.0)
    tiles.append(C.shot(sc, (-5.0, -0.8, 0.0), (5.5, 0.8, 8.2), os.path.join(mdir, "pv_ctx_sign.png"), res=(700, 560), samples=32,
                        direction=(0.25, 1.0, 0.15), lens=45, zoom=1.0, label="PisteSignIron : V2 (à gauche) · V1"))
    for o in sg + v2c:
        o.hide_render = True
    junk += sg + v2c
    # arche + guirlande V2
    arch = S.import_fbx_piece(root, "assets/models/landmarks/welcome_arch.fbx", prev)
    for o in arch:
        o.hide_render = o.name.split(".")[0].endswith("_Anchor")
    show(by["MET_Decor_ArchGarland_V2"])
    tiles.append(C.shot(sc, (-16.0, -3.0, 0.0), (16.0, 3.0, 22.5), os.path.join(mdir, "pv_ctx_arch.png"), res=(700, 560),
                        samples=32, direction=(0.35, -1.0, 0.25), lens=40, zoom=1.05, label="ArchGarland V2 (festons à ampoules)"))
    for o in arch:
        o.hide_render = True
    show(by["MET_Decor_ArchGarland_V2"], False)
    junk += arch
    # jardiniere + guirlande, mat a banniere + habillage
    pl = S.import_fbx_piece(root, PLANTER, prev)
    bn = S.import_fbx_piece(root, BANNER, prev)
    for o in bn:
        o.location.x += 6.0 * U
    for o in pl + bn:
        o.hide_render = o.name.split(".")[0].endswith("_Anchor")
    show(by["MET_Decor_PlanterGarland_A"])
    tr = S.place_copy(by["MET_Decor_BannerTrim_A"], prev, (6.0, 0, 0), 0.0)
    tiles.append(C.shot(sc, (-3.5, -2.0, 0.0), (9.5, 2.0, 14.5), os.path.join(mdir, "pv_ctx_planter_banner.png"), res=(700, 560),
                        samples=32, direction=(0.35, 1.0, 0.3), lens=45, zoom=1.0,
                        label="InnFlowerBox (jardinière) · GateBanners (mât)"))
    for o in pl + bn + tr:
        o.hide_render = True
    show(by["MET_Decor_PlanterGarland_A"], False)
    junk += pl + bn + tr
    # skis glacier et carbone (avec leur image)
    skis = S.import_fbx_piece(root, "assets/models/skis/skis_emile.fbx", prev)
    skis2 = S.place_copy(skis, prev, (2.2, 0, 0), 0.0)
    for grp, img in ((skis, "MET_SkiTop_Glacier.png"), (skis2, "MET_SkiTop_Carbon.png")):
        m = T.image_mat(f"M_top_{img}", os.path.join(root, "assets/textures/skis", img), rough=0.35)
        for o in grp:
            o.data = o.data.copy()
            o.hide_render = o.name.split(".")[0].endswith("_Anchor") or "_Stripe_" in o.name
            if T.key_of(o) == "SkiTop":
                o.data.materials[0] = m
    show(by["MET_Skis_Glacier_Kit"])
    kc = S.place_copy(by["MET_Skis_Carbon_Kit"], prev, (2.2, 0, 0), 0.0)
    tiles.append(C.shot(sc, (-1.0, -2.8, 0.0), (3.2, 2.8, 0.8), os.path.join(mdir, "pv_ctx_skis.png"), res=(700, 560),
                        samples=32, direction=(0.55, -0.6, 0.9), lens=50, zoom=1.0, label="SkisGlacier (kit) · SkisCarbon (kit)"))
    for o in skis + skis2 + kc:
        o.hide_render = True
    show(by["MET_Skis_Glacier_Kit"], False)
    junk += skis + skis2 + kc
    # chapka V1 et V2 sur une tete de 1,2 stud
    heads = []
    for dx in (-1.3, 1.3):
        bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.6 * U, depth=1.2 * U, location=(dx * U, 0, 0.6 * U))
        h = bpy.context.active_object
        for c in h.users_collection:
            c.objects.unlink(h)
        prev.objects.link(h)
        h.data.materials.append(V.simple_mat("M_RefHead", "E8C9A6", 0.6))
        heads.append(h)
    old = [o for o in S.import_fbx_piece(root, "assets/models/catalog/acc_hatfur.fbx", prev)]
    for o in old:
        o.location += Vector((-1.3, 0, 1.2 - 0.55)) * U
        o.hide_render = o.name.split(".")[0].endswith("_Anchor")
    hat = S.place_copy(by["MET_Acc_HatFur_V2"], prev, (1.3, 0, 1.2 - 1.1), 0.0)
    tiles.append(C.shot(sc, (-2.4, -1.4, 0.0), (2.4, 1.2, 2.0), os.path.join(mdir, "pv_ctx_hat.png"), res=(700, 560), samples=32,
                        direction=(0.9, -1.0, 0.3), lens=50, zoom=1.0, label="HatFur : V1 (à gauche) · V2 (vue de dos)"))
    for o in heads + old + hat:
        o.hide_render = True
    junk += heads + old + hat
    S.save_grid(tiles, 3, os.path.join(mdir, "catalog_prestige_v2_contexte.png"))
    print("SHEET catalog_prestige_v2_contexte.png", flush=True)
    for o in junk + ref:
        try:
            bpy.data.objects.remove(o)
        except ReferenceError:
            pass
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/catalog_prestige_v2_sheet.png", f"assets/models/{CAT}/catalog_prestige_v2_contexte.png"]


def sections(models):
    rows = ["| Modèle | Objet du catalogue | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |", "|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        rows.append(f"| `{m['name']}` | {ROLE[m['name']]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / "
                    f"{m['budget']} | {len(m['rr']['parts'])} |")
    repl = ["Le remplacement se fait **après le « oui » du créateur** pour ce lot. `FinishImport` ne remplace jamais un modèle "
            "déjà rangé : la V2 est rangée **à côté** de la V1 (`ReplicatedStorage.MET_Assets.Catalog`), puis le code (Lead) "
            "pointe sur la V2 ; la V1 reste rangée (retour arrière possible) jusqu'à décision.", "",
            "| Modèle importé (V1, Asset ID) | Nouvelle version | Ce qui change |", "|---|---|---|"]
    ids = {"MET_Decor_Deckchair_Plaid": "84281754207611", "MET_Facade_CafeAlpine_L1": "106736220752877",
           "MET_Facade_CafeAlpine_L2": "110271631287198", "MET_Facade_GroomerHangar": "87085613638947",
           "MET_Acc_HatFur": "133163495781639", "MET_Sign_PisteIron_Frame": "137740854243304",
           "MET_Decor_ArchGarland": "131927254473783"}
    what = {"MET_Decor_Deckchair_Plaid_V2": "capote rayée + 5 ampoules", "MET_Facade_CafeAlpine_L1_V2": "28 ampoules + 2 lanternes",
            "MET_Facade_CafeAlpine_L2_V2": "28 ampoules + 2 lanternes", "MET_Facade_GroomerHangar_V2": "rampe de 20 ampoules",
            "MET_Acc_HatFur_V2": "queue de fourrure + plaque et cabochon ; repère `HatAttachment` déplacé (+0,55)",
            "MET_Sign_PisteIron_Frame_V2": "couronne de volutes + lanterne", "MET_Decor_ArchGarland_V2": "18 ampoules"}
    for n, o in REPL.items():
        repl.append(f"| `{o}` ({ids[o]}) | `{n}` | {what[n]} |")
    repl += ["", "Nouvelles pièces (rien à remplacer) : `MET_Decor_PlanterGarland_A` (au pivot de chaque "
             "`MET_KitStreet_Planter_Long` de l'auberge), `MET_Decor_BannerTrim_A` (au pivot de chaque `MET_KitSlope_BannerPole_A` "
             "du portique), `MET_Skis_Glacier_Kit` et `MET_Skis_Carbon_Kit` (au CFrame de `MET_Skis_Emile`, avec leur image déjà "
             "envoyée : Glacier 73706571271200, Carbone 78605661098550)."]
    fx = ["Effets relevés sans modèle ni nouvelle image (réglages pour le Lead ; **même total de particules que l'effet "
          "gratuit** : le taux est partagé entre les deux émetteurs) :", "",
          "- `TrailFlakes` (Rare, 0/1/0/3/0/0 = 4, avant 3) : émetteur 1 = `MET_FX_Snowflake6.png` (inchangé), émetteur 2 = "
          "poudre `MET_FX_SnowPuff.png` (lot Commun) `Color` #EAF6FF, `Size` 0,6 → 1,2, `Transparency` 0,3 → 1 ; chaque "
          "émetteur prend la moitié du `Rate` de la trace gratuite.",
          "- `TrailGoldDust` (Épique, 1/2/2/3/0/0 = 8, avant 5) : émetteur 1 = `MET_FX_GoldDust.png` (inchangé), `LightEmission` "
          "1 (au lieu de 0,8), `SpreadAngle` (40 ; 40) (gerbe plus large) ; émetteur 2 = éclats `MET_FX_FrostSparkle.png` (lot "
          "Commun) teintés #FFD27A, `Size` 0 → 0,5 → 0, `Lifetime` 0,4 à 0,7 s, `LightEmission` 1 ; moitié du taux chacun.",
          "- `PartyLanterns` (Épique, 2/2/2/3/0/0 = 9, avant 6) : émetteur 1 = `MET_FX_PaperLantern.png` (inchangé), `Size` "
          "1,6 → 2,0 (lanternes plus grandes), `LightEmission` 1 (halo plus fort) ; émetteur 2 = étincelles "
          "`MET_FX_FireworkSpark.png` teintées #FFB65C qui montent avec les lanternes (`Speed` 4 à 6, `Lifetime` 1 à 1,5 s, "
          "`Size` 0,25 → 0) ; moitié du taux chacun.",
          "Aucune image nouvelle : `MET_FX_SnowPuff.png`, `MET_FX_FrostSparkle.png` et `MET_FX_FireworkSpark.png` sont celles du "
          "lot Commun (à envoyer avec lui)."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Modèles à remplacer dans Studio (après accord)", repl),
            ("Effets relevés (réglages)", fx)]


INTRO = ["Décision du Studio Director (2026-12-09) sur l'échelle de prestige (DEC-097, Art Bible §55.5) : les **13 objets sous "
         "leur palier** (8 Épiques, 5 Rares) sont **relevés** à leur palier, sans changer de rareté, et les 3 ordres cassés "
         "(Decor, Skis : Glacier, Carbone) sont réparés. Notes visées tenues **sans** le scintillement `Glint` et sans "
         "mouvement (réservé à Légendaire).",
         "11 modèles : 7 **nouvelles versions** (`_V2`) de modèles déjà importés (lots Rare et Épique) et 4 nouvelles pièces ; "
         "3 effets relevés par leurs réglages seulement ; aucune nouvelle image. Planches : `catalog_prestige_v2_sheet.png` "
         "(chaque pièce seule, avatar de 5 studs) et `catalog_prestige_v2_contexte.png` (V1 et V2 côte à côte, habillages sur "
         "leur base)."]
LIMITS = ["Rien n'est importé ; aucune capture Studio (qualité haute et basse à faire à l'import, DEC-025).",
          "Remplacement des V1 : après le « oui » du créateur, par le Studio Director (import) et le Lead (code qui pointe sur la "
          "V2) ; les V1 restent rangées pour revenir en arrière.",
          "`HatFur_V2` : le repère `HatAttachment` n'est plus à la même hauteur dans le modèle (chapka remontée de 0,55 stud "
          "pour garder la queue au-dessus du sol) ; la pose se fait toujours par l'Attachment, rien à changer dans le code.",
          "Teintes Neon et transparence de la glace (`Ice` 0,3) à vérifier en qualité basse dans Studio."]

if __name__ == "__main__":
    models = V.run_pipeline(root, "model_catalog_prestige_v2.py", "catalog_prestige_v2", "Catalogue : Rare et Épique relevés (V2)",
                            SPECS, render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                            finish_title="catalogue, Rare et Épique relevés (V2)", category=CAT, fiche_prefix="import",
                            finish_prefix="finish")
    print(f"PRESTIGE_V2_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
    d = dict(title="Catalogue : Rare et Épique relevés (V2)", script="model_catalog_prestige_v2.py",
             blend=f"assets/blender/{CAT}/catalog_prestige_v2.blend", models=models,
             renders=([f"assets/models/{CAT}/catalog_prestige_v2_sheet.png", f"assets/models/{CAT}/catalog_prestige_v2_contexte.png"]
                      if DO_RENDER else []),
             finish="finish_catalog_prestige_v2_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
    V.write_fiche(os.path.join(root, "docs", "reports", f"import-catalog-prestige-v2-{V.TODAY}.md"), d)
    print("FICHE_DONE", flush=True)
