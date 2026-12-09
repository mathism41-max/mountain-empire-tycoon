# model_tree_lot2.py : objets visibles de l'arbre de competences v2, LOT 2 : les emplacements du lot 1 du code restes en
# forme provisoire (src/shared/Config/SkillVisuals.luau, `asset = nil`), d'apres docs/design/ARBRE_COMPETENCES_XP.md §2.3.
# Proprietaire : art-blender-artist. Blender 5.3 headless.
# Usage : blender --background --factory-startup --python tools/blender/model_tree_lot2.py -- <racine> [--no-render]
# Produit : assets/blender/tree/lot2.blend, assets/models/tree/<objet>.fbx (+ _parts.json), assets/models/tree/lot2_sheet.png,
#   tools/blender/finish_tree_lot2_studio.luau, docs/reports/import-arbre-lot2-<date>.md
#
# Conventions identiques au lot 1 (model_tree_lot1.py, Art Bible §20-§23, §34) : construction en STUDS, export en METRES
# (1 stud = 0,28 m) ; origine au sol au CENTRE de la boite (2 micro-tetraedres `_Anchor`) ; avant = +Y Blender = -Z Roblox ;
# une MeshPart par matiere et par groupe nomme ; aucune MeshPart ne collisionne (Parts simples posees par la finition) ;
# reperes = Attachments sous `Markers` ; aucun texte, aucun chiffre, aucune marque (DEC-050) ; bois naturels, une seule
# couleur vive par objet (§20) ; aucune lumiere (Neon seulement, pose par le client) ; fumee, vapeur et notes de musique =
# reperes pour des particules du code, pas de maillage.
# Personnages (saisonnier, technicien, photographe, serveur) : PNJ deja importes (MET_NPC_*) + accessoire modele ici
# (plateforme, trepied, plateau) ; aucun nouveau personnage (voir la fiche).
# Reutilisation (DEC-084) : caisse, palette, tasse, pupitre, roue et cabine de vehicule sont des fonctions communes.
import bpy, sys, os, math
from contextlib import contextmanager
import numpy as np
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

# Cles du lot 2 (et du lot 1 reutilisees) : couleur et matiere posees par la finition (table EXTRA)
TREE_KEYS = {
    "Screen": ("8FD3F5", "Neon", 0.30, 0.0, False, "ecran lumineux (pupitre de commande du teleski)"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton : caisse enregistreuse, crepieres, pieces"),
    "Fire": ("FF8A3A", "Neon", 0.30, 0.0, False, "braises (poele de la gare)"),
    "PaintGreen": ("3C6B4E", "SmoothPlastic", 0.50, 0.0, True, "peinture vert sapin : moteur revise, camion de livraison"),
    "Cocoa": ("5C3A24", "SmoothPlastic", 0.30, 0.0, False, "chocolat chaud et the dans les tasses"),
    "Crepe": ("D9A55B", "SmoothPlastic", 0.60, 0.0, False, "crepes dorees, meules de fromage"),
}
for _k, _v in TREE_KEYS.items():
    V.VILLAGE_KEYS[_k] = _v
    K.PALETTE.setdefault(_k, _v)

UP = (0, 0, 1)


# =========================================================================================================
# Outils communs
@contextmanager
def grp(a, name):
    g = a.group
    a.group = name
    try:
        yield
    finally:
        a.group = g


def center_box(a, pad=0.0):
    """Boite centree sur l'origine (X, Y), posee au sol : pivot de FinishImport = origine du script (comme le lot 1)."""
    a.group = None
    hx = hy = zt = 0.0
    for b in a.bms.values():
        for v in b.verts:
            hx, hy, zt = max(hx, abs(v.co.x)), max(hy, abs(v.co.y)), max(zt, v.co.z)
    V.anchor(a, (-hx - pad, -hy - pad, 0.0), (hx + pad, hy + pad, zt))
    return hx, hy, zt


def info(cols, markers, doc, **kw):
    d = dict(cols=cols, markers=markers, groups_doc=doc)
    d.update(kw)
    return d


def crate(a, mn, mx, key="WoodLight", frame="Timber", open_top=False, t=0.12):
    """Caisse de bois a lattes : corps (ou 5 parois si ouverte), montants d'angle et ceinture sombres. Renvoie le dessus."""
    (x0, y0, z0), (x1, y1, z1) = mn, mx
    if open_top:
        a.bx(key, (x0, y0, z0), (x1, y1, z0 + t))
        a.bx(key, (x0, y0, z0), (x1, y0 + t, z1))
        a.bx(key, (x0, y1 - t, z0), (x1, y1, z1))
        a.bx(key, (x0, y0 + t, z0), (x0 + t, y1 - t, z1))
        a.bx(key, (x1 - t, y0 + t, z0), (x1, y1 - t, z1))
    else:
        a.bx(key, (x0, y0, z0), (x1, y1, z1))
    c = 0.16
    for x in (x0, x1):
        for y in (y0, y1):
            a.bx(frame, (x - c / 2, y - c / 2, z0), (x + c / 2, y + c / 2, z1 + 0.01))
    zm = (z0 + z1) / 2
    for y in (y0 - 0.04, y1 + 0.04):
        a.bx(frame, (x0, y - 0.04, zm - 0.09), (x1, y + 0.04, zm + 0.09))
    return z1


def pallet(a, cx, cy, w, d, z0=0.0):
    """Palette : 3 traverses sombres le long de Y, 5 planches de dessus le long de X. Renvoie le dessus (z)."""
    for i in (-1, 0, 1):
        x = cx + i * (w / 2 - 0.2)
        a.bx("Timber", (x - 0.2, cy - d / 2, z0), (x + 0.2, cy + d / 2, z0 + 0.3))
    n = 5
    pw = (d - 0.1 * (n - 1)) / n
    for i in range(n):
        y = cy - d / 2 + i * (pw + 0.1)
        a.bx("WoodLight", (cx - w / 2, y, z0 + 0.3), (cx + w / 2, y + pw, z0 + 0.45), grain=(1, 0, 0))
    return z0 + 0.45


def cup(a, x, y, z, key="White", liquid="Cocoa", r=0.17, h=0.36, handle=True):
    """Tasse pleine (corps, surface du liquide, anse). Renvoie le point de vapeur (au-dessus du liquide)."""
    a.cyl(key, r, h, (x, y, z), seg=8)
    a.cyl(liquid, r * 0.82, 0.03, (x, y, z + h), seg=6)
    if handle:
        a.bx(key, (x + r - 0.02, y - 0.04, z + 0.08), (x + r + 0.12, y + 0.04, z + h - 0.08))
    return (x, y, z + h + 0.05)


def lectern(a, h=3.3, w=2.6, d=1.8, tilt=-15):
    """Pupitre de bois sur pied (SER-11, SER-13) : plateau incline vers l'avant (+Y). Renvoie (matrice du dessus, rot)."""
    for ang in (0, 90):
        dx, dy = math.cos(R(ang + 45)) * 1.0, math.sin(R(ang + 45)) * 1.0
        a.beam("Timber", (-dx, -dy, 0.12), (dx, dy, 0.12), 0.3, 0.24)
    a.bx("Timber", (-0.25, -0.25, 0.24), (0.25, 0.25, h - 0.1))
    a.bx("Timber", (-0.9, -0.2, h - 0.35), (0.9, 0.2, h - 0.1))
    rot = (R(tilt), 0, 0)
    top = Vector((0, 0, h + 0.05))
    a.box("WoodLight", (w, d, 0.15), tuple(top), rot=rot, bevel=0.03, grain=(1, 0, 0))
    M = K.mat4(tuple(top + Vector((0, 0, 0.075))), rot)
    a.box("Timber", (w, 0.12, 0.2), tuple(M @ Vector((0, d / 2 - 0.06, 0.08))), rot=rot)           # rebord avant
    return M, rot


def snow_cap(a, mn, mx, h=0.18):
    a.bx("Snow", (mn[0], mn[1], mn[2]), (mx[0], mx[1], mn[2] + h), bevel=0.06, smooth=True)


# =========================================================================================================
# Vehicule (repris du lot 1 : memes sections arrondies, roues, pare-boue)
def rsec(y, w, zb, zt, rt, rb=0.2, n=3):
    pts = []
    for cx, cz, r, a0 in ((w - rb, zb + rb, rb, -90), (w - rt, zt - rt, rt, 0), (-(w - rt), zt - rt, rt, 90),
                          (-(w - rb), zb + rb, rb, 180)):
        for i in range(n + 1):
            ang = R(a0 + 90 * i / n)
            pts.append((cx + r * math.cos(ang), y, cz + r * math.sin(ang)))
    return pts


def spans_between(y0, y1, holes):
    out, cur = [], y0
    for h0, h1 in sorted(holes):
        if h0 > cur:
            out.append((cur, h0))
        cur = max(cur, h1)
    if cur < y1:
        out.append((cur, y1))
    return out


def side_box(a, key, s, xf, y0, y1, z0, z1, t=0.08, out=0.03):
    xa, xb = s * (xf - out), s * (xf - out + t)
    a.bx(key, (min(xa, xb), y0, z0), (max(xa, xb), y1, z1))


def raked_glass(a, key, xw, yb, zb, yt, zt, z0, z1, t=0.08, off=0.02):
    d = Vector((0, yt - yb, zt - zb)).normalized()
    n = Vector((0, d.z, -d.y))
    if n.y < 0:
        n = -n
    pts = []
    for z in (z0, z1):
        y = yb + (z - zb) * (yt - yb) / (zt - zb)
        for x in (-xw, xw):
            for o in (off, off + t):
                pts.append(tuple(Vector((x, y, z)) + n * o))
    a.hull(key, pts)


def wheel(a, s, y, r, tw, xo, seg=12):
    xi = xo - tw
    a.cyl("Rubber", r, tw, (s * xo if s < 0 else xi, y, r), rot=(0, R(90), 0), seg=seg, smooth=True)
    a.cyl("Steel", r * 0.58, 0.1, ((s * xo - 0.06) if s < 0 else xo - 0.04, y, r), rot=(0, R(90), 0), seg=10, smooth=True)
    a.cyl("Iron", r * 0.2, 0.08, ((s * xo - 0.14) if s < 0 else xo + 0.06, y, r), rot=(0, R(90), 0), seg=6, smooth=False)


def lip(a, s, xf, y, r, gap=0.3, n=5, key="Iron", w=0.45, h=0.3):
    rr = r + gap + h / 2
    pts = []
    for i in range(n + 1):
        ang = R(12 + (180 - 24) * i / n)
        pts.append((s * (xf - 0.1), y + rr * math.cos(ang), r + rr * math.sin(ang)))
    for i in range(n):
        a.beam(key, pts[i], pts[i + 1], w, h)


def running_gear(a, W, axles, r, tw, z_body, z0, skirt_key, front, rear, lip_n=3):
    xo = W - 0.25
    holes = [(y - r - 0.45, y + r + 0.45) for y in axles]
    for y in axles:
        for s in (-1, 1):
            wheel(a, s, y, r, tw, xo)
            lip(a, s, W, y, r, n=lip_n)
    for y0, y1 in spans_between(rear, front, holes):
        a.bx(skirt_key, (-W, y0, z0), (W, y1, z_body + 0.05))
    xin = xo - tw - 0.05
    for y0, y1 in holes:
        a.bx("Iron", (-xin, y0, z0 + 0.2), (xin, y1, z_body + 0.05))


def body_hull(a, key, W, z0, H, y_rear, y_fb, y_ft, z_belt, rt, ins=0.35):
    pts = (rsec(y_rear, W - ins, z0 + 0.1, H - 0.15, max(rt - 0.2, 0.15)) + rsec(y_rear + 0.4, W, z0, H, rt)
           + rsec(y_ft - 0.4, W, z0, H, rt) + rsec(y_ft, W - ins, z_belt, H - 0.15, max(rt - 0.2, 0.15))
           + rsec(y_fb - 0.4, W, z0, z_belt, 0.2) + rsec(y_fb, W - ins, z0 + 0.1, z_belt, 0.2))
    a.hull(key, pts, smooth=True)
    return H - 0.15 - max(rt - 0.2, 0.15)


def mirror(a, s, y_root, z_root, y_head, z_head, xh):
    a.beam("Iron", (s * (xh - 0.6), y_root, z_root), (s * xh, y_head, z_head + 0.5), 0.12, 0.12)
    a.bx("Iron", (s * xh - 0.16, y_head - 0.2, z_head - 0.6), (s * xh + 0.16, y_head + 0.2, z_head + 0.6))


# =========================================================================================================
# ACCUEIL
# ACC-04 Monnaie preparee : caisse enregistreuse de laiton sur un meuble de bois, tiroir ouvert plein de pieces
def build_cash_register(a):
    cols, markers = V.Cols(), {}
    a.bx("Timber", (-1.5, -1.3, 0), (1.5, 1.3, 0.25))
    a.bx("WoodDark", (-1.4, -1.2, 0.25), (1.4, 1.2, 3.2), bevel=0.04)
    a.bx("Timber", (-1.55, -1.35, 3.2), (1.55, 1.35, 3.4), bevel=0.03)
    # corps de la caisse (laiton), panneau de touches incline, afficheur a l'arriere
    a.bx("Brass", (-1.0, -0.8, 3.4), (1.0, 0.45, 4.35), bevel=0.06)
    a.box("Iron", (1.8, 0.7, 0.12), (0, 0.55, 4.15), rot=(R(-35), 0, 0))
    for row, (yy, zz) in enumerate(((0.42, 4.33), (0.68, 4.15))):
        for i in range(5):
            a.box("White", (0.22, 0.2, 0.1), (-0.66 + 0.33 * i, yy, zz + 0.06), rot=(R(-35), 0, 0))
    a.bx("Brass", (-0.75, -0.8, 4.35), (0.75, -0.35, 5.1), bevel=0.05)
    a.bx("Iron", (-0.6, -0.36, 4.55), (0.6, -0.3, 4.95))                                       # fenetre de l'afficheur
    a.cyl("Brass", 0.12, 0.6, (1.0, -0.2, 3.95), rot=(0, R(90), 0), seg=6)                     # manivelle
    a.cyl("Iron", 0.14, 0.2, (1.55, -0.2, 3.95), rot=(0, R(90), 0), seg=6)
    # tiroir ouvert vers l'avant (+Y), pieces qui brillent
    with grp(a, "Drawer"):
        a.bx("WoodLight", (-0.9, 0.3, 3.42), (0.9, 1.35, 3.5))
        a.bx("WoodLight", (-0.9, 1.25, 3.42), (0.9, 1.35, 3.82))
        for s in (-1, 1):
            a.bx("WoodLight", (s * 0.9 - 0.05, 0.3, 3.42), (s * 0.9 + 0.05, 1.35, 3.8))
        a.bx("WoodLight", (-0.85, 0.85, 3.5), (0.85, 0.9, 3.75))                               # separation billets / pieces
    with grp(a, "Coins"):
        for i, (x, y, h) in enumerate(((-0.6, 1.05, 0.2), (-0.25, 1.1, 0.14), (0.1, 1.05, 0.22), (0.45, 1.1, 0.16),
                                       (0.7, 1.05, 0.1))):
            a.cyl("Brass", 0.14, h, (x, y, 3.5), seg=6)
    a.bx("Paper", (-0.8, 0.4, 3.5), (0.8, 0.8, 3.58))                                          # billets vierges
    cols.add("Stand", (-1.55, -1.35, 0), (1.55, 1.35, 4.35))
    markers["Coins_1"] = ((0.0, 1.08, 3.75), UP)
    markers["DrawerSlide"] = ((0.0, 0.8, 3.45), (0, 1, 0))
    center_box(a)
    return info(cols, markers, [
        "Caisse enregistreuse ancienne (laiton, touches blanches, manivelle) sur un meuble de bois ; afficheur vierge.",
        "Tiroir : groupe `Drawer` (`_Drawer_WoodLight`), dessiné **ouvert** ; le code peut le rentrer de 0,9 stud le long du "
        "LookVector de `DrawerSlide` puis le ressortir (« la caisse s'ouvre plus vite »).",
        "Pièces : groupe `Coins` (`_Coins_Brass`) ; pour les faire briller, le code passe la pièce en Neon un instant ou pose "
        "des étincelles (ParticleEmitter) sur `Coins_1`."])


# ACC-05 The offert dans la file : thermos a pompe sur un gueridon, tasses
def build_tea_thermos(a):
    cols, markers = V.Cols(), {}
    for ang in (45, 135):
        dx, dy = math.cos(R(ang)) * 1.05, math.sin(R(ang)) * 1.05
        a.beam("Timber", (-dx, -dy, 0.12), (dx, dy, 0.12), 0.3, 0.24)
    a.bx("Timber", (-0.16, -0.16, 0.24), (0.16, 0.16, 2.9))
    a.cyl("WoodLight", 1.0, 0.15, (0, 0, 2.9), seg=12, smooth=False)
    a.cyl("WoodLight", 0.35, 0.25, (0, 0, 2.65), r2=0.2, seg=8)
    zt = 3.05
    a.cyl("Steel", 0.43, 0.14, (-0.25, -0.2, zt), seg=12)
    a.cyl("Red", 0.4, 1.3, (-0.25, -0.2, zt + 0.14), seg=12)
    a.cyl("Steel", 0.4, 0.12, (-0.25, -0.2, zt + 1.44), r2=0.33, seg=12)
    a.cyl("Steel", 0.2, 0.25, (-0.25, -0.2, zt + 1.56), seg=8)
    a.bx("Steel", (-0.4, -0.35, zt + 1.81), (-0.1, 0.25, zt + 1.93), bevel=0.03)                 # poussoir de pompe
    a.beam("Steel", (-0.25, 0.15, zt + 1.62), (-0.25, 0.48, zt + 1.5), 0.1, 0.1)                # bec
    for s in (-1, 1):                                                                            # anse
        a.beam("Iron", (-0.25 + s * 0.4, -0.2, zt + 1.3), (-0.25 + s * 0.3, -0.2, zt + 1.75), 0.06, 0.06)
    a.beam("Iron", (-0.55, -0.2, zt + 1.75), (0.05, -0.2, zt + 1.75), 0.06, 0.06)
    for i in range(3):                                                                           # pile de tasses
        a.cyl("White", 0.17, 0.3, (0.5, -0.35, zt + i * 0.2), r2=0.2, seg=8)
    steam = [cup(a, 0.45, 0.4, zt, liquid="Cocoa"), cup(a, -0.15, 0.6, zt, key="Red")]
    cols.add("Table", (-1.0, -1.0, 0), (1.0, 1.0, 3.05))
    markers["Steam_1"] = ((-0.25, 0.5, zt + 1.55), UP)
    markers["Steam_2"] = (steam[0], UP)
    markers["Steam_3"] = (steam[1], UP)
    center_box(a)
    return info(cols, markers, [
        "Thermos à pompe rouge (la couleur vive de l'objet) sur un guéridon de bois, pile de tasses et 2 tasses pleines.",
        "`Steam_1` (bec du thermos), `Steam_2`, `Steam_3` (tasses) : vapeur légère du code (ParticleEmitter, « thermos "
        "fumant »)."])


# ACC-08 Forfaits a la journee : presentoir de forfaits (cartes vierges) sur colonne de bois
def build_pass_display(a):
    cols, markers = V.Cols(), {}
    a.bx("Timber", (-1.0, -0.7, 0), (1.0, 0.7, 0.25), bevel=0.03)
    a.bx("WoodDark", (-0.35, -0.35, 0.25), (0.35, 0.35, 3.3))
    rot = (R(15), 0, 0)
    M = K.mat4((0, -0.1, 4.05), rot)
    a.box("WoodLight", (2.2, 0.15, 1.7), tuple(M @ Vector((0, 0, 0))), rot=rot, bevel=0.03, grain=(1, 0, 0))
    for zl in (-0.62, -0.1, 0.42):
        a.box("Timber", (2.1, 0.32, 0.07), tuple(M @ Vector((0, 0.23, zl))), rot=rot)
        for x in (-0.75, -0.25, 0.25, 0.75):
            a.box("White", (0.42, 0.04, 0.58), tuple(M @ Vector((x, 0.14, zl + 0.33))), rot=rot)
    a.box("Timber", (0.5, 0.5, 0.35), (0, -0.05, 3.3 + 0.12))                                   # collier
    with grp(a, "Sign"):
        a.box("WoodLight", (2.0, 0.12, 0.45), tuple(M @ Vector((0, 0.02, 1.15))), rot=rot, grain=(1, 0, 0))
    cols.add("Display", (-1.0, -0.7, 0), (1.0, 0.7, 5.0))
    markers["Display"] = (tuple(M @ Vector((0, 0.3, 0.0))), (0, math.cos(R(15)), math.sin(R(15))))
    center_box(a)
    return info(cols, markers, [
        "Présentoir de forfaits : 12 cartes blanches **vierges** sur 3 gradins inclinés de 15° vers l'arrière ; petit fronton "
        "vierge `_Sign_WoodLight` (texte éventuel en SurfaceGui). À poser au pied du comptoir, face aux clients."])


# =========================================================================================================
# REMONTEES
# REM-01 Perches bien reglees : ratelier de 3 perches repeintes (rouge station, rondelles creme), pot de peinture
def build_painted_poles(a):
    cols, markers = V.Cols(), {}
    for s in (-1, 1):
        a.bx("Concrete", (s * 1.45 - 0.35, -0.5, 0), (s * 1.45 + 0.35, 0.5, 0.3), bevel=0.03)
        a.bx("Timber", (s * 1.45 - 0.17, -0.17, 0.3), (s * 1.45 + 0.17, 0.17, 8.4))
        a.beam("Timber", (s * 1.45, -0.15, 1.2), (s * 1.45, -0.85, 0.3), 0.16, 0.16)
    a.bx("Timber", (-1.75, -0.2, 8.0), (1.75, 0.2, 8.4))
    snow_cap(a, (-1.75, -0.24, 8.4), (1.75, 0.24, 8.4))
    for i, x in enumerate((-0.8, 0.0, 0.8)):
        a.bx("Iron", (x - 0.08, -0.08, 7.55), (x + 0.08, 0.08, 8.0))
        a.cyl("Steel", 0.14, 1.0, (x, 0, 6.55), seg=8)
        with grp(a, "Poles"):
            a.cyl("Red", 0.07, 5.55, (x, 0, 1.0), seg=6)
            a.cyl("Cream", 0.48, 0.14, (x, 0, 0.86), seg=10)
    a.cyl("Red", 0.32, 0.5, (1.1, 0.75, 0), seg=10)                                             # pot de peinture
    a.cyl("Iron", 0.34, 0.06, (1.1, 0.75, 0.5), seg=10)
    a.beam("WoodLight", (0.9, 0.75, 0.55), (0.55, 0.95, 1.2), 0.1, 0.06)                          # pinceau
    a.bx("Iron", (0.83, 0.67, 0.48), (0.97, 0.83, 0.62))
    cols.add("Rack", (-1.8, -0.5, 0), (1.8, 0.5, 8.4))
    markers["Shine_1"] = ((0.0, 0.0, 4.0), None)
    center_box(a)
    return info(cols, markers, [
        "Râtelier de 3 perches de téléski **repeintes** (tige rouge station, rondelle crème, ressort d'acier), pot de "
        "peinture et pinceau au pied. Groupe `Poles` (`_Poles_Red`, `_Poles_Cream`) si le code veut les faire briller.",
        "Les perches de la ligne elle-même sont celles du code (couleur à recaler sur `_Poles_Red` #C8282E si souhaité)."])


# REM-02 Musique au depart : poteau, deux pavillons de haut-parleur, boitier ; notes = particules du code
def build_loudspeaker(a):
    cols, markers = V.Cols(), {}
    a.bx("Concrete", (-0.7, -0.7, 0), (0.7, 0.7, 0.5), bevel=0.05)
    a.bx("Timber", (-0.2, -0.2, 0.5), (0.2, 0.2, 9.0))
    snow_cap(a, (-0.26, -0.26, 9.0), (0.26, 0.26, 9.0))
    a.bx("Iron", (-1.0, -0.12, 8.05), (1.0, 0.12, 8.3))
    horns = []
    for s in (-1, 1):
        rot = (R(-105), 0, R(-s * 30))
        M = K.mat4((s * 0.75, 0.0, 8.0), rot)
        a.cyl("Iron", 0.2, 0.45, tuple(M @ Vector((0, 0, -0.2))), rot=rot, seg=8)
        a.cyl("Steel", 0.2, 1.3, tuple(M @ Vector((0, 0, 0.25))), rot=rot, r2=0.72, seg=12)
        a.cyl("Iron", 0.64, 0.02, tuple(M @ Vector((0, 0, 1.55))), rot=rot, seg=12)
        horns.append(M @ Vector((0, 0, 1.6)))
    a.bx("Iron", (-0.35, 0.2, 5.6), (0.35, 0.55, 6.5), bevel=0.04)
    a.beam("Rubber", (0.0, 0.38, 5.6), (0.0, 0.3, 0.5), 0.08, 0.08)
    cols.add("Post", (-0.7, -0.7, 0), (0.7, 0.7, 9.0))
    markers["Notes"] = ((0.0, 0.6, 9.8), UP)
    markers["Sound_1"] = ((0.0, 0.5, 7.8), (0, 1, 0))
    center_box(a)
    return info(cols, markers, [
        "Haut-parleur à deux pavillons d'acier (ouverts à ±30° vers l'avant, 15° vers le bas) sur un poteau de bois, boîtier "
        "et câble. Pas de note modélisée : `Notes` = départ des notes de musique (ParticleEmitter ou BillboardGui du code), "
        "`Sound_1` = Sound de la musique du départ."])


# REM-04 Graissage regulier : fut d'huile rouge sur palette, burette, entonnoir, pompe a graisse, chiffon
def build_oil_drum(a):
    cols, markers = V.Cols(), {}
    zp = pallet(a, 0, 0, 3.6, 3.2)
    x, y = -0.35, -0.2
    a.cyl("Red", 1.0, 3.0, (x, y, zp), seg=14)
    for z in (zp + 1.0, zp + 2.0):
        a.cyl("Iron", 1.04, 0.1, (x, y, z), seg=14, caps=False)
    a.cyl("Iron", 1.02, 0.08, (x, y, zp + 3.0), seg=14)
    a.cyl("Steel", 0.12, 0.08, (x + 0.55, y - 0.3, zp + 3.08), seg=6)
    a.cyl("Steel", 0.08, 0.5, (x - 0.35, y + 0.2, zp + 3.08), r2=0.38, seg=8)                     # entonnoir
    a.cyl("Steel", 0.28, 0.5, (1.15, 0.95, zp), seg=8)                                           # burette
    a.cyl("Steel", 0.28, 0.25, (1.15, 0.95, zp + 0.5), r2=0.08, seg=8)
    a.beam("Brass", (1.15, 0.95, zp + 0.7), (1.15, 1.5, zp + 1.15), 0.06, 0.06)
    a.cyl("Steel", 0.14, 1.1, (0.55, 1.15, zp + 0.14), rot=(0, R(90), R(-20)), seg=6)             # pompe a graisse
    a.beam("Iron", (0.75, 1.1, zp + 0.25), (1.1, 0.65, zp + 0.12), 0.08, 0.08)
    a.box("FabricCream", (0.8, 0.6, 0.06), (1.1, -1.0, zp + 0.03), rot=(0, 0, R(20)))           # chiffon
    cols.add("Drum", (-1.8, -1.6, 0), (1.8, 1.6, zp + 3.0))
    markers["Shine_1"] = ((x, y, zp + 3.2), None)
    center_box(a)
    return info(cols, markers, [
        "Fût d'huile rouge cerclé de fer sur une palette, entonnoir, burette à long bec, pompe à graisse et chiffon. "
        "`Shine_1` : éclat éventuel (« les poulies brillent » reste un effet du code sur les poulies de la gare)."])


# REM-05 Abri de file : charpente ouverte a 4 poteaux, toit a deux pans enneige, glacons, lanterne
def build_queue_shelter(a):
    cols, markers = V.Cols(), {}
    px, py, zt = 6.2, 4.3, 9.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.bx("Stone", (sx * px - 0.5, sy * py - 0.5, 0), (sx * px + 0.5, sy * py + 0.5, 0.6), bevel=0.04)
            a.bx("Timber", (sx * px - 0.3, sy * py - 0.3, 0.6), (sx * px + 0.3, sy * py + 0.3, zt))
            a.beam("Timber", (sx * px, sy * (py - 0.25), zt - 1.8), (sx * px, sy * (py - 1.9), zt - 0.1), 0.2, 0.22)
            a.beam("Timber", (sx * (px - 0.25), sy * py, zt - 1.8), (sx * (px - 1.9), sy * py, zt - 0.1), 0.2, 0.22)
        a.bx("Timber", (sx * px - 0.32, -py - 0.6, zt), (sx * px + 0.32, py + 0.6, zt + 0.55))
    for sy in (-1, 1):
        a.bx("WoodLight", (-px - 0.6, sy * py - 0.25, zt + 0.05), (px + 0.6, sy * py + 0.25, zt + 0.5), grain=(1, 0, 0))
    ridge = a.gable_roof(width=12.8, depth=8.6, wall_top=zt + 0.55, pitch_deg=28, overhang=1.0, ridge_axis="Y",
                         gable_key="WoodDark")
    eave = zt + 0.55 - math.tan(R(28)) * 1.0
    for s in (-1, 1):
        V.icicles_y(a, -5.0, 5.0, s * 7.35, eave - 0.05, 6, hmax=0.9, seed=s)
    bulb = V.lantern(a, (0, 0, zt - 1.2), s=0.7)
    a.bx("Iron", (-0.04, -0.04, zt - 0.2), (0.04, 0.04, zt + 0.55))
    for sx in (-1, 1):
        for sy in (-1, 1):
            cols.add(f"Post{len(cols) + 1}", (sx * px - 0.5, sy * py - 0.5, 0), (sx * px + 0.5, sy * py + 0.5, zt))
    cols.add("Roof", (-7.4, -5.3, zt), (7.4, 5.3, zt + 1.2))
    markers["Light_1"] = (bulb, None)
    center_box(a)
    return info(cols, markers, [
        f"Abri ouvert au-dessus de la file : 4 poteaux sur dés de pierre, passage libre de **{V.fr(2 * px - 0.6)} studs** "
        f"entre poteaux (X) et **{V.fr(zt - 1.8)} studs** sous les jambes de force ; toit à deux pans enneigé (faîtage le long "
        f"de la file, axe Z Roblox), sommet à {V.fr(ridge)} studs. La file passe **le long de Z** (avant-arrière du modèle).",
        "`_Light` : lanterne sous le faîtage (Neon, allumée la nuit par le code) ; `Light_1` = ampoule.",
        "Collisions : les 4 poteaux et une dalle `Roof` au-dessus des têtes (aucune gêne pour la file)."])


# REM-06 Moteurs revises : moteur electrique vert revise sur berceau, volant, caisse a outils
def build_lift_motor(a):
    cols, markers = V.Cols(), {}
    for y in (-1.0, 1.0):
        a.bx("Timber", (-2.5, y - 0.3, 0), (2.6, y + 0.3, 0.3))
    for y in (-0.7, 0.7):
        a.bx("Iron", (-2.3, y - 0.15, 0.3), (2.3, y + 0.15, 0.7))
    a.bx("PaintGreen", (-1.75, -0.75, 0.7), (0.15, 0.75, 1.1))
    a.cyl("PaintGreen", 0.85, 2.2, (-1.95, 0, 1.85), rot=(0, R(90), 0), seg=14)
    for x in (-1.65, -1.2, -0.75, -0.3):
        a.cyl("Iron", 0.92, 0.09, (x, 0, 1.85), rot=(0, R(90), 0), seg=14, caps=False)
    a.cyl("Steel", 0.72, 0.3, (-2.25, 0, 1.85), rot=(0, R(90), 0), seg=12)
    a.bx("Brass", (-1.2, 0.83, 1.6), (-0.6, 0.87, 2.0))                                          # plaque vierge
    a.cyl("Steel", 0.15, 0.85, (0.25, 0, 1.85), rot=(0, R(90), 0), seg=6)
    a.cyl("Iron", 0.36, 0.3, (0.55, 0, 1.85), rot=(0, R(90), 0), seg=8)
    a.bx("PaintGreen", (0.95, -0.85, 0.7), (2.0, 0.85, 2.7), bevel=0.06)                        # reducteur
    a.bx("Iron", (0.9, -0.9, 2.7), (2.05, 0.9, 2.85))
    with grp(a, "Wheel"):
        a.cyl("Steel", 1.15, 0.3, (2.05, 0, 1.85), rot=(0, R(90), 0), seg=14)
        a.cyl("Iron", 0.3, 0.12, (2.35, 0, 1.85), rot=(0, R(90), 0), seg=6)
        for k in range(4):
            ang = R(45 + 90 * k)
            a.beam("Iron", (2.37, 0.3 * math.cos(ang), 1.85 + 0.3 * math.sin(ang)),
                   (2.37, 0.95 * math.cos(ang), 1.85 + 0.95 * math.sin(ang)), 0.12, 0.06)
    a.bx("Red", (-1.5, 1.45, 0), (-0.3, 2.05, 0.6), bevel=0.04)                                 # caisse a outils
    a.beam("Iron", (-1.3, 1.75, 0.6), (-0.5, 1.75, 0.6), 0.08, 0.15)
    a.box("Steel", (0.9, 0.16, 0.05), (0.4, 1.8, 0.03), rot=(0, 0, R(25)))                      # cle plate
    V.drift(a, (-2.0, -1.4, 0), (1.0, 0.6, 0.3))
    cols.add("Motor", (-2.5, -1.3, 0), (2.4, 1.3, 3.0))
    markers["Sound"] = ((-0.9, 0, 1.85), None)
    markers["WheelAxis"] = ((2.2, 0, 1.85), (1, 0, 0))
    center_box(a)
    return info(cols, markers, [
        "Moteur électrique peint vert sapin (`_PaintGreen`), ailettes, réducteur, plaque de laiton vierge, sur un berceau de "
        "fer et des traverses ; caisse à outils rouge et clé plate au sol.",
        "Volant : groupe `Wheel` (`_Wheel_Steel`, `_Wheel_Iron`) à faire tourner autour du LookVector de `WheelAxis` ; "
        "`Sound` : son du moteur (plus aigu, DEC-074)."])


# REM-07 Cables controles : plateforme de maintenance (echafaudage de bois) ; le technicien = PNJ Expert_A sur `Stand`
def build_service_platform(a):
    cols, markers = V.Cols(), {}
    h = 6.9
    for sx in (-1, 1):
        a.bx("Timber", (sx * 1.6 - 0.25, -1.95, 0), (sx * 1.6 + 0.25, 1.95, 0.25))
        for sy in (-1, 1):
            a.bx("Timber", (sx * 1.6 - 0.2, sy * 1.6 - 0.2, 0.25), (sx * 1.6 + 0.2, sy * 1.6 + 0.2, 9.4))
        a.beam("WoodLight", (sx * 1.6, -1.45, 0.6), (sx * 1.6, 1.45, h - 0.6), 0.14, 0.24)
        a.beam("WoodLight", (sx * 1.6, 1.45, 0.6), (sx * 1.6, -1.45, h - 0.6), 0.14, 0.24)
    for sy in (-1, 1):
        a.bx("Timber", (-1.85, sy * 1.6 - 0.15, h - 0.55), (1.85, sy * 1.6 + 0.15, h - 0.3))
    for i in range(6):
        x = -1.65 + 0.58 * i
        a.bx("WoodLight", (x, -1.85, h - 0.3), (x + 0.5, 1.85, h), grain=(0, 1, 0))
    for z in (h + 1.2, 9.25):                                                                    # garde-corps (3 cotes)
        a.bx("WoodLight", (-1.75, 1.5, z), (1.75, 1.7, z + 0.15), grain=(1, 0, 0))
        for sx in (-1, 1):
            a.bx("WoodLight", (sx * 1.6 - 0.1, -1.75, z), (sx * 1.6 + 0.1, 1.75, z + 0.15), grain=(0, 1, 0))
    for x in (-0.45, 0.45):                                                                      # echelle (arriere, -Y)
        a.bx("Timber", (x - 0.08, -2.05, 0), (x + 0.08, -1.9, h + 1.0))
    for i in range(7):
        z = 0.9 + i * 0.95
        a.bx("Timber", (-0.45, -2.05, z - 0.05), (0.45, -1.95, z + 0.05))
    a.bx("Red", (0.7, 0.5, h), (1.35, 1.2, h + 0.55), bevel=0.06)                                 # sac a outils
    a.beam("Rope", (1.6, 1.6, 9.3), (1.2, 2.3, 4.0), 0.08, 0.08)                                  # longe
    for s in (-1, 1):                                                                            # touret de cable
        a.cyl("Timber", 0.95, 0.15, (-0.3 + s * 0.55 - (0.15 if s < 0 else 0), 2.85, 0.95), rot=(0, R(90), 0), seg=10)
    a.cyl("Rubber", 0.6, 1.1, (-0.85, 2.85, 0.95), rot=(0, R(90), 0), seg=10)
    V.drift(a, (1.9, -1.2, 0), (0.7, 1.1, 0.35))
    cols.add("Tower", (-1.85, -1.95, 0), (1.85, 1.95, h))
    cols.add("RailF", (-1.75, 1.5, h), (1.75, 1.7, 9.4))
    cols.add("RailL", (-1.7, -1.75, h), (-1.5, 1.75, 9.4))
    cols.add("RailR", (1.5, -1.75, h), (1.7, 1.75, 9.4))
    markers["Stand"] = ((0.0, 0.2, h), (0, 1, 0))
    center_box(a)
    return info(cols, markers, [
        f"Plateforme de maintenance (échafaudage de bois, plancher à {V.fr(h)} studs, garde-corps sur 3 côtés, échelle à "
        "l'arrière), sac à outils rouge, longe de corde, touret de câble au pied.",
        "**Le technicien = PNJ existant `Characters/MET_NPC_Expert_A`** (veste coque, casque à visière, sac à dos), skis et "
        "bâtons masqués, pivot posé sur le repère `Stand` (au plancher, regard vers la ligne = LookVector). Aucun nouveau "
        "personnage modélisé."])


# REM-08 Plans d'Emile : panneau d'affichage de bois, 3 plans au crayon (pylone, siege, poulie), sans texte
def build_emile_plans(a):
    cols, markers = V.Cols(), {}
    for s in (-1, 1):
        a.bx("Timber", (s * 2.1 - 0.17, -0.17, 0), (s * 2.1 + 0.17, 0.17, 6.6))
        a.bx("Timber", (s * 2.1 - 0.2, -0.9, 0), (s * 2.1 + 0.2, 0.9, 0.28), bevel=0.04)
        a.beam("Timber", (s * 2.1, -0.75, 0.25), (s * 2.1, -0.1, 1.4), 0.14, 0.14)
    a.bx("WoodLight", (-1.95, -0.12, 1.6), (1.95, 0.12, 5.7), bevel=0.03)
    for z0, z1 in ((1.45, 1.6), (5.7, 5.85)):
        a.bx("Timber", (-2.0, -0.15, z0), (2.0, 0.16, z1))
    a.prism_x("WoodDark", [(-0.75, 6.45), (0.75, 6.45), (0.0, 7.05)], -2.45, 2.45)
    a.prism_x("Snow", [(-0.7, 6.65), (0.7, 6.65), (0.0, 7.2)], -2.4, 2.4)
    yp = 0.14
    sheets = (((-0.85, 3.7), (1.6, 2.0), 3), ((1.0, 4.45), (1.4, 1.15), -4), ((0.95, 2.6), (1.35, 1.15), 2))
    for (cx, cz), (w, hh), ang in sheets:
        a.box("Paper", (w, 0.03, hh), (cx, yp, cz), rot=(0, R(ang), 0))
        a.box("Red", (0.1, 0.05, 0.1), (cx, yp + 0.03, cz + hh / 2 - 0.12))
    yl = yp + 0.025

    def line(p0, p1, w=0.05):
        a.beam("Pencil", (p0[0], yl, p0[1]), (p1[0], yl, p1[1]), 0.02, w)
    # plan 1 : pylone (jambes en A, traverses, tete et balanciers)
    line((-1.35, 2.9), (-0.95, 4.35))
    line((-0.35, 2.9), (-0.75, 4.35))
    line((-1.25, 3.3), (-0.45, 3.3))
    line((-1.1, 3.85), (-0.6, 3.85))
    line((-1.25, 3.3), (-0.6, 3.85), 0.03)
    line((-0.45, 3.3), (-1.1, 3.85), 0.03)
    line((-1.45, 4.4), (-0.25, 4.4))
    for x in (-1.4, -0.3):
        line((x, 4.4), (x, 4.2), 0.04)
    line((-1.55, 2.9), (-0.15, 2.9), 0.03)
    # plan 2 : siege (suspente, assise, dossier)
    line((1.0, 4.95), (1.0, 4.45))
    line((0.55, 4.0), (1.45, 4.0))
    line((0.55, 4.0), (0.55, 4.45))
    line((0.55, 4.45), (1.45, 4.45), 0.03)
    # plan 3 : poulie (octogone) et rayons
    c = (0.95, 2.6)
    pts = [(c[0] + 0.42 * math.cos(2 * math.pi * k / 8), c[1] + 0.42 * math.sin(2 * math.pi * k / 8)) for k in range(9)]
    for k in range(8):
        line(pts[k], pts[k + 1], 0.04)
    line(pts[0], pts[4], 0.03)
    line(pts[2], pts[6], 0.03)
    cols.add("Board", (-2.3, -0.9, 0), (2.3, 0.6, 7.0))
    markers["Board"] = ((0.0, 0.2, 3.65), (0, 1, 0))
    center_box(a)
    return info(cols, markers, [
        "Panneau d'affichage sur pieds, 3 plans d'Émile punaisés (papier crème `_Paper`, traits de crayon `_Pencil` : "
        "pylône en A, siège, poulie), petit toit enneigé. Aucun texte ni chiffre ; `Board` = centre du panneau (face avant)."])


# REM-09 Commande electronique : pupitre de commande, ecran lumineux sous un auvent de bois
def build_control_desk(a):
    cols, markers = V.Cols(), {}
    a.bx("Timber", (-1.25, -0.85, 0), (1.25, 0.85, 0.3))
    a.bx("WoodDark", (-1.1, -0.75, 0.3), (1.1, 0.75, 3.0), bevel=0.04)
    rot = (R(-20), 0, 0)
    a.box("Steel", (2.3, 1.3, 0.3), (0, 0.15, 3.15), rot=rot, bevel=0.04)
    M = K.mat4((0, 0.15, 3.3), rot)
    for x, key, r in ((-0.65, "Red", 0.2), (-0.15, "PisteGreen", 0.14), (0.25, "White", 0.1), (0.55, "White", 0.1)):
        a.cyl(key, r, 0.12, tuple(M @ Vector((x, 0.25, 0))), rot=rot, seg=8)
    a.box("Iron", (0.5, 0.35, 0.18), tuple(M @ Vector((0.6, -0.25, 0.05))), rot=rot)           # manette
    a.beam("Iron", tuple(M @ Vector((0.6, -0.25, 0.1))), tuple(M @ Vector((0.6, -0.1, 0.6))), 0.08, 0.08)
    rs = (R(10), 0, 0)
    a.box("Iron", (1.6, 0.25, 1.15), (0, -0.4, 4.1), rot=rs, bevel=0.03)
    with grp(a, "Screen"):
        a.box("Screen", (1.35, 0.06, 0.92), (0, -0.25, 4.1), rot=rs)
    a.bx("Iron", (-0.12, -0.6, 3.2), (0.12, -0.4, 3.6))
    for s in (-1, 1):                                                                            # auvent sur 2 montants
        a.bx("Timber", (s * 1.0 - 0.1, -0.75, 3.0), (s * 1.0 + 0.1, -0.55, 5.0))
    a.box("WoodLight", (2.4, 1.5, 0.14), (0, -0.2, 5.05), rot=(R(-12), 0, 0), grain=(1, 0, 0))
    a.box("Snow", (2.3, 1.4, 0.16), (0, -0.2, 5.2), rot=(R(-12), 0, 0), bevel=0.05, smooth=True)
    cols.add("Desk", (-1.25, -0.85, 0), (1.25, 0.85, 3.4))
    markers["Screen_1"] = ((0, -0.2, 4.1), (0, math.cos(R(10)), math.sin(R(10))))
    center_box(a)
    return info(cols, markers, [
        "Pupitre de commande du téléski (meuble de bois, console d'acier inclinée, coup-de-poing rouge, bouton vert, "
        "manette), écran `_Screen_Screen` (Neon bleu clair, comme les bornes du lot 1) sous un auvent de bois enneigé. "
        "`Screen_1` : centre de l'écran (SurfaceGui facultative)."])


# REM-10 Sieges rembourres : pile de coussins rouges sur un banc de bois
def build_red_cushions(a):
    cols, markers = V.Cols(), {}
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.bx("Timber", (sx * 1.55 - 0.13, sy * 0.65 - 0.13, 0), (sx * 1.55 + 0.13, sy * 0.65 + 0.13, 1.4))
    a.bx("WoodLight", (-1.8, -0.85, 1.4), (1.8, 0.85, 1.6), grain=(1, 0, 0))
    a.bx("Timber", (-1.6, -0.1, 0.4), (1.6, 0.1, 0.6))
    with grp(a, "Cushion"):
        z = 1.6
        for i in range(4):
            a.box("Fabric", (1.5, 1.35, 0.34), (-0.8 + 0.04 * (i % 2), 0.02 * i, z + 0.17), rot=(0, 0, R((-1) ** i * 5)),
                  bevel=0.12, smooth=True)
            z += 0.34
        for i in range(2):
            a.box("Fabric", (1.5, 1.35, 0.34), (0.95, -0.03 * i, 1.77 + 0.34 * i), rot=(0, 0, R(8 - 10 * i)), bevel=0.12,
                  smooth=True)
    a.box("Fabric", (1.5, 0.34, 1.35), (1.05, 0.98, 0.7), rot=(R(-14), 0, R(4)), bevel=0.12, smooth=True)
    V.drift(a, (-1.3, 1.1, 0), (0.8, 0.5, 0.3))
    cols.add("Bench", (-1.8, -0.85, 0), (1.8, 0.85, 3.0))
    center_box(a)
    return info(cols, markers, [
        "Banc de bois et pile de coussins de siège rouges (`_Cushion_Fabric`, matière Fabric) ; un coussin posé contre le "
        "banc. Le groupe `Cushion` peut servir de modèle de coussin si le code en pose aussi sur les sièges du télésiège "
        "(un coussin = 1,5 × 1,35 × 0,34 studs, assise de 2 studs par place)."])


# REM-11 Achats en gros : caisses de pieces sur palette (engrenages, poulie)
def build_parts_crates(a):
    cols, markers = V.Cols(), {}
    zp = pallet(a, 0, 0, 4.0, 3.0)
    crate(a, (-1.9, -1.35, zp), (-0.2, 0.25, zp + 1.3))
    crate(a, (-1.75, -1.2, zp + 1.3), (-0.35, 0.1, zp + 2.3))
    crate(a, (0.1, -1.3, zp), (1.9, 0.3, zp + 1.0), open_top=True)
    for x, y, r in ((0.7, -0.5, 0.55), (1.3, -0.65, 0.42)):
        a.cone("Steel", r, 0.2, (x, y, zp + 0.6 + r * 0.4), rot=(R(90), 0, 0), seg=16, star=0.18, rtop=r, smooth=False)
        a.cyl("Iron", r * 0.35, 0.26, (x, y + 0.03, zp + 0.6 + r * 0.4), rot=(R(90), 0, 0), seg=6)
    a.cyl("Rubber", 0.8, 0.14, (-0.9, 0.62, zp + 0.8), rot=(R(-80), 0, 0), seg=14)               # poulie appuyee
    a.cyl("Iron", 0.74, 0.34, (-0.9, 0.52, zp + 0.82), rot=(R(-80), 0, 0), seg=14)
    a.cyl("Steel", 0.2, 0.4, (-0.9, 0.5, zp + 0.82), rot=(R(-80), 0, 0), seg=6)
    V.drift(a, (1.6, 1.2, 0), (0.8, 0.5, 0.3))
    cols.add("Crates", (-2.0, -1.5, 0), (2.0, 1.5, zp + 2.3))
    center_box(a)
    return info(cols, markers, [
        "Palette de caisses de pièces : 2 caisses fermées empilées, 1 caisse ouverte avec 2 engrenages d'acier, une poulie à "
        "garniture de caoutchouc appuyée devant. Caisse et palette = fonctions communes du lot (DEC-084)."])


# REM-13 Gare chauffee d'Emile : poele de fonte, conduit de 12 studs sur poteau, buches ; fumee = particules
def build_stove_chimney(a):
    cols, markers = V.Cols(), {}
    a.bx("Stone", (-1.3, -1.0, 0), (1.3, 1.0, 0.3), bevel=0.04)
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.bx("Iron", (sx * 0.65 - 0.08, sy * 0.45 - 0.08, 0.3), (sx * 0.65 + 0.08, sy * 0.45 + 0.08, 0.9))
    a.bx("Iron", (-0.85, -0.65, 0.9), (0.85, 0.65, 2.5), bevel=0.06)
    a.bx("Iron", (-0.95, -0.75, 2.5), (0.95, 0.75, 2.62))
    a.bx("Steel", (-0.5, 0.64, 1.15), (0.5, 0.7, 2.2))                                         # porte
    with grp(a, "Fire"):
        a.bx("Fire", (-0.32, 0.68, 1.35), (0.32, 0.73, 1.85))
    a.cyl("Iron", 0.28, 9.6, (0.3, -0.15, 2.62), seg=8)
    a.cyl("Iron", 0.36, 0.2, (0.3, -0.15, 2.62), seg=8)
    a.cyl("Iron", 0.12, 0.45, (0.3, -0.15, 12.22), seg=6)
    a.cone("Iron", 0.6, 0.4, (0.3, -0.15, 12.6), seg=8)
    a.cone("Snow", 0.55, 0.32, (0.3, -0.15, 12.72), seg=8)
    a.bx("Timber", (0.15, -1.05, 0.3), (0.45, -0.75, 11.4))                                      # poteau de maintien
    for z in (5.5, 9.5):
        a.bx("Iron", (0.22, -0.8, z), (0.38, -0.3, z + 0.15))
    for i, (x, z) in enumerate(((-2.45, 0.3), (-1.85, 0.3), (-2.15, 0.82))):                     # buches
        a.cyl("Bark", 0.3, 1.8, (x, -0.9, z), rot=(R(-90), 0, 0), seg=6)
    a.bx("Snow", (-2.6, -0.85, 1.08), (-1.7, 0.85, 1.25), bevel=0.08, smooth=True)
    cols.add("Stove", (-1.3, -1.0, 0), (1.3, 1.0, 2.62))
    cols.add("Pipe", (0.0, -1.05, 2.62), (0.6, 0.15, 12.6))
    markers["Smoke_1"] = ((0.3, -0.15, 13.0), UP)
    markers["Fire_1"] = ((0.0, 0.75, 1.6), None)
    center_box(a)
    return info(cols, markers, [
        "Poêle de fonte sur dalle de pierre (porte et braises `_Fire_Fire` en Neon orange), conduit de fer de 12 studs tenu "
        "par un poteau, chapeau enneigé, 3 bûches. À poser contre la gare du bas : le conduit dépasse le toit du téléski "
        "(7,6 studs).",
        "`Smoke_1` : sortie de la fumée (ParticleEmitter du code, vers le haut) ; `Fire_1` : lueur des braises."])


# =========================================================================================================
# SERVICES
# SER-01 Chocolat bien chaud : mange-debout en tonneau, 4 tasses fumantes
def build_cocoa_table(a):
    cols, markers = V.Cols(), {}
    a.cyl("WoodLight", 0.8, 1.6, (0, 0, 0), r2=0.95, seg=12)
    a.cyl("WoodLight", 0.95, 1.6, (0, 0, 1.6), r2=0.8, seg=12)
    for z, r in ((0.35, 0.86), (1.55, 0.98), (2.85, 0.86)):
        a.cyl("Iron", r, 0.12, (0, 0, z), seg=12, caps=False)
    a.cyl("WoodDark", 1.35, 0.15, (0, 0, 3.2), seg=12, smooth=False)
    zt = 3.35
    steam = []
    for i, (x, y) in enumerate(((-0.55, 0.35), (0.45, 0.5), (0.5, -0.45), (-0.4, -0.55))):
        p = cup(a, x, y, zt, key="Red" if i % 2 else "White")
        if i < 3:
            steam.append(p)
    a.cyl("Steel", 0.3, 0.55, (0.0, 0.0, zt), r2=0.22, seg=8)                                     # pot a lait
    a.beam("Steel", (0.0, 0.25, zt + 0.5), (0.0, 0.42, zt + 0.6), 0.08, 0.06)
    cols.add("Table", (-1.35, -1.35, 0), (1.35, 1.35, 3.35))
    for i, p in enumerate(steam, start=1):
        markers[f"Steam_{i}"] = (p, UP)
    center_box(a)
    return info(cols, markers, [
        "Mange-debout en tonneau cerclé de fer, 4 tasses de chocolat (blanc et rouge), pot à lait. `Steam_1` à `Steam_3` : "
        "vapeur au-dessus des tasses (ParticleEmitter du code)."])


# SER-04 Crepes au sucre : comptoir a crepes (planche 106, details palier 2-3), auvent raye, enseigne vierge
def build_crepe_stand(a):
    cols, markers = V.Cols(), {}
    a.bx("Timber", (-2.85, -1.05, 0), (2.85, 1.05, 0.3))
    a.bx("WoodDark", (-2.7, -0.95, 0.3), (2.7, 0.95, 3.1))
    for sx in (-1, 1):
        a.bx("Timber", (sx * 2.7 - 0.15, 0.8, 0.3), (sx * 2.7 + 0.15, 1.1, 3.1))
    a.bx("Timber", (-2.7, 0.95, 1.6), (2.7, 1.05, 1.8))
    a.bx("WoodLight", (-3.0, -1.2, 3.1), (3.0, 1.3, 3.3), bevel=0.03, grain=(1, 0, 0))
    zt = 3.3
    steam = []
    for i, x in enumerate((-1.6, -0.1)):
        a.bx("Iron", (x - 0.7, -0.6, zt), (x + 0.7, 0.75, zt + 0.35), bevel=0.04)
        a.cyl("Brass", 0.6, 0.06, (x, 0.07, zt + 0.35), seg=14)
        a.cyl("Iron", 0.07, 0.08, (x + 0.5, 0.8, zt + 0.12), rot=(R(-90), 0, 0), seg=6)
        steam.append((x, 0.07, zt + 0.6))
    a.cyl("Crepe", 0.5, 0.03, (-1.6, 0.07, zt + 0.41), seg=12)
    a.cyl("White", 0.45, 0.06, (1.2, 0.3, zt), seg=12)                                           # assiette et crepes pliees
    for k in range(3):
        a.box("Crepe", (0.55, 0.4, 0.06), (1.2, 0.3, zt + 0.1 + 0.07 * k), rot=(0, 0, R(30 * k)))
    a.cyl("White", 0.4, 0.4, (2.2, -0.3, zt), r2=0.5, seg=10)                                    # bol de pate
    a.cyl("Cream", 0.46, 0.02, (2.2, -0.3, zt + 0.38), seg=10)
    for x in (2.0, 2.45):                                                                        # pots de confiture
        a.cyl("Wine", 0.16, 0.32, (x, 0.55, zt), seg=8)
        a.cyl("Iron", 0.17, 0.06, (x, 0.55, zt + 0.32), seg=8)
    # auvent raye sur deux montants arriere, enseigne vierge au-dessus
    for sx in (-1, 1):
        a.bx("Timber", (sx * 2.75 - 0.15, -1.2, 3.3), (sx * 2.75 + 0.15, -0.9, 8.9))
    yb, zb, yf, zf = -1.05, 7.4, 1.75, 6.1
    L = math.hypot(yf - yb, zf - zb)
    ang = math.atan2(zf - zb, yf - yb)
    rot = (ang, 0, 0)
    n = 6
    for i in range(n):
        x0 = -3.0 + 6.0 * i / n
        key = "Fabric" if i % 2 == 0 else "FabricCream"
        a.box(key, (6.0 / n, L, 0.08), (x0 + 3.0 / n, (yb + yf) / 2, (zb + zf) / 2), rot=rot)
        a.bx(key, (x0, yf - 0.04, zf - 0.55), (x0 + 6.0 / n, yf + 0.04, zf))
    nrm = Vector((0, -math.sin(ang), math.cos(ang)))
    a.box("Snow", (5.9, L - 0.2, 0.12), tuple(Vector((0, (yb + yf) / 2, (zb + zf) / 2)) + nrm * 0.1), rot=rot, bevel=0.04,
          smooth=True)
    for sx in (-1, 1):                                                                           # bras d'auvent
        a.beam("Iron", (sx * 2.75, -0.9, 5.8), (sx * 2.75, yf - 0.1, zf - 0.05), 0.08, 0.08)
    V.sign_board(a, (0, -1.05, 8.25), 4.0, 0.95, t=0.2, snow=True)
    cols.add("Counter", (-3.0, -1.2, 0), (3.0, 1.3, 3.3))
    cols.add("Back", (-2.9, -1.2, 3.3), (2.9, -0.9, 8.9))
    for i, p in enumerate(steam, start=1):
        markers[f"Steam_{i}"] = (p, UP)
    markers["Server"] = ((0.0, -2.2, 0.0), (0, 1, 0))
    center_box(a)
    return info(cols, markers, [
        "Comptoir à crêpes d'après la planche 106 (formes du comptoir et des crêpières, palier 2 à 3) : 2 crêpières aux "
        "plaques de laiton, une crêpe en cuisson, crêpes pliées, bol de pâte, pots de confiture ; auvent rayé rouge et crème "
        "(`_Fabric`, `_FabricCream`), neige dessus.",
        "Enseigne vierge `_Sign_WoodLight` au-dessus de l'auvent : « Crêpes » posé par le jeu en SurfaceGui (DEC-050, aucun "
        "drapeau ni texte de la planche).",
        "`Steam_1`, `Steam_2` : fumée des crêpières ; `Server` : place du crêpier (PNJ facultatif), derrière le comptoir."])


# SER-05 Casiers bien ranges : 9 casiers de bois repeints en bleu, plaques de numero vierges
def build_lockers(a):
    cols, markers = V.Cols(), {}
    a.bx("Timber", (-2.85, -0.95, 0), (2.85, 0.95, 0.4))
    a.bx("WoodDark", (-2.7, -0.8, 0.4), (2.7, 0.8, 6.4))
    k = 0
    for row, zc in enumerate((5.4, 3.4, 1.4)):
        for col, xc in enumerate((-1.75, 0.0, 1.75)):
            k += 1
            a.bx("PaintBlue", (xc - 0.78, 0.8, zc - 0.9), (xc + 0.78, 0.9, zc + 0.9), grain=(0, 0, 1))
            with grp(a, "Plates"):
                a.bx("White", (xc - 0.26, 0.9, zc + 0.35), (xc + 0.26, 0.95, zc + 0.7))
            a.bx("Iron", (xc + 0.45, 0.9, zc - 0.25), (xc + 0.6, 1.02, zc + 0.05))
            markers[f"Number_{k}"] = ((xc, 0.96, zc + 0.52), (0, 1, 0))
    for zc in (2.4, 4.4):
        a.bx("Timber", (-2.7, 0.8, zc - 0.1), (2.7, 0.92, zc + 0.1))
    a.box("WoodDark", (5.9, 2.2, 0.16), (0, 0.1, 6.55), rot=(R(-6), 0, 0), grain=(1, 0, 0))
    a.box("Snow", (5.8, 2.1, 0.2), (0, 0.1, 6.73), rot=(R(-6), 0, 0), bevel=0.06, smooth=True)
    V.icicles(a, -2.6, 2.6, 1.15, 6.5, 5, hmax=0.7)
    cols.add("Lockers", (-2.85, -0.95, 0), (2.85, 1.0, 6.6))
    center_box(a)
    return info(cols, markers, [
        "Bloc de 9 casiers de bois, portes **repeintes** en bleu (`_PaintBlue`, bois peint, clé du village), poignées de "
        "fer, petit toit enneigé.",
        "Plaques de numéro **vierges** : groupe `Plates` (`_Plates_White`) ; les numéros viennent du jeu (DEC-050) : une "
        "petite Part + SurfaceGui ou une BillboardGui sur chaque repère `Number_1` à `Number_9` (de gauche à droite, de haut "
        "en bas, face avant)."])


# SER-06 Photo souvenir : chambre photographique sur trepied de bois, flash ; le photographe = PNJ sur `Stand`
def build_photo_tripod(a):
    cols, markers = V.Cols(), {}
    apex = Vector((0, 0, 4.3))
    for k in range(3):
        ang = R(90 + 120 * k)
        foot = Vector((1.15 * math.cos(ang), 1.15 * math.sin(ang), 0))
        a.beam("Timber", tuple(foot), tuple(apex), 0.14, 0.14)
        a.bx("Iron", (foot.x - 0.08, foot.y - 0.08, 0), (foot.x + 0.08, foot.y + 0.08, 0.15))
    a.cyl("Iron", 0.28, 0.2, (0, 0, 4.25), seg=8)
    a.bx("WoodLight", (-0.45, -0.5, 4.45), (0.45, 0.3, 5.25), bevel=0.04)
    a.hull("Leather", [(x, 0.3, z) for x in (-0.38, 0.38) for z in (4.5, 5.2)]
           + [(x, 0.95, z) for x in (-0.28, 0.28) for z in (4.6, 5.1)])
    a.bx("WoodLight", (-0.32, 0.95, 4.53), (0.32, 1.03, 5.17))
    a.cyl("Iron", 0.17, 0.25, (0, 1.03, 4.85), rot=(R(-90), 0, 0), seg=10)
    a.cyl("GlassDark", 0.13, 0.02, (0, 1.28, 4.85), rot=(R(-90), 0, 0), seg=10)
    a.box("WoolCharcoal", (0.85, 0.1, 1.0), (0, -0.58, 4.75), rot=(R(8), 0, 0))                   # voile noir
    a.bx("Iron", (0.3, -0.15, 5.25), (0.38, -0.07, 6.1))                                          # potence du flash
    a.cyl("Steel", 0.1, 0.32, (0.34, -0.1, 6.1), rot=(R(-90), 0, 0), r2=0.45, seg=10)
    with grp(a, "Flash"):
        a.box("Light", (0.18, 0.18, 0.18), (0.34, 0.08, 6.1), rot=(0, R(45), R(45)))
    V.drift(a, (0.7, -0.9, 0), (0.6, 0.5, 0.25))
    cols.add("Tripod", (-1.0, -0.65, 0), (1.0, 1.2, 5.3))
    markers["Stand"] = ((0.0, -1.7, 0.0), (0, 1, 0))
    markers["Flash_1"] = ((0.34, 0.15, 6.1), (0, 1, 0))
    markers["Lens_1"] = ((0.0, 1.3, 4.85), (0, 1, 0))
    center_box(a)
    return info(cols, markers, [
        "Chambre photographique ancienne (corps de bois, soufflet de cuir, objectif, voile noir) sur trépied de bois ; flash "
        "à réflecteur : groupe `Flash` (`_Flash_Light`, Neon) que le code fait clignoter (Material SmoothPlastic entre deux "
        "éclairs) ; `Flash_1` = ampoule, `Lens_1` = objectif (LookVector vers le sujet).",
        "**Le photographe = PNJ existant `Characters/MET_NPC_Tourist_A`** (bonnet, écharpe ; skis et bâtons masqués), pivot "
        "sur `Stand` (derrière l'appareil, regard vers l'avant)."])


# SER-07 Fournisseurs de la vallee : petit camion plateau vert, ridelles de bois, caisses, bidons de lait, fromages
def build_delivery_truck(a):
    cols, markers = V.Cols(), {}
    L2, W, H, r, tw = 8.6, 3.3, 7.4, 1.05, 0.6
    zb, z0 = 2.3, 0.65
    yf, yr = 8.4, -8.4
    running_gear(a, W, (5.9, -5.0), r, tw, zb, z0, "Iron", front=yf, rear=yr)
    ztop = body_hull(a, "PaintGreen", W, zb, H, 3.3, yf, 7.0, 4.5, 0.6)
    raked_glass(a, "GlassDark", W - 0.55, yf, 4.5, 7.0, ztop, 4.8, ztop - 0.25)
    for s in (-1, 1):
        side_box(a, "GlassDark", s, W, 3.9, 6.3, 4.8, ztop - 0.15)
        side_box(a, "Iron", s, W, 3.65, 3.73, 2.5, ztop, t=0.06)
        side_box(a, "Iron", s, W, 6.45, 6.53, 2.5, ztop, t=0.06)
        side_box(a, "Iron", s, W, 5.6, 6.1, 4.15, 4.3, t=0.14)                                   # poignee
        mirror(a, s, 6.8, 5.0, 7.2, 5.4, W + 0.5)
    a.bx("GlassDark", (-1.6, 3.3 - 0.07, 5.2), (1.6, 3.3 + 0.05, ztop - 0.2))
    a.bx("Iron", (-1.4, yf - 0.05, 2.8), (1.4, yf + 0.03, 4.0))
    for s in (-1, 1):
        a.bx("Light", (s * 2.35 - 0.4, yf - 0.1, 3.1), (s * 2.35 + 0.4, yf + 0.03, 3.7), bevel=0.04)
    a.bx("Iron", (-W + 0.15, yf - 0.2, 1.35), (W - 0.15, L2, 2.2))
    a.bx("White", (-0.9, L2 - 0.02, 1.5), (0.9, L2 + 0.02, 2.0))
    # plateau et ridelles
    zf = zb + 0.3
    a.bx("WoodLight", (-W + 0.05, yr, zb), (W - 0.05, 3.1, zf), grain=(0, 1, 0))
    a.bx("Timber", (-W + 0.05, 2.8, zf), (W - 0.05, 3.1, zb + 3.3))
    for s in (-1, 1):
        for y in (-8.25, -4.0, 0.0, 2.95):
            a.bx("Timber", (s * (W - 0.15) - 0.13, y - 0.13, zf), (s * (W - 0.15) + 0.13, y + 0.13, zb + 2.1))
        for z in (zb + 0.55, zb + 1.35):
            side_box(a, "WoodLight", s, W, yr, 2.8, z, z + 0.55, t=0.12, out=0.2)
    for z in (zb + 0.55, zb + 1.35):
        a.bx("WoodLight", (-W + 0.1, yr - 0.05, z), (W - 0.1, yr + 0.12, z + 0.55), grain=(1, 0, 0))
    # chargement
    crate(a, (-2.6, -7.9, zf), (-0.6, -6.1, zf + 1.5))
    crate(a, (-2.4, -7.7, zf + 1.5), (-0.9, -6.3, zf + 2.5))
    crate(a, (0.3, -7.9, zf), (2.5, -6.0, zf + 1.3))
    for x, y in ((-1.9, -2.0), (-0.7, -2.5), (0.5, -2.0)):
        a.cyl("Steel", 0.5, 1.3, (x, y, zf), seg=8)
        a.cyl("Steel", 0.5, 0.3, (x, y, zf + 1.3), r2=0.3, seg=8)
        a.cyl("Iron", 0.33, 0.15, (x, y, zf + 1.6), seg=8)
    for k in range(2):
        a.cyl("Crepe", 0.75, 0.4, (1.7, 0.9, zf + 0.4 * k), seg=12)
    a.cyl("Crepe", 0.75, 0.4, (1.6, -0.8, zf), seg=12)
    # arriere : barre, feux, echappement
    a.bx("Iron", (-W + 0.2, -L2, 1.35), (W - 0.2, yr + 0.2, 2.0))
    for s in (-1, 1):
        a.bx("Red", (s * 2.6 - 0.3, -L2 - 0.02, 1.5), (s * 2.6 + 0.3, -L2 + 0.1, 1.85))
    a.cyl("Iron", 0.13, 0.5, (-2.5, 2.9, 1.15), rot=(R(90), 0, 0), seg=6, smooth=False)
    cols.add("Hull", (-W, -L2, 0.7), (W, L2, H))
    markers["Lights_FL"] = ((-2.35, yf + 0.05, 3.4), (0, 1, 0))
    markers["Lights_FR"] = ((2.35, yf + 0.05, 3.4), (0, 1, 0))
    markers["Exhaust"] = ((-2.5, 2.35, 1.2), (0, -1, 0))
    markers["Unload"] = ((0.0, -L2 - 2.0, 0.0), (0, 1, 0))
    center_box(a)
    return info(cols, markers, [
        f"Petit camion plateau des fournisseurs de la vallée : cabine vert sapin (`_PaintGreen`), ridelles de bois, 3 "
        f"caisses, 3 bidons de lait, meules de fromage (`_Crepe`). Forme générique inventée, plaque vierge, aucune marque. "
        f"Demi-longueur **{V.fr(L2)} studs** (attribut `HalfLength`).",
        "`Lights_FL` / `Lights_FR` : phares ; `Exhaust` : échappement ; `Unload` : point au sol derrière le plateau, tourné "
        "vers le camion (livreur facultatif). Collision : une Part `Hull`. Roues fixes."],
        attrs={"HalfLength": V.num(L2)})


# SER-08 Pack casque et batons : etagere de bois, 8 casques alignes (blancs et rouges), batons
def helmet(a, key, x, y, z, r=0.5):
    pts = []
    for zz, rr in ((0.0, r), (0.3, r * 0.9), (0.5, r * 0.55)):
        for k in range(8):
            ang = 2 * math.pi * k / 8
            pts.append((x + rr * math.cos(ang), y + rr * 1.12 * math.sin(ang), z + zz))
    pts.append((x, y, z + 0.6))
    a.hull(key, pts, smooth=True)
    a.box("Lens", (0.55, 0.08, 0.2), (x, y + r * 1.08, z + 0.2), rot=(R(-10), 0, 0))


def build_helmet_shelf(a):
    cols, markers = V.Cols(), {}
    for s in (-1, 1):
        a.bx("Timber", (s * 2.9 - 0.18, -0.75, 0), (s * 2.9 + 0.18, 0.75, 5.8))
    for z in (0.5, 2.4, 4.3):
        a.bx("WoodLight", (-2.75, -0.7, z), (2.75, 0.7, z + 0.15), grain=(1, 0, 0))
    a.bx("WoodDark", (-2.75, -0.75, 0.5), (2.75, -0.6, 5.8))
    a.box("WoodDark", (6.3, 1.9, 0.15), (0, 0.05, 5.95), rot=(R(-8), 0, 0), grain=(1, 0, 0))
    a.box("Snow", (6.2, 1.8, 0.18), (0, 0.05, 6.12), rot=(R(-8), 0, 0), bevel=0.05, smooth=True)
    for zs in (2.55, 4.45):
        for i in range(4):
            x = -2.0 + 1.33 * i
            helmet(a, "White" if (i + (zs > 3)) % 2 == 0 else "Red", x, 0.05, zs)
    for i in range(4):                                                                           # batons (etage du bas)
        x = -2.2 + 0.35 * i
        a.beam("Iron", (x, 0.3, 0.65), (x + 0.5, -0.4, 2.35), 0.07, 0.07)
    a.bx("Rubber", (0.2, -0.5, 0.65), (2.4, 0.5, 1.05), bevel=0.05)                              # gants / masques ranges
    cols.add("Shelf", (-3.1, -0.75, 0), (3.1, 0.75, 6.0))
    center_box(a)
    return info(cols, markers, [
        "Étagère de bois à 3 niveaux : 8 casques alignés (blancs et rouges, écran de masque `_Lens`), bâtons et bac de gants "
        "en bas, petit toit enneigé. À poser contre la location, face aux clients."])


# SER-11 Remises fournisseurs : pupitre, factures, tampon et tampon encreur ; marque rouge vierge
def build_stamp_desk(a):
    cols, markers = V.Cols(), {}
    M, rot = lectern(a)
    for k, (x, y, ang) in enumerate(((-0.35, -0.05, -4), (-0.25, 0.0, 3), (-0.3, 0.05, -1))):
        a.box("Paper", (1.0, 1.25, 0.03), tuple(M @ Vector((x, y, 0.02 + 0.03 * k))), rot=(rot[0], 0, R(ang)))
    a.box("Red", (0.5, 0.25, 0.012), tuple(M @ Vector((-0.2, -0.25, 0.115))), rot=(rot[0], 0, R(-8)))
    a.box("Iron", (0.55, 0.4, 0.08), tuple(M @ Vector((0.75, -0.3, 0.04))), rot=rot)
    a.box("Red", (0.47, 0.32, 0.02), tuple(M @ Vector((0.75, -0.3, 0.09))), rot=rot)
    with grp(a, "Stamp"):
        base = M @ Vector((0.75, 0.3, 0.0))
        a.box("Iron", (0.4, 0.28, 0.12), tuple(M @ Vector((0.75, 0.3, 0.06))), rot=rot)
        a.cyl("WoodLight", 0.08, 0.45, tuple(M @ Vector((0.75, 0.3, 0.12))), rot=rot, seg=6)
        a.uvsphere("WoodLight", 0.16, tuple(M @ Vector((0.75, 0.3, 0.62))), seg=8, rings=4)
    cols.add("Desk", (-1.3, -1.0, 0), (1.3, 1.0, 3.6))
    markers["StampPivot"] = (tuple(base), tuple(Vector((0, -math.sin(rot[0]), math.cos(rot[0])))))
    markers["Invoice"] = (tuple(M @ Vector((-0.3, 0.05, 0.12))), tuple(Vector((0, -math.sin(rot[0]), math.cos(rot[0])))))
    center_box(a)
    return info(cols, markers, [
        "Pupitre de bois (fonction commune avec le carnet d'Émile, DEC-084), pile de factures `_Paper`, marque de tampon "
        "rouge **vierge** (« Remise » en SurfaceGui si souhaité, repère `Invoice`), tampon encreur.",
        "Tampon : groupe `Stamp` (`_Stamp_Iron`, `_Stamp_WoodLight`) ; geste « tamponner » = translation le long du "
        "LookVector de `StampPivot` (normale du pupitre) vers la facture, puis retour."])


# SER-13 Recettes d'Emile : le carnet d'Emile ouvert sur le meme pupitre, crayon, lanterne
def build_emile_notebook(a):
    cols, markers = V.Cols(), {}
    M, rot = lectern(a)
    for s in (-1, 1):
        a.box("Leather", (0.85, 1.15, 0.05), tuple(M @ Vector((s * 0.43, 0.0, 0.03))), rot=(rot[0], R(-s * 5), 0))
        a.box("Paper", (0.78, 1.05, 0.05), tuple(M @ Vector((s * 0.41, 0.0, 0.08))), rot=(rot[0], R(-s * 5), 0))
    a.box("Leather", (0.1, 1.15, 0.08), tuple(M @ Vector((0.0, 0.0, 0.03))), rot=rot)
    for s in (-1, 1):
        for k in range(4):
            y = 0.35 - 0.2 * k
            w = 0.55 if k % 2 == 0 else 0.4
            a.box("Pencil", (w, 0.025, 0.012), tuple(M @ Vector((s * 0.4 - 0.05, y, 0.115 + 0.035 * (s * 0.0)))),
                  rot=(rot[0], R(-s * 5), 0))
    a.box("Pencil", (0.3, 0.3, 0.012), tuple(M @ Vector((0.42, -0.35, 0.115))), rot=(rot[0], R(-5), R(12)))  # croquis
    a.cyl("WoodLight", 0.035, 0.75, tuple(M @ Vector((-0.95, -0.4, 0.06))), rot=(rot[0] + R(90), 0, R(-70)), seg=6)
    V.lantern(a, tuple(M @ Vector((0.95, 0.45, 0.0))), s=0.55)
    cols.add("Desk", (-1.3, -1.0, 0), (1.3, 1.0, 3.6))
    nrm = Vector((0, -math.sin(rot[0]), math.cos(rot[0])))
    markers["Notebook"] = (tuple(M @ Vector((0, 0, 0.13))), tuple(nrm))
    center_box(a)
    return info(cols, markers, [
        "Le carnet d'Émile ouvert (couverture de cuir, pages crème, lignes et croquis au crayon, sans texte lisible) sur le "
        "même pupitre que le tampon (DEC-084), crayon de bois, petite lanterne (`_Light`, Neon).",
        "`Notebook` : centre des pages (normale du pupitre) pour une SurfaceGui facultative (recette du jour)."])


# SER-SB Service en terrasse : plateau du serveur (3 tasses, assiette de crepe) ; le serveur = PNJ, plateau sur `Grip`
def build_waiter_tray(a):
    cols, markers = V.Cols(), {}
    a.cyl("Steel", 0.72, 0.1, (0, 0, 0), r2=0.8, seg=16)
    steam = [cup(a, x, y, 0.1, key=k) for x, y, k in ((-0.35, 0.25, "White"), (0.25, 0.35, "Red"), (-0.2, -0.35, "White"))]
    a.cyl("White", 0.3, 0.04, (0.35, -0.25, 0.1), seg=10)
    a.box("Crepe", (0.36, 0.26, 0.05), (0.35, -0.25, 0.17), rot=(0, 0, R(20)))
    markers["Grip"] = ((0.0, 0.0, 0.0), (0, 1, 0))
    markers["Steam_1"] = (steam[0], UP)
    markers["Steam_2"] = (steam[1], UP)
    center_box(a)
    return info(cols, markers, [
        "Plateau rond d'acier : 2 chocolats, 1 thé rouge, une assiette de crêpe. Pivot = **dessous du plateau** (`Grip`).",
        "**Le serveur = PNJ existant** (`Characters/MET_NPC_Tourist_A` recoloré, skis et bâtons masqués) ; le plateau est "
        "soudé devant lui à ≈ 3,3 studs du sol, `Grip` au niveau des mains. Les visiteurs n'ont pas de bras séparés : "
        "plateau « tenu » au niveau de la taille, lisible de loin, pas en gros plan (voir les limites)."])


# =========================================================================================================
# PISTES
# PIS-02 Neige tassee : plaque de neige damee tres plate, reflets de glace dans le sens de la pente
def build_packed_snow(a):
    cols, markers = V.Cols(), {}
    pts = []
    for k in range(14):
        ang = 2 * math.pi * k / 14
        rr = 1.0 + 0.06 * math.sin(3 * ang + 1.0)
        for z in (0.0, 0.06):
            pts.append((4.8 * rr * math.cos(ang), 7.2 * rr * math.sin(ang), z))
    a.hull("SnowPack", pts)
    for i, (x, l, w) in enumerate(((-2.6, 8.0, 0.55), (-0.9, 10.5, 0.8), (0.9, 9.5, 0.6), (2.5, 7.0, 0.5))):
        y0 = 0.4 * ((-1) ** i)
        q = [(x + dx, y0 + dy, z) for dx, dy in ((0, -l / 2), (w / 2, -l / 4), (w / 2, l / 4), (0, l / 2), (-w / 2, l / 4),
                                                 (-w / 2, -l / 4)) for z in (0.06, 0.09)]
        a.hull("Ice", q)
    markers["Shine_1"] = ((0.0, 0.0, 0.1), UP)
    center_box(a)
    return info(cols, markers, [
        "Plaque de neige damée (`_SnowPack`, 0,06 stud d'épaisseur) et 4 reflets de glace dans le sens de la pente (`_Ice`, "
        "transparence 0,35 posée par la finition) : « la piste brille un peu plus ». Aucune collision.",
        "**Pose sur la pente** : la plaque est plate ; le code l'aligne sur la normale du relief (Raycast vers le bas, "
        "`CFrame.fromMatrix` avec l'avant vers l'aval) et la remonte de 0,05 stud, sinon elle s'enfonce ou flotte sur une "
        "pente de 20 %."], transp={"Ice": 0.35})


# PIS-10 Neige du matin : bande de « velours cotele » de damage (2 passages de fraise), tres legere
def build_groom_tracks(a):
    cols, markers = V.Cols(), {}
    L, half = 16.0, 5.0
    a.hull("SnowShade", [(x, y, z) for x in (-half, half) for y in (-L / 2, L / 2) for z in (0.0, 0.03)])
    n = 8
    for side in (-1, 1):
        x0 = side * 0.2 if side > 0 else -half
        w = (half - 0.2) / n
        for i in range(n):
            xa = x0 + i * w
            a.prism_y("Snow", [(xa, 0.03), (xa + w, 0.03), (xa + w / 2, 0.2)], -L / 2 + 0.3, L / 2 - 0.3)
    a.prism_y("Snow", [(-0.2, 0.03), (0.2, 0.03), (0.0, 0.32)], -L / 2 + 0.3, L / 2 - 0.3)       # bourrelet central
    center_box(a)
    return info(cols, markers, [
        "Bande de neige fraîchement damée, 10 × 16 studs : 2 passages de fraise à 8 côtes chacun le long de la pente (avant "
        "= aval), bourrelet central ; fond `_SnowShade` pour le contraste. Aucune collision.",
        "Même pose que la neige tassée : alignée sur la normale du relief par le code. Peut être répétée bout à bout le long "
        "de la piste (le matin seulement, le code la cache ensuite)."])


# PIS-13 Bosses sculptees : champ de 9 bosses en quinconce
def build_moguls(a):
    cols, markers = V.Cols(), {}
    for row, y in enumerate((-5.0, 0.0, 5.0)):
        off = 1.8 if row % 2 else 0.0
        for col, x in enumerate((-3.6, 0.0, 3.6)):
            xx = x + off - 0.9
            sc = (2.0 + 0.15 * ((row + col) % 2), 1.7, 1.25 - 0.1 * ((row * 2 + col) % 3))
            a.uvsphere("Snow", 1.0, (xx, y, -0.15), scale=sc, seg=10, rings=6)
    cols.add("Moguls", (-5.5, -7.0, 0), (5.5, 7.0, 0.6))
    center_box(a)
    return info(cols, markers, [
        "Champ de 9 bosses de neige en quinconce (≈ 1,1 stud de haut), 3 rangées le long de la pente. Collision : une dalle "
        "basse `Moguls` (0,6 stud) pour ne pas traverser ; à retirer si les skieurs du code doivent passer à travers.",
        "Pose sur la pente comme la neige tassée (normale du relief)."])


# PIS-07 Dameuse chauffee : prechauffeur diesel sur patins, gaine d'air chaud vers la dameuse, pot d'echappement
def build_engine_heater(a):
    cols, markers = V.Cols(), {}
    for x in (-0.9, 0.9):
        a.bx("Iron", (x - 0.15, -1.5, 0), (x + 0.15, 1.5, 0.3))
        a.beam("Iron", (x, 1.5, 0.15), (x, 1.85, 0.5), 0.3, 0.2)
    a.bx("Steel", (-1.1, -1.2, 0.3), (1.1, 1.0, 2.4), bevel=0.06)
    for k in range(4):                                                                           # persiennes
        z = 0.8 + 0.35 * k
        a.bx("Iron", (1.08, -0.9, z), (1.14, 0.7, z + 0.12))
    a.bx("Red", (-0.8, 0.98, 1.4), (-0.1, 1.08, 2.0))                                            # boitier de commande
    a.bx("Iron", (-0.65, 1.06, 1.55), (-0.25, 1.1, 1.85))
    a.cyl("Iron", 0.18, 2.9, (0.6, -0.8, 2.4), seg=8)
    a.cyl("Iron", 0.28, 0.25, (0.6, -0.8, 5.3), r2=0.22, seg=8)
    a.box("Iron", (0.5, 0.5, 0.05), (0.6, -0.8, 5.65), rot=(R(25), 0, 0))                       # clapet
    a.bx("Steel", (0.35, -1.05, 3.0), (0.85, -0.95, 4.4))                                        # pare-chaleur
    pts = [(-0.3, 0.6, 2.4), (-0.3, 1.4, 2.6), (-0.4, 2.2, 1.7), (-0.5, 2.6, 0.6)]
    for i in range(len(pts) - 1):
        a.beam("Rubber", pts[i], pts[i + 1], 0.45, 0.45)
    a.cyl("Iron", 0.3, 0.4, (-0.5, 2.6, 0.4), rot=(R(-90), 0, 0), seg=8)
    a.bx("Red", (-1.0, -2.05, 0), (-0.2, -1.6, 1.1), bevel=0.05)                                 # jerrycan
    a.bx("Iron", (-0.8, -1.9, 1.1), (-0.4, -1.75, 1.25))
    V.drift(a, (0.9, -1.7, 0), (0.7, 0.5, 0.3))
    cols.add("Heater", (-1.1, -1.5, 0), (1.1, 1.1, 2.4))
    cols.add("Stack", (0.3, -1.05, 2.4), (0.9, -0.5, 5.5))
    markers["Smoke_1"] = ((0.6, -0.8, 5.75), UP)
    markers["Hose_1"] = ((-0.5, 3.0, 0.6), (0, 1, 0))
    center_box(a)
    return info(cols, markers, [
        "Préchauffeur diesel de la dameuse (« dameuse chauffée ») : caisson d'acier sur patins, persiennes, boîtier de "
        "commande rouge, pot d'échappement avec clapet et pare-chaleur, gaine d'air chaud (`_Rubber`) vers l'avant, "
        "jerrycan rouge.",
        "`Smoke_1` : fumée de l'échappement (ParticleEmitter du code) ; `Hose_1` : bout de la gaine. À poser à côté du "
        "garage, gaine tournée vers la dameuse garée."])


# PIS-11 Dameuse a treuil : treuil de reserve sur chassis (flasques jaunes), tambour de cable, potence et crochet
def build_groomer_winch(a):
    cols, markers = V.Cols(), {}
    for x in (-1.2, 1.2):
        a.bx("Iron", (x - 0.2, -2.2, 0), (x + 0.2, 2.0, 0.35))
    for y in (-1.6, 1.4):
        a.bx("Iron", (-1.4, y - 0.15, 0.35), (1.4, y + 0.15, 0.6))
    zc = 2.2
    for s in (-1, 1):
        a.prism_x("Yellow", [(-1.6, 0.6), (1.5, 0.6), (0.6, zc + 1.0), (-0.6, zc + 1.0)], s * 1.3 - 0.12, s * 1.3 + 0.12)
    with grp(a, "Drum"):
        a.cyl("Iron", 0.55, 2.36, (-1.18, 0, zc), rot=(0, R(90), 0), seg=12)
        a.cyl("Steel", 0.85, 1.9, (-0.95, 0, zc), rot=(0, R(90), 0), seg=12)
        for x in (-1.15, 0.95):
            a.cyl("Iron", 1.2, 0.2, (x, 0, zc), rot=(0, R(90), 0), seg=12)
    a.cyl("Iron", 0.4, 0.6, (1.42, 0, zc), rot=(0, R(90), 0), seg=8)                            # moteur hydraulique
    a.beam("Yellow", (0, -0.6, zc + 1.0), (0, 2.2, zc + 1.9), 0.45, 0.4)                         # potence
    a.cyl("Steel", 0.32, 0.3, (-0.15, 2.3, zc + 1.6), rot=(0, R(90), 0), seg=8)
    a.beam("Steel", (0, 0.6, zc + 0.75), (0, 2.25, zc + 1.95), 0.08, 0.08)                       # cable
    a.beam("Steel", (0, 2.55, zc + 1.6), (0, 2.6, 0.9), 0.08, 0.08)
    a.hull("Iron", [(x, y, z) for x in (-0.12, 0.12) for y, z in ((2.45, 0.9), (2.75, 0.9), (2.6, 0.45), (2.85, 0.6))])
    V.drift(a, (-1.4, 1.9, 0), (0.7, 0.5, 0.3))
    cols.add("Winch", (-1.5, -2.2, 0), (1.6, 2.0, zc + 1.2))
    markers["DrumAxis"] = ((0.0, 0.0, zc), (1, 0, 0))
    markers["Hook"] = ((0.0, 2.6, 0.6), None)
    center_box(a)
    return info(cols, markers, [
        "Treuil de dameuse de rechange sur châssis de fer : flasques jaunes (`_Yellow`, la couleur vive), tambour enroulé "
        "de câble d'acier, moteur hydraulique, potence à galet, câble et crochet. Aucune marque.",
        "Tambour : groupe `Drum` à faire tourner autour du LookVector de `DrumAxis` (le câble s'enroule) ; `Hook` : crochet. "
        "Pour « un treuil sur la dameuse », le même modèle peut être soudé sur l'arrière de la dameuse (taille dans la fiche)."])


# =========================================================================================================
# Emplacements du code (SkillVisuals.luau) -> modele. Forme provisoire (metres) pour comparer les emprises.
SPECS = [
    dict(name="MET_Tree_CashRegister", builder=build_cash_register, folder="Tree", budget=800, file="cash_register"),
    dict(name="MET_Tree_TeaThermos", builder=build_tea_thermos, folder="Tree", budget=600, file="tea_thermos"),
    dict(name="MET_Tree_PassDisplay", builder=build_pass_display, folder="Tree", budget=500, file="pass_display"),
    dict(name="MET_Tree_PaintedPoles", builder=build_painted_poles, folder="Tree", budget=600, file="painted_poles"),
    dict(name="MET_Tree_Loudspeaker", builder=build_loudspeaker, folder="Tree", budget=500, file="loudspeaker"),
    dict(name="MET_Tree_OilDrum", builder=build_oil_drum, folder="Tree", budget=700, file="oil_drum"),
    dict(name="MET_Tree_QueueShelter", builder=build_queue_shelter, folder="Tree", budget=1200, file="queue_shelter"),
    dict(name="MET_Tree_LiftMotor", builder=build_lift_motor, folder="Tree", budget=800, file="lift_motor"),
    dict(name="MET_Tree_ServicePlatform", builder=build_service_platform, folder="Tree", budget=900, file="service_platform"),
    dict(name="MET_Tree_EmilePlans", builder=build_emile_plans, folder="Tree", budget=700, file="emile_plans"),
    dict(name="MET_Tree_ControlDesk", builder=build_control_desk, folder="Tree", budget=600, file="control_desk"),
    dict(name="MET_Tree_RedCushions", builder=build_red_cushions, folder="Tree", budget=600, file="red_cushions"),
    dict(name="MET_Tree_PartsCrates", builder=build_parts_crates, folder="Tree", budget=800, file="parts_crates"),
    dict(name="MET_Tree_StoveChimney", builder=build_stove_chimney, folder="Tree", budget=700, file="stove_chimney"),
    dict(name="MET_Tree_CocoaTable", builder=build_cocoa_table, folder="Tree", budget=700, file="cocoa_table"),
    dict(name="MET_Tree_CrepeStand", builder=build_crepe_stand, folder="Tree", budget=1200, file="crepe_stand"),
    dict(name="MET_Tree_Lockers", builder=build_lockers, folder="Tree", budget=700, file="lockers"),
    dict(name="MET_Tree_PhotoTripod", builder=build_photo_tripod, folder="Tree", budget=600, file="photo_tripod"),
    dict(name="MET_Tree_DeliveryTruck", builder=build_delivery_truck, folder="Tree", budget=2000, file="delivery_truck"),
    dict(name="MET_Tree_HelmetShelf", builder=build_helmet_shelf, folder="Tree", budget=900, file="helmet_shelf"),
    dict(name="MET_Tree_StampDesk", builder=build_stamp_desk, folder="Tree", budget=600, file="stamp_desk"),
    dict(name="MET_Tree_EmileNotebook", builder=build_emile_notebook, folder="Tree", budget=700, file="emile_notebook"),
    dict(name="MET_Tree_WaiterTray", builder=build_waiter_tray, folder="Tree", budget=400, file="waiter_tray"),
    dict(name="MET_Tree_PackedSnow", builder=build_packed_snow, folder="Tree", budget=200, file="packed_snow"),
    dict(name="MET_Tree_GroomTracks", builder=build_groom_tracks, folder="Tree", budget=300, file="groom_tracks"),
    dict(name="MET_Tree_Moguls", builder=build_moguls, folder="Tree", budget=700, file="moguls"),
    dict(name="MET_Tree_EngineHeater", builder=build_engine_heater, folder="Tree", budget=700, file="engine_heater"),
    dict(name="MET_Tree_GroomerWinch", builder=build_groomer_winch, folder="Tree", budget=800, file="groomer_winch"),
]

# emplacement (SkillVisuals) -> (modele, PNJ propose, forme provisoire, emprise provisoire en metres X x Z)
SLOTS = [
    ("ACC04_CaissePieces", "MET_Tree_CashRegister", None, "Crate", (1.0, 1.0)),
    ("ACC05_ThermosThe", "MET_Tree_TeaThermos", None, "Post", (0.5, 0.5)),
    ("ACC06_Saisonnier", None, "MET_NPC_Tourist_A", "Person", (0.6, 0.4)),
    ("ACC08_PresentoirForfaits", "MET_Tree_PassDisplay", None, "Crate", (1.0, 1.0)),
    ("REM01_PerchesRepeintes", "MET_Tree_PaintedPoles", None, "Post", (0.5, 0.5)),
    ("REM02_HautParleur", "MET_Tree_Loudspeaker", None, "Post", (0.5, 0.5)),
    ("REM04_BidonHuile", "MET_Tree_OilDrum", None, "Crate", (1.0, 1.0)),
    ("REM05_AbriFile", "MET_Tree_QueueShelter", None, "Shelter", (4.0, 3.0)),
    ("REM06_MoteurRevise", "MET_Tree_LiftMotor", None, "Crate", (1.0, 1.0)),
    ("REM07_TechnicienPylone", "MET_Tree_ServicePlatform", "MET_NPC_Expert_A", "Person", (0.6, 0.4)),
    ("REM08_PlansEmile", "MET_Tree_EmilePlans", None, "Sign", (1.6, 0.2)),
    ("REM09_EcranCommande", "MET_Tree_ControlDesk", None, "Post", (0.5, 0.5)),
    ("REM10_CoussinsRouges", "MET_Tree_RedCushions", None, "Crate", (1.0, 1.0)),
    ("REM11_CaissesPieces", "MET_Tree_PartsCrates", None, "Crate", (1.0, 1.0)),
    ("REM13_ChemineeGare", "MET_Tree_StoveChimney", None, "Post", (0.5, 0.5)),
    ("SER01_VapeurTasses", "MET_Tree_CocoaTable", None, "Post", (0.5, 0.5)),
    ("SER04_Crepiere", "MET_Tree_CrepeStand", None, "Crate", (1.0, 1.0)),
    ("SER05_CasiersRanges", "MET_Tree_Lockers", None, "Crate", (1.0, 1.0)),
    ("SER06_Photographe", "MET_Tree_PhotoTripod", "MET_NPC_Tourist_A", "Person", (0.6, 0.4)),
    ("SER07_CamionLivraison", "MET_Tree_DeliveryTruck", None, "Vehicle", (2.2, 5.0)),
    ("SER08_EtagereCasques", "MET_Tree_HelmetShelf", None, "Crate", (1.0, 1.0)),
    ("SER11_TamponRemise", "MET_Tree_StampDesk", None, "Crate", (1.0, 1.0)),
    ("SER13_CarnetEmile", "MET_Tree_EmileNotebook", None, "Crate", (1.0, 1.0)),
    ("SERSB_ServeurPlateau", "MET_Tree_WaiterTray", "MET_NPC_Tourist_A", "Person", (0.6, 0.4)),
    ("PIS02_NeigeTassee", "MET_Tree_PackedSnow", None, "Post", (0.5, 0.5)),
    ("PIS07_EchappementDameuse", "MET_Tree_EngineHeater", None, "Post", (0.5, 0.5)),
    ("PIS10_TracesMatin", "MET_Tree_GroomTracks", None, "Mound", (3.0, 2.5)),
    ("PIS11_TreuilDameuse", "MET_Tree_GroomerWinch", None, "Crate", (1.0, 1.0)),
    ("PIS13_ChampBosses", "MET_Tree_Moguls", None, "Mound", (3.0, 2.5)),
]


# =========================================================================================================
# Planche de controle : une vignette par modele, meme eclairage, silhouette d'avatar (5 studs) pour l'echelle
def load_rgba(p):
    im = bpy.data.images.load(p)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    px = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)
    bpy.data.images.remove(im)
    return px


def render(sc, built, mdir):
    for b in built:
        V.apply_preview_materials(root, b["objs"])
        for o in b["objs"]:
            k = o.name.rsplit("_", 1)[-1]
            if k in ("Screen", "Fire"):
                o.data.materials[0] = V.simple_mat(f"M_{k}_glow", TREE_KEYS[k][0], 0.3, emit=2.5)
            elif k == "Ice":
                o.data.materials[0] = V.simple_mat("M_Ice_preview", "B4D7EC", 0.1, alpha=0.65)
            elif k in ("PaintBlue", "Cocoa", "Crepe", "PaintGreen"):
                hx = K.PALETTE[k][0]
                o.data.materials[0] = V.simple_mat(f"M_{k}_preview", hx, 0.6)
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    ref = V.person(extra, 0.0, 0.0)
    tiles = []
    for b in built:
        for bb in built:
            for o in bb["objs"]:
                o.hide_render = (bb is not b) or o.name.endswith("_Anchor")
        mn, mx = b["bbox"]
        px = mx.x + 2.0
        for o in ref:
            o.location = (px * V.U, (mn.y + mx.y) / 2 * V.U, 0)
        fmn = (mn.x, mn.y, 0.0)
        fmx = (px + 1.0, mx.y, max(mx.z, 5.0))
        p = V.render_views(root, sc, fmn, fmx, [("v", (0.95, 1.25, 0.6), 50)],
                           os.path.join(mdir, f"lot2_tmp_{b['spec']['file']}"), res=(520, 380), samples=24, zoom=1.12)
        tiles.append(p[0])
    imgs = [load_rgba(p) for p in tiles]
    h, w = imgs[0].shape[:2]
    cols_n, gap = 7, 6
    rows_n = (len(imgs) + cols_n - 1) // cols_n
    Wc, Hc = cols_n * w + (cols_n - 1) * gap, rows_n * h + (rows_n - 1) * gap
    canvas = np.ones((Hc, Wc, 4), dtype=np.float32)
    for i, im in enumerate(imgs):
        r_, c_ = divmod(i, cols_n)
        y0 = Hc - (r_ + 1) * h - r_ * gap
        x0 = c_ * (w + gap)
        canvas[y0:y0 + h, x0:x0 + w] = im
    canvas[..., 3] = 1.0
    out = os.path.join(mdir, "lot2_sheet.png")
    img = bpy.data.images.new("lot2_sheet", Wc, Hc, alpha=False)
    img.colorspace_settings.name = "Non-Color"
    img.pixels[:] = canvas.ravel()
    img.filepath_raw = out
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    for p in tiles:
        try:
            os.remove(p)
        except OSError:
            pass
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    print(f"SHEET {out} {Wc}x{Hc} ordre : " + ", ".join(b["spec"]["name"] for b in built), flush=True)
    return ["assets/models/tree/lot2_sheet.png"]


FICHE = dict(
    intro=["Commande du Studio Director (2026-12-09) : arbre v2, **objets visibles lot 2** = les 29 emplacements de "
           "`src/shared/Config/SkillVisuals.luau` restés en forme provisoire (`asset = nil`). Sens de chaque compétence : "
           "`docs/design/ARBRE_COMPETENCES_XP.md` §2.3. Même méthode, mêmes conventions et même format que le lot 1 "
           "(`docs/reports/import-arbre-lot1-2026-12-09.md`).", "",
           "**Conventions communes** (identiques au lot 1) :",
           "- **Pivot = centre de la boîte englobante, au sol** (2 micro-tétraèdres `_Anchor` invisibles) ; repères justes "
           "après `FinishImport`.",
           "- **Avant = −Z Roblox (LookVector)** = +Y Blender. Une MeshPart par matière et par groupe "
           "(`<Modèle>_<Groupe>_<Clé>`) ; aucune MeshPart ne collisionne (Parts invisibles du dossier `Colliders`) ; repères "
           "= Attachments sous la Part invisible `Markers`.",
           "- Aucun texte, aucun chiffre, aucune marque (DEC-050) : enseignes, plaques de casiers, factures, plans et carnet "
           "sont **vierges** (mots et numéros en SurfaceGui si le jeu en veut).",
           "- Bois naturels, une seule couleur vive par objet (§20) ; véhicule en couleur (vert sapin). **Aucune lumière** "
           "(PointLight / SpotLight) : seulement des pièces Neon (`_Light`, `_Screen`, `_Fire`) que le client règle "
           "(décision QA M2 du lot 1).",
           "- Fumée, vapeur, notes de musique, étincelles : **repères pour des particules du code** (`Smoke_*`, `Steam_*`, "
           "`Notes`, `Shine_*`, `Coins_1`), aucun maillage d'effet.",
           "- Personnages : **aucun nouveau PNJ modélisé** ; les PNJ du lot P9 déjà importés suffisent avec un accessoire "
           "(tableau ci-dessous).",
           "- Réutilisation (DEC-084) : caisse, palette, tasse, pupitre, casque et roue/cabine de véhicule sont des fonctions "
           "communes du script ; le pupitre est le même pour le tampon et le carnet d'Émile.", "",
           "Statut honnête : **généré + exporté + FBX relu dans Blender** (exécuté localement). Rien n'est importé, rien "
           "n'est vérifié en jeu."],
    sections=[],
    limits=["Rien n'est importé dans Studio ; pas de capture en qualité haute et basse (à faire à l'import, DEC-025).",
            "Les emprises sont **plus grandes que les formes provisoires** pour la plupart des objets (tableau "
            "« Emplacements ») : le Lead doit reporter les tailles dans `AssetSizes` et relancer `tests/unit/SkillVisuals.spec` "
            "(plaques, emprises, allées, files, couloirs) ; recaler un emplacement si un contrôle échoue.",
            "Personnages : les figurants du lot P9 n'ont pas de bras séparés ; le plateau du serveur est tenu « à la taille » "
            "(lisible de loin, pas en gros plan). Si le créateur veut un vrai serveur, technicien, photographe ou saisonnier "
            "(tablier, gilet, appareil en main), il faut un lot de PNJ du personnel avec bras séparés comme Léa (planches "
            "124b, 129b de `assets/references/objets/`) : non fait ici.",
            "Effets au sol (neige tassée, traces du matin, bosses) : maillages plats posés sur un sol plat ; sur la pente, le "
            "code doit les aligner sur la normale du relief.",
            "Objets en matières Roblox et couleurs de la palette ; SurfaceAppearance (images Poly Haven CC0 déjà envoyées) "
            "posées par la finition sur les pièces `_WoodDark`, `_WoodLight`, `_Stone` ; aucun nouvel envoi d'image.",
            "Aucun téléchargement (DEC-083) : aucune ressource gratuite ne correspond mieux à ces objets très propres au jeu "
            "(caisse d'Émile, plans, carnet, comptoir à crêpes) ; pas de liste proposée."])


models = V.run_pipeline(root, "model_tree_lot2.py", "lot2", "Arbre de compétences v2, lot 2 (objets visibles)", SPECS,
                        render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="arbre v2 lot 2",
                        category="tree", fiche_prefix="import-arbre", finish_prefix="finish_tree")

# Fiche reecrite avec le tableau des emplacements (emplacement -> modele, PNJ, emprise) et la synthese mesuree
by = {m["name"]: m for m in models}
rows = ["| Emplacement (`MET_Skill_…`) | Modèle à poser (`Tree/…`) | PNJ proposé (`Characters/…`) | Forme provisoire (m, X × Z) | "
        "Emprise du modèle (m, X × Z) | Hauteur (m) |", "|---|---|---|---|---|---|"]
for slot, mname, npc, shape, (sx, sz) in SLOTS:
    if mname:
        x, y, z = by[mname]["rr"]["size_studio"]
        emp = f"{V.fr(x * V.U)} × {V.fr(z * V.U)}"
        hh = V.fr(y * V.U)
    else:
        emp, hh = "—", "—"
    rows.append(f"| `{slot}` | {('`' + mname + '`') if mname else '— (PNJ seul)'} | {('`' + npc + '`') if npc else '—'} | "
                f"{shape} {V.fr(sx, 1)} × {V.fr(sz, 1)} | {emp} | {hh} |")
rows += ["", "PNJ proposés (déjà importés, lot P9, `docs/reports/import-p9-v1-2026-12-07.md`) : masquer `Skis` et `Poles`, "
         "abaisser de `SoleHeight` (à pied), couleurs posées par le code :",
         "- **ACC-06 le saisonnier** : `MET_NPC_Tourist_A` (bonnet, écharpe), doudoune rouge station `#C8282E`, bonnet crème ; "
         "debout derrière le comptoir à côté de Léa (emplacement `onto = Counter` du code). Pas d'accessoire : le comptoir et "
         "la caisse existent déjà.",
         "- **REM-07 le technicien** : `MET_NPC_Expert_A` (veste coque orange, casque), pivot sur le repère `Stand` de "
         "`MET_Tree_ServicePlatform` (plancher à 1,93 m).",
         "- **SER-06 le photographe** : `MET_NPC_Tourist_A`, doudoune bleu nuit, pivot sur le repère `Stand` de "
         "`MET_Tree_PhotoTripod` (derrière l'appareil).",
         "- **SER-SB le serveur** : `MET_NPC_Tourist_A`, doudoune crème, bonnet rouge ; `MET_Tree_WaiterTray` soudé devant "
         "lui (repère `Grip` à ≈ 3,3 studs du sol, 0,9 stud devant le pivot), clonés ensemble quand il circule."]
rows2 = ["| Modèle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |", "|---|---|---|---|---|"]
for m in models:
    x, y, z = m["rr"]["size_studio"]
    rows2.append(f"| `{m['name']}` | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / {m['budget']} | "
                 f"{len(m['rr']['parts'])} | `{m['fbx']}` |")
total = sum(m["rr"]["triangles"] for m in models)
rows2 += ["", f"Total : **{total} triangles** pour {len(models)} modèles. Y = hauteur ; Z = profondeur (avant vers −Z). "
          "Pivot de chacun : centre de la boîte, au sol (y = 0)."]
d = dict(title="Arbre de compétences v2, lot 2 (objets visibles)", script="model_tree_lot2.py", blend="assets/blender/tree/lot2.blend",
         models=models, renders=["assets/models/tree/lot2_sheet.png"] if DO_RENDER else [], finish="finish_tree_lot2_studio.luau")
d.update(FICHE)
d["sections"] = [("Emplacements → modèles (29 emplacements de SkillVisuals.luau)", rows),
                 ("Synthèse (mesurée sur les FBX relus)", rows2)]
V.write_fiche(os.path.join(root, "docs", "reports", f"import-arbre-lot2-{V.TODAY}.md"), d)
print(f"FICHE_SUMMARY total_tris={total} models={len(models)}", flush=True)
