# model_tree_lot1.py : objets visibles de l'arbre de competences v2, lot 1 (docs/design/ARBRE_COMPETENCES_XP.md §7.1
# « Art (lot 1) » et §2.3 bis ; DEC-074, DEC-080). Proprietaire : art-blender-artist. Blender 5.3 headless.
# Usage : blender --background --factory-startup --python tools/blender/model_tree_lot1.py -- <racine> [--no-render]
# Produit : assets/blender/tree/lot1.blend, assets/models/tree/<objet>.fbx (+ _parts.json), assets/models/tree/lot1_sheet.png,
#   tools/blender/finish_tree_lot1_studio.luau, docs/reports/import-arbre-lot1-<date>.md
#
# Conventions (Art Bible §20-§23, village_kit) : construction en STUDS, export en METRES (1 stud = 0,28 m) ; origine au sol,
# au CENTRE de la boite (forcee par 2 micro-tetraedres `_Anchor`, donc pivot de FinishImport = origine du script) ;
# avant / facade cote +Y Blender = -Z Roblox (LookVector) ; une MeshPart par matiere et par groupe nomme
# (<Modele>_<Groupe>_<Cle>) ; aucune MeshPart ne collisionne (Parts simples posees par la finition) ; aucun texte, aucun
# chiffre, aucune marque (DEC-050) : panneaux vierges, plaques d'immatriculation vierges.
# Vehicules : couleurs gardees (DEC-077 ne vise que les batiments de palier 1) : car rouge et creme d'Emile, bus jaune,
# autocar bleu, minibus blanc a bande verte. Formes generiques inventees (aucun modele de constructeur reproduit).
# Canon a neige : version « bois » de la planche assets/references/objets/111 (palier 2), formes seulement.
import bpy, sys, os, math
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

# Cles ajoutees pour ce lot (couleur et matiere posees par la finition, table EXTRA)
TREE_KEYS = {
    "CarBlue": ("2C5AA0", "SmoothPlastic", 0.35, 0.0, True, "peinture bleue de l'autocar du week-end"),
    "Screen": ("8FD3F5", "Neon", 0.30, 0.0, False, "ecran lumineux des bornes de forfaits"),
    "Chalk": ("2E3833", "SmoothPlastic", 0.92, 0.0, False, "ardoise du plat du jour (texte pose par le jeu en SurfaceGui)"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton / bronze : cloche du guichet, table d'orientation"),
    "Fire": ("FF8A3A", "Neon", 0.30, 0.0, False, "braises sous le chaudron"),
}
for _k, _v in TREE_KEYS.items():
    V.VILLAGE_KEYS[_k] = _v
    K.PALETTE.setdefault(_k, _v)


# =========================================================================================================
# Outils communs
def center_box(a, pad=0.0):
    """Force une boite centree sur l'origine (X, Y) et posee au sol : pivot de FinishImport = origine du script."""
    hx = hy = zt = 0.0
    for b in a.bms.values():
        for v in b.verts:
            hx, hy, zt = max(hx, abs(v.co.x)), max(hy, abs(v.co.y)), max(zt, v.co.z)
    hx, hy = hx + pad, hy + pad
    V.anchor(a, (-hx, -hy, 0.0), (hx, hy, zt))
    return hx, hy, zt


def rsec(y, w, zb, zt, rt, rb=0.2, n=3):
    """Section de caisse (plan XZ, a l'ordonnee y) : rectangle de demi-largeur w, coins arrondis (rb en bas, rt en haut)."""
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


def panes(y0, y1, n, gap=0.3):
    w = (y1 - y0 - gap * (n - 1)) / n
    return [(y0 + i * (w + gap), y0 + i * (w + gap) + w) for i in range(n)]


def side_box(a, key, s, xf, y0, y1, z0, z1, t=0.08, out=0.03):
    """Panneau sur le flanc (s = +1 cote droit +X, -1 cote gauche), de xf - out a xf - out + t vers l'exterieur."""
    xa, xb = s * (xf - out), s * (xf - out + t)
    a.bx(key, (min(xa, xb), y0, z0), (max(xa, xb), y1, z1))


def side_poly(a, key, s, xf, poly, t=0.08, out=0.03):
    pts = []
    for y, z in poly:
        for d in (-out, -out + t):
            pts.append((s * (xf + d), y, z))
    a.hull(key, pts)


def raked_glass(a, key, xw, yb, zb, yt, zt, z0, z1, t=0.08, off=0.02):
    """Vitre posee sur un plan incline passant par (yb, zb) et (yt, zt), de z0 a z1, demi-largeur xw."""
    d = Vector((0, yt - yb, zt - zb)).normalized()
    n = Vector((0, d.z, -d.y))
    if n.y < 0:
        n = -n
    pts = []
    for z in (z0, z1):
        y = yb + (z - zb) * (yt - yb) / (zt - zb)
        for x in (-xw, xw):
            for o in (off, off + t):
                p = Vector((x, y, z)) + n * o
                pts.append(tuple(p))
    a.hull(key, pts)


def wheel(a, s, y, r, tw, xo, seg=14):
    """Roue : pneu, jante d'acier sur la face exterieure (x = s * xo), moyeu."""
    xi = xo - tw
    a.cyl("Rubber", r, tw, (s * xo if s < 0 else xi, y, r), rot=(0, R(90), 0), seg=seg, smooth=True)
    a.cyl("Steel", r * 0.58, 0.1, ((s * xo - 0.06) if s < 0 else xo - 0.04, y, r), rot=(0, R(90), 0), seg=10, smooth=True)
    a.cyl("Iron", r * 0.2, 0.08, ((s * xo - 0.14) if s < 0 else xo + 0.06, y, r), rot=(0, R(90), 0), seg=6, smooth=False)


def lip(a, s, xf, y, r, gap=0.3, n=5, key="Iron", w=0.45, h=0.3):
    """Pare-boue : arc de poutres au-dessus de la roue, sur le flanc."""
    rr = r + gap + h / 2
    pts = []
    for i in range(n + 1):
        ang = R(12 + (180 - 24) * i / n)
        pts.append((s * (xf - 0.1), y + rr * math.cos(ang), r + rr * math.sin(ang)))
    for i in range(n):
        a.beam(key, pts[i], pts[i + 1], w, h)


def running_gear(a, W, L2, axles, r, tw, z_body, z0, skirt_key, xo=None, front=None, rear=None):
    """Roues, pare-boue, jupes de caisse entre les passages de roue, caissons sombres des passages."""
    xo = W - 0.25 if xo is None else xo
    holes = [(y - r - 0.45, y + r + 0.45) for y in axles]
    for y in axles:
        for s in (-1, 1):
            wheel(a, s, y, r, tw, xo)
            lip(a, s, W, y, r)
    merged = []
    for h in sorted(holes):
        if merged and h[0] <= merged[-1][1]:
            merged[-1] = (merged[-1][0], max(merged[-1][1], h[1]))
        else:
            merged.append(h)
    yb = -L2 if rear is None else rear
    yf = L2 if front is None else front
    for y0, y1 in spans_between(yb, yf, merged):
        a.bx(skirt_key, (-W, y0, z0), (W, y1, z_body + 0.05), bevel=0.08)
    xin = xo - tw - 0.05
    for y0, y1 in merged:
        a.bx("Iron", (-xin, y0, z0 + 0.2), (xin, y1, z_body + 0.05))
    return merged


def body_hull(a, key, W, z0, H, y_rear, y_fb, y_ft, z_belt, rt, ins=0.35):
    pts = (rsec(y_rear, W - ins, z0 + 0.1, H - 0.15, max(rt - 0.2, 0.15)) + rsec(y_rear + 0.4, W, z0, H, rt)
           + rsec(y_ft - 0.4, W, z0, H, rt) + rsec(y_ft, W - ins, z_belt, H - 0.15, max(rt - 0.2, 0.15))
           + rsec(y_fb - 0.4, W, z0, z_belt, 0.2) + rsec(y_fb, W - ins, z0 + 0.1, z_belt, 0.2))
    a.hull(key, pts, smooth=True)
    # haut du pare-brise (debut de l'arrondi du pavillon)
    return H - 0.15 - max(rt - 0.2, 0.15)


def mirror(a, s, y_root, z_root, y_head, z_head, xh):
    a.beam("Iron", (s * (xh - 0.6), y_root, z_root), (s * xh, y_head, z_head + 0.5), 0.12, 0.12)
    a.bx("Iron", (s * xh - 0.16, y_head - 0.2, z_head - 0.6), (s * xh + 0.16, y_head + 0.2, z_head + 0.6), bevel=0.06)


def veh_info(W, L2, H, door_y, lights, exhaust, extra_doc=None, extra_markers=None):
    cols = V.Cols()
    cols.add("Hull", (-W, -L2, 0.7), (W, L2, H))
    markers = {"Door_1": ((W + 1.5, door_y, 0.0), (1, 0, 0)),
               "Lights_FL": ((-lights[0], lights[1], lights[2]), (0, 1, 0)),
               "Lights_FR": ((lights[0], lights[1], lights[2]), (0, 1, 0)),
               "Exhaust": (exhaust, (0, -1, 0))}
    markers.update(extra_markers or {})
    doc = [f"Demi-longueur hors pare-chocs : **{V.fr(L2)} studs** (attribut `HalfLength`) ; avant = LookVector (−Z Roblox).",
           "`Door_1` : point au sol à 1,5 stud de la porte des voyageurs (côté droit, +X), tourné vers l'extérieur : les "
           "skieurs descendent là (~10 visibles, DEC-073).",
           "`Lights_FL` / `Lights_FR` : phares (SpotLight ≤ 20 studs si le code les allume) ; `Exhaust` : fumée froide au "
           "démarrage.",
           "Collision : une seule Part `Hull` (boîte de la caisse) pour le véhicule garé ; le code peut la désactiver "
           "pendant le trajet (PivotTo côté client, comme le petit train). Roues fixes (non séparées)."]
    return dict(cols=cols, markers=markers, attrs={"HalfLength": V.num(L2)}, groups_doc=doc + (extra_doc or []))


# =========================================================================================================
# 1. Minibus du ski-club (ACC-03) : blanc, bande verte, coffre a skis sur le toit
def build_minibus(a, roof="box", band="PisteGreen"):
    """roof = "box" (coffre a skis, ACC-03) ou "rack" (galerie, bagages et skis : variante navette de la planche 178)."""
    L2, W, H, r, tw = 9.5, 3.6, 8.8, 1.2, 0.7
    zb, z0 = 2.75, 0.7
    yf, yr = 9.25, -9.25
    running_gear(a, W, yf, (6.3, -5.6), r, tw, zb, z0, "White", rear=yr)
    # caisse et cabine (pare-brise tres incline) ; capot separe (profil non convexe)
    ztop = body_hull(a, "White", W, zb, H, yr, 7.2, 5.0, 4.9, 0.9)
    a.hull("White", rsec(7.0, W - 0.1, zb, 4.95, 0.4) + rsec(8.9, W - 0.15, zb, 4.5, 0.45) + rsec(yf, W - 0.5, zb + 0.1, 4.3, 0.35),
           smooth=True)
    raked_glass(a, "GlassDark", W - 0.55, 7.2, 4.9, 5.0, ztop, 5.2, ztop - 0.25)
    for s in (-1, 1):
        cab = [(4.6, 5.4), (6.45, 5.4), (5.05, 7.6), (4.6, 7.6)]
        side_poly(a, "GlassDark", s, W, cab)
        side_box(a, band, s, W, -9.0, 7.0, 3.9, 4.45)
        if s < 0:
            for y0, y1 in panes(-8.6, 4.35, 4):
                side_box(a, "GlassDark", s, W, y0, y1, 5.4, 7.6)
        else:
            for y0, y1 in panes(-8.6, 0.3, 3):
                side_box(a, "GlassDark", s, W, y0, y1, 5.4, 7.6)
            side_box(a, "Iron", s, W, 0.5, 4.35, 0.9, 7.9, t=0.06)                 # porte coulissante : joint
            side_box(a, "White", s, W, 0.62, 4.23, 1.0, 5.25, t=0.1)
            side_box(a, "GlassDark", s, W, 0.62, 4.23, 5.4, 7.6, t=0.1)
            side_box(a, "Iron", s, W, 3.6, 3.95, 4.2, 4.4, t=0.16)                 # poignee
        mirror(a, s, 6.9, 5.2, 7.4, 5.6, W + 0.55)
    # face avant : calandre, phares, pare-chocs, plaque vierge
    a.bx("Iron", (-1.5, yf - 0.05, 3.1), (1.5, yf + 0.03, 4.0), bevel=0.04)
    for s in (-1, 1):
        a.bx("Light", (s * 2.0 - 0.45, yf - 0.1, 3.55), (s * 2.0 + 0.45, yf + 0.03, 4.05), bevel=0.04)
    a.bx("Iron", (-W + 0.2, yf - 0.2, 1.4), (W - 0.2, L2, 2.3), bevel=0.1)
    a.bx("White", (-0.9, L2 - 0.02, 1.6), (0.9, L2 + 0.02, 2.1))
    # arriere : lunette, feux, pare-chocs
    a.bx("GlassDark", (-2.6, yr - 0.07, 5.4), (2.6, yr + 0.05, 7.6))
    for s in (-1, 1):
        a.bx("Red", (s * 2.95 - 0.2, yr - 0.07, 3.3), (s * 2.95 + 0.2, yr + 0.05, 5.0))
    a.bx("Iron", (-W + 0.2, -L2, 1.4), (W - 0.2, yr + 0.2, 2.3), bevel=0.1)
    a.cyl("Iron", 0.14, 0.45, (-2.2, yr + 0.2, 1.1), rot=(R(90), 0, 0), seg=6, smooth=False)
    # toit : barres et coffre a skis
    for s in (-1, 1):
        a.bx("Steel", (s * 2.3 - 0.12, -7.6, H - 0.05), (s * 2.3 + 0.12, 3.2, H + 0.25))
    for y in (-5.5, 1.0):
        a.bx("Iron", (-2.5, y - 0.15, H + 0.25), (2.5, y + 0.15, H + 0.4))
    if roof == "box":
        a.hull("Iron", rsec(-6.4, 1.45, H + 0.4, H + 1.2, 0.35) + rsec(2.0, 1.45, H + 0.4, H + 1.2, 0.35)
               + rsec(-6.9, 1.1, H + 0.5, H + 1.05, 0.25) + rsec(2.5, 1.1, H + 0.5, H + 1.05, 0.25), smooth=True)
    else:
        # galerie tubulaire (cadre, ridelles, traverses) ; 3 valises, sac, paire de skis
        zr = H + 0.75
        for s in (-1, 1):
            a.beam("Iron", (s * 2.75, -8.0, zr), (s * 2.75, 3.8, zr), 0.16, 0.16)
            a.beam("Iron", (s * 2.75, -8.0, zr + 0.5), (s * 2.75, 3.8, zr + 0.5), 0.12, 0.12)
            for y in (-8.0, -4.0, 0.0, 3.8):
                a.beam("Iron", (s * 2.75, y, zr), (s * 2.75, y, zr + 0.5), 0.1, 0.1)
            for y in (-7.6, 3.4):
                a.beam("Iron", (s * 2.3, y, H + 0.4), (s * 2.75, y, zr), 0.14, 0.14)
        for y in (-8.0, -5.6, -3.2, -0.8, 1.6, 3.8):
            a.beam("Iron", (-2.75, y, zr), (2.75, y, zr), 0.12, 0.12)
        a.beam("Iron", (-2.75, 3.8, zr + 0.5), (2.75, 3.8, zr + 0.5), 0.12, 0.12)
        for (x0, y0, x1, y1, h, k) in ((-2.4, -7.6, -0.3, -4.6, 1.3, "Timber"), (0.1, -7.4, 2.4, -4.9, 1.05, "CarBlue"),
                                       (-2.3, -4.2, 0.2, -1.2, 1.15, "CarBlue"), (0.5, -4.0, 2.4, -1.6, 0.95, "Timber")):
            a.bx(k, (x0, y0, zr + 0.08), (x1, y1, zr + 0.08 + h), bevel=0.12)
            a.bx("Iron", ((x0 + x1) / 2 - 0.35, y0 - 0.12, zr + h - 0.1), ((x0 + x1) / 2 + 0.35, y0, zr + h + 0.02))
        a.cyl("Red", 0.5, 2.2, (-1.2, -0.2, zr + 0.55), rot=(0, R(90), 0), seg=10)
        for x in (1.1, 1.5):
            a.bx("Red", (x - 0.16, -0.8, zr + 0.12), (x + 0.16, 3.7, zr + 0.2))
            a.bx("Red", (x - 0.16, 3.4, zr + 0.2), (x + 0.16, 3.8, zr + 0.5))
    center_box(a)
    return veh_info(W, L2, H, 2.4, (2.0, yf + 0.05, 3.8), (-2.2, yr - 0.3, 1.25))


# =========================================================================================================
# 2. Bus jaune, navette de la gare (ACC-12)
def build_shuttle(a):
    L2, W, H, r, tw = 17.0, 4.3, 10.4, 1.6, 0.9
    zb, z0 = 3.6, 0.75
    yf, yr = 16.75, -16.75
    running_gear(a, W, yf, (10.8, -8.8), r, tw, zb, z0, "Yellow", rear=yr)
    ztop = body_hull(a, "Yellow", W, zb, H, yr, yf, 16.3, 4.1, 1.0)
    raked_glass(a, "GlassDark", W - 0.6, yf, 4.1, 16.3, ztop, 4.4, ztop - 0.3)
    a.bx("Iron", (-0.08, yf - 0.6, 4.4), (0.08, yf + 0.05, ztop - 0.3))                    # montant central
    for s in (-1, 1):
        if s < 0:
            for y0, y1 in panes(-15.9, 15.6, 8):
                side_box(a, "GlassDark", s, W, y0, y1, 5.0, 8.8)
        else:
            for y0, y1 in panes(-15.9, -1.7, 4) + panes(1.7, 12.9, 3):
                side_box(a, "GlassDark", s, W, y0, y1, 5.0, 8.8)
            for d0, d1 in ((13.2, 15.9), (-1.4, 1.4)):                                       # 2 portes a 2 vantaux
                side_box(a, "Iron", s, W, d0, d1, 0.9, 9.2, t=0.08)
                m = (d0 + d1) / 2
                for y0, y1 in ((d0 + 0.14, m - 0.05), (m + 0.05, d1 - 0.14)):
                    side_box(a, "GlassDark", s, W, y0, y1, 1.05, 9.05, t=0.12)
        mirror(a, s, 16.0, 8.2, 16.5, 7.6, W + 0.7)
    # face avant
    for s in (-1, 1):
        a.bx("Light", (s * 3.3 - 0.55, yf - 0.1, 2.0), (s * 3.3 + 0.55, yf + 0.04, 2.6), bevel=0.04)
    a.bx("White", (-1.0, yf - 0.05, 1.7), (1.0, yf + 0.04, 2.3))                             # plaque vierge
    a.bx("Iron", (-W + 0.2, yf - 0.2, 0.7), (W - 0.2, L2, 1.5), bevel=0.1)
    a.bx("Iron", (-3.2, 16.2, ztop - 0.25), (3.2, 16.45, ztop + 0.1))                       # girouette vierge (eteinte)
    # arriere
    a.bx("GlassDark", (-3.2, yr - 0.07, 6.2), (3.2, yr + 0.05, 9.0))
    a.bx("Iron", (-3.4, yr - 0.07, 1.6), (3.4, yr + 0.05, 3.4))                              # grille moteur
    for s in (-1, 1):
        a.bx("Red", (s * 3.7 - 0.2, yr - 0.07, 3.9), (s * 3.7 + 0.2, yr + 0.05, 6.0))
    a.bx("Iron", (-W + 0.2, -L2, 0.7), (W - 0.2, yr + 0.2, 1.5), bevel=0.1)
    a.cyl("Iron", 0.16, 0.45, (-3.0, yr + 0.2, 1.0), rot=(R(90), 0, 0), seg=6, smooth=False)
    # toit blanc et climatisation
    a.bx("White", (-W + 1.15, -16.0, H - 0.08), (W - 1.15, 15.8, H + 0.18))
    a.bx("White", (-2.4, -12.0, H + 0.18), (2.4, -5.0, H + 1.0), bevel=0.2)
    center_box(a)
    return veh_info(W, L2, H, 14.55, (3.3, yf + 0.05, 2.3), (-3.0, yr - 0.3, 1.15),
                    extra_markers={"Door_2": ((W + 1.5, 0.0, 0.0), (1, 0, 0))},
                    extra_doc=["`Door_2` : porte du milieu (même côté)."])


# =========================================================================================================
# 3. Autocar bleu, car du week-end (ACC-SA)
def build_coach(a):
    L2, W, H, r, tw = 20.0, 4.4, 12.6, 1.8, 1.0
    zb, z0 = 4.1, 0.9
    yf, yr = 19.75, -19.75
    merged = running_gear(a, W, yf, (14.6, -9.6, -13.2), r, tw, zb, z0, "CarBlue", rear=yr)
    ztop = body_hull(a, "CarBlue", W, zb, H, yr, yf, 19.0, 5.0, 1.2)
    raked_glass(a, "GlassDark", W - 0.6, yf, 5.0, 19.0, ztop, 5.4, ztop - 0.3)
    a.bx("Iron", (-0.08, yf - 0.8, 5.4), (0.08, yf + 0.05, ztop - 0.3))
    for s in (-1, 1):
        side_box(a, "White", s, W, -19.3, 16.8 if s > 0 else 19.2, 4.5, 5.0)              # bande blanche
        for y in (-3.3, 2.0, 7.3):                                                          # portes des soutes
            side_box(a, "Iron", s, W, y - 0.05, y + 0.05, 1.1, 3.9, t=0.06)
        if s < 0:
            for y0, y1 in panes(-18.6, 18.6, 9, 0.25):
                side_box(a, "GlassDark", s, W, y0, y1, 6.2, 10.9)
        else:
            for y0, y1 in panes(-18.6, 16.7, 8, 0.25):
                side_box(a, "GlassDark", s, W, y0, y1, 6.2, 10.9)
            side_box(a, "Iron", s, W, 16.95, 19.0, 1.0, 11.0, t=0.08)                    # porte avant
            side_box(a, "GlassDark", s, W, 17.1, 18.85, 1.15, 10.85, t=0.12)
        mirror(a, s, 19.4, 10.4, 19.6, 8.4, W + 0.55)
    # face avant : phares, calandre, pare-chocs, plaque vierge
    for s in (-1, 1):
        a.bx("Light", (s * 3.4 - 0.6, yf - 0.1, 2.5), (s * 3.4 + 0.6, yf + 0.04, 3.1), bevel=0.04)
    a.bx("Iron", (-2.3, yf - 0.1, 1.9), (2.3, yf + 0.04, 3.4), bevel=0.05)
    a.bx("White", (-1.0, yf - 0.05, 1.2), (1.0, yf + 0.06, 1.7))
    a.bx("Iron", (-W + 0.15, yf - 0.2, 0.75), (W - 0.15, L2, 1.15), bevel=0.08)
    # arriere : lunette, grille moteur, feux verticaux, pare-chocs
    a.bx("GlassDark", (-3.2, yr - 0.07, 8.2), (3.2, yr + 0.05, 11.0))
    a.bx("Iron", (-3.4, yr - 0.07, 1.4), (3.4, yr + 0.05, 3.6))
    for s in (-1, 1):
        a.bx("Red", (s * 3.75 - 0.2, yr - 0.07, 4.6), (s * 3.75 + 0.2, yr + 0.05, 7.0))
    a.bx("Iron", (-W + 0.15, -L2, 0.75), (W - 0.15, yr + 0.2, 1.15), bevel=0.08)
    a.cyl("Iron", 0.16, 0.45, (-3.0, yr + 0.2, 1.2), rot=(R(90), 0, 0), seg=6, smooth=False)
    # pavillon blanc, climatisation
    a.bx("White", (-W + 1.35, -19.0, H - 0.08), (W - 1.35, 18.4, H + 0.18))
    a.bx("White", (-2.4, -14.0, H + 0.18), (2.4, -6.0, H + 1.1), bevel=0.2)
    center_box(a)
    return veh_info(W, L2, H, 17.95, (3.4, yf + 0.05, 2.8), (-3.0, yr - 0.3, 1.35),
                    extra_doc=["Autocar à 3 essieux (essieu suiveur), soutes à bagages entre les essieux (joints `_Iron`)."])


# =========================================================================================================
# 4. Le vieux car d'Emile (ACC-SB, signature) : annees 1960, capot avant, rouge et creme, galerie a skis
def build_emile_bus(a):
    L2, W, H, r, tw = 16.0, 4.0, 11.2, 1.6, 0.85
    zb, z0, zbelt = 3.6, 1.3, 6.4
    yr, yw = -15.75, 9.0          # arriere, mur avant de la caisse (le capot est devant)
    yfa = 11.8                    # essieu avant (sous les ailes)
    ya = -8.6                     # essieu arriere
    for s in (-1, 1):
        wheel(a, s, yfa, r, tw, 3.95)
        wheel(a, s, ya, r, tw, W - 0.25)
        lip(a, s, W, ya, r)
    hole = (ya - r - 0.45, ya + r + 0.45)
    for y0, y1 in spans_between(yr, yw, [hole]):
        a.bx("Red", (-W, y0, z0), (W, y1, zb + 0.05), bevel=0.08)
    a.bx("Iron", (-(W - 0.25 - tw - 0.05), hole[0], z0 + 0.2), (W - 0.25 - tw - 0.05, hole[1], zb + 0.05))
    a.bx("Iron", (-1.7, yw - 0.1, 1.2), (1.7, 15.0, 3.2))                                   # chassis sous le capot
    a.bx("Iron", (-3.0, yfa - 0.2, 1.3), (3.0, yfa + 0.2, 1.75))                             # essieu avant
    # caisse : bas rouge, haut creme (deux coques), toit arrondi
    a.hull("Red", rsec(yr, W - 0.4, zb, zbelt, 0.05) + rsec(yr + 0.4, W, zb, zbelt, 0.05)
           + rsec(yw - 0.4, W, zb, zbelt, 0.05) + rsec(yw, W - 0.4, zb, zbelt, 0.05), smooth=True)
    a.hull("Cream", rsec(yr, W - 0.4, zbelt, H - 0.1, 1.2) + rsec(yr + 0.4, W, zbelt, H, 1.4)
           + rsec(8.2, W, zbelt, H, 1.4) + rsec(8.6, W - 0.4, zbelt, H - 0.15, 1.2)
           + rsec(8.6, W, zbelt, 6.8, 0.05) + rsec(yw, W - 0.4, zbelt, 6.8, 0.05), smooth=True)
    # capot et ailes avant
    a.hull("Red", rsec(8.9, 2.1, 3.0, 6.0, 1.0) + rsec(14.6, 1.9, 3.1, 5.5, 0.9) + rsec(15.3, 1.5, 3.3, 5.0, 0.7), smooth=True)
    for s in (-1, 1):
        rr = r + 0.35
        pts = [(s * 3.25, yfa + rr * math.cos(R(a_)), r + rr * math.sin(R(a_))) for a_ in (0, 25, 50, 75, 100, 125, 150, 180)]
        pts[0] = (s * 3.25, yfa + rr + 0.3, 2.2)                                            # avant de l'aile, plus bas
        for i in range(len(pts) - 1):
            a.beam("Red", pts[i], pts[i + 1], 1.95, 0.24)
        a.bx("Red", (s * 2.1 - (0.0 if s > 0 else 0.2), yw - 0.1, 3.4), (s * 2.1 + (0.2 if s > 0 else 0.0), yfa - 1.6, 3.9))
        # phares ronds sur potence
        a.beam("Iron", (s * 2.0, 13.0, 4.5), (s * 3.05, 13.5, 4.65), 0.16, 0.16)
        a.cyl("Steel", 0.55, 0.45, (s * 3.1, 13.4, 4.7), rot=(R(-90), 0, 0), seg=10, smooth=True)
        a.cyl("Light", 0.44, 0.06, (s * 3.1, 13.85, 4.7), rot=(R(-90), 0, 0), seg=10, smooth=True)
    # calandre chromee
    a.bx("Steel", (-1.2, 15.2, 3.4), (1.2, 15.42, 4.95), bevel=0.05)
    a.bx("Iron", (-1.0, 15.38, 3.55), (1.0, 15.48, 4.8))
    for i in range(5):
        x = -0.8 + 0.4 * i
        a.bx("Steel", (x - 0.05, 15.4, 3.55), (x + 0.05, 15.54, 4.8))
    # pare-chocs chromes (avant avec butoirs), plaque vierge
    a.bx("Steel", (-3.6, 15.55, 1.6), (3.6, 15.95, 2.3), bevel=0.12)
    for s in (-1, 1):
        a.bx("Steel", (s * 1.6 - 0.2, 15.7, 1.6), (s * 1.6 + 0.2, L2, 2.9), bevel=0.08)
    a.bx("Cream", (-0.8, 15.9, 1.75), (0.8, L2, 2.15))
    a.bx("Steel", (-3.8, -L2, 1.6), (3.8, yr + 0.15, 2.3), bevel=0.12)
    # pare-brise en deux glaces, montant central
    ztop = H - 0.15 - 1.2
    for x0, x1 in ((-3.2, -0.15), (0.15, 3.2)):
        d = Vector((0, 8.6 - yw, ztop - 6.8)).normalized()
        n = Vector((0, d.z, -d.y))
        pts = []
        for z in (7.1, 9.6):
            y = yw + (z - 6.8) * (8.6 - yw) / (ztop - 6.8)
            for x in (x0, x1):
                for o in (0.02, 0.1):
                    pts.append(tuple(Vector((x, y, z)) + n * o))
        a.hull("GlassDark", pts)
    # flancs : baguette chromee a la ceinture, vitres, lanterneaux de toit (vitres d'angle des cars alpins)
    for s in (-1, 1):
        side_box(a, "Steel", s, W, -15.3, 8.8, 6.33, 6.52, t=0.07)
        ys = panes(-14.8, 7.8, 7, 0.4) if s < 0 else panes(-14.8, 4.6, 6, 0.4)
        for y0, y1 in ys:
            side_box(a, "GlassDark", s, W, y0, y1, 7.0, 9.4)
            c = Vector((s * (W - 1.4 + 1.4 * math.cos(R(45))), (y0 + y1) / 2, H - 1.4 + 1.4 * math.sin(R(45))))
            nrm = Vector((s * math.cos(R(45)), 0, math.sin(R(45))))
            a.box("GlassDark", (0.08, y1 - y0, 0.75), tuple(c + nrm * 0.03), rot=(0, R(-45 * s), 0))
        mirror(a, s, 8.8, 8.0, 9.6, 7.4, W + 0.55)
    # porte des voyageurs (droite, 2 vantaux : bas rouge, haut vitre), marchepied
    side_box(a, "Iron", 1, W, 5.0, 7.6, 1.4, 9.6, t=0.08)
    for y0, y1 in ((5.12, 6.25), (6.35, 7.48)):
        side_box(a, "Red", 1, W, y0, y1, 1.55, 6.3, t=0.12)
        side_box(a, "GlassDark", 1, W, y0, y1, 6.5, 9.45, t=0.12)
    a.bx("Iron", (W - 0.2, 5.0, 1.0), (W + 0.35, 7.6, 1.3))
    # arriere : lunette, feux ronds, echelle de la galerie, pot d'echappement
    a.bx("GlassDark", (-2.2, yr - 0.07, 7.4), (2.2, yr + 0.05, 9.4))
    for s in (-1, 1):
        a.cyl("Red", 0.3, 0.12, (s * 3.0, yr + 0.03, 4.4), rot=(R(90), 0, 0), seg=10, smooth=True)
    for x in (2.55, 3.35):
        a.bx("Iron", (x - 0.06, yr - 0.22, 2.0), (x + 0.06, yr - 0.1, H + 0.5))
    for i in range(10):
        z = 2.6 + i * 0.9
        a.bx("Iron", (2.55, yr - 0.2, z - 0.05), (3.35, yr - 0.12, z + 0.05))
    a.cyl("Iron", 0.17, 0.5, (-2.5, yr + 0.3, 1.4), rot=(R(90), 0, 0), seg=6, smooth=False)
    # galerie de toit : rails, skis de bois, valises de cuir, malle
    for s in (-1, 1):
        a.bx("Iron", (s * 2.35 - 0.08, -13.0, H + 0.3), (s * 2.35 + 0.08, 6.0, H + 0.45))
        for y in (-12.0, -6.0, 0.0, 5.0):
            a.bx("Iron", (s * 2.35 - 0.06, y - 0.06, H - 0.2), (s * 2.35 + 0.06, y + 0.06, H + 0.3))
    for y in (-13.0, 6.0):
        a.bx("Iron", (-2.45, y - 0.06, H + 0.3), (2.45, y + 0.06, H + 0.45))
    for i in range(7):
        x = -1.8 + 0.6 * i
        a.bx("WoodLight", (x - 0.16, -12.4, H + 0.45), (x + 0.16, -2.2, H + 0.53))
        a.box("WoodLight", (0.32, 0.9, 0.08), (x, -1.8, H + 0.68), rot=(R(25), 0, 0))
    a.bx("Leather", (-2.0, 0.3, H + 0.45), (-0.1, 2.6, H + 1.35), bevel=0.1)
    a.bx("Leather", (0.2, 0.6, H + 0.45), (1.9, 2.3, H + 1.05), bevel=0.1)
    a.bx("Timber", (-1.6, 3.0, H + 0.45), (1.6, 5.4, H + 1.5), bevel=0.08)
    a.bx("Iron", (-1.65, 3.6, H + 0.45), (1.65, 3.75, H + 1.55))
    a.bx("Iron", (-1.65, 4.65, H + 0.45), (1.65, 4.8, H + 1.55))
    center_box(a)
    return veh_info(W, L2, H, 6.3, (3.1, 13.9, 4.7), (-2.5, yr - 0.25, 1.57),
                    extra_doc=["Signature de l'Accueil (ACC-SB, le car d'Émile) : rouge et crème des années 1960, capot avant, "
                               "calandre et pare-chocs chromés (`_Steel`), lanterneaux de toit, galerie avec skis de bois "
                               "(`_WoodLight`), valises et malle. Aucun logo, aucune plaque lisible."])


# =========================================================================================================
# 5. Kiosque de l'office du tourisme (ACC-09) : bois, toit en pavillon enneige, drapeau de la station
def build_kiosk(a):
    cols, markers = V.Cols(), {}
    a.bx("Stone", (-3.6, -3.2, 0), (3.6, 3.2, 0.8), bevel=0.05)
    a.bx("WoodDark", (-3.3, -2.9, 0.8), (3.3, 1.9, 7.6))                                    # corps
    a.bx("WoodDark", (-3.3, 1.9, 0.8), (3.3, 2.9, 3.6))                                     # allege du comptoir
    a.bx("WoodDark", (-3.3, 1.9, 6.4), (3.3, 2.9, 7.6))                                     # linteau
    for s in (-1, 1):
        a.bx("WoodDark", (min(s * 2.4, s * 3.3), 1.9, 3.6), (max(s * 2.4, s * 3.3), 2.9, 6.4))    # jambages
    a.bx("WoodLight", (-2.4, 1.86, 3.6), (2.4, 1.92, 6.4))                                   # fond eclaire de la niche
    for z in (4.5, 5.4):                                                                     # etageres de brochures
        a.bx("WoodLight", (-2.3, 1.5, z - 0.08), (2.3, 1.95, z))
        for i in range(7):
            x = -2.0 + 0.66 * i
            a.box("Paper", (0.45, 0.06, 0.6), (x, 1.82, z + 0.3), rot=(R(-12), 0, 0))
    a.bx("WoodLight", (-2.7, 1.7, 3.6), (2.7, 3.35, 3.85), bevel=0.04)                       # comptoir
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.bx("Timber", (sx * 3.3 - 0.25, sy * 2.9 - 0.25, 0.8), (sx * 3.3 + 0.25, sy * 2.9 + 0.25, 7.6))
    a.bx("Timber", (-3.45, -3.05, 7.4), (3.45, 3.05, 7.75))
    # toit en pavillon enneige, epi de fer
    a.cone("Roof", 4.55 * math.sqrt(2), 3.0, (0, 0, 7.6), seg=4, twist=R(45), smooth=False)
    a.cone("Snow", 4.4 * math.sqrt(2), 2.95, (0, 0, 7.82), seg=4, twist=R(45), smooth=False)
    a.cyl("Iron", 0.12, 1.4, (0, 0, 10.4), seg=6)
    a.ico("Iron", 0.22, (0, 0, 11.8), sub=1)
    V.icicles(a, -3.8, 3.8, 4.2, 7.55, 6, hmax=0.9)
    V.sign_board(a, (0, 3.05, 6.95), 4.4, 0.8, t=0.22, snow=False)
    markers["Light_1"] = (V.wall_lantern(a, "F", 2.9, 2.85, 4.5, s_=0.8), None)
    # mat et drapeau de la station (toile rouge, montagne blanche ; aucun texte)
    a.bx("Stone", (-4.95, -2.95, 0), (-3.65, -1.65, 0.6), bevel=0.05)
    a.cyl("Iron", 0.15, 17.6, (-4.3, -2.3, 0.6), r2=0.11, seg=6)
    a.ico("Brass", 0.25, (-4.3, -2.3, 18.35), sub=1)
    g = a.group
    a.group = "Flag"
    a.bx("Fabric", (-4.18, -2.33, 14.9), (-0.9, -2.27, 17.0))
    a.prism_y("White", [(-3.3, 15.4), (-2.55, 16.45), (-2.15, 15.95), (-1.8, 16.3), (-1.4, 15.4)], -2.38, -2.22)
    a.group = g
    V.drift(a, (-3.0, -3.4, 0), (1.6, 0.9, 0.5))
    V.drift(a, (3.4, -2.0, 0), (0.9, 1.4, 0.45))
    cols.add("Body", (-3.6, -3.2, 0), (3.6, 2.9, 7.6))
    cols.add("Counter", (-2.7, 2.9, 0), (2.7, 3.35, 3.85))
    cols.add("Pole", (-4.55, -2.55, 0), (-4.05, -2.05, 18.2))
    markers["Visitor"] = ((0.0, 4.6, 0.0), (0, -1, 0))
    markers["Flag_1"] = ((-4.3, -2.3, 18.2), None)
    center_box(a)
    return dict(cols=cols, markers=markers,
                groups_doc=["`_Sign_WoodLight` : enseigne vierge (« Office du tourisme » posé par le jeu en SurfaceGui, face avant).",
                            "`_Flag_Fabric` / `_Flag_White` : drapeau de la station (toile rouge, montagne blanche, sans texte), "
                            "groupe séparé si le code veut l'animer.",
                            "`Visitor` : point au sol devant le comptoir, tourné vers le kiosque ; `Light_1` : ampoule de la "
                            "lanterne."])


# =========================================================================================================
# 6. Bornes de forfaits (ACC-10) : 2 bornes lumineuses habillees de bois
def build_ticket_kiosks(a):
    cols, markers = V.Cols(), {}
    for i, x in enumerate((-1.8, 1.8), start=1):
        a.bx("Concrete", (x - 0.95, -0.75, 0), (x + 0.95, 0.75, 0.4), bevel=0.05)
        a.bx("WoodDark", (x - 0.75, -0.55, 0.4), (x + 0.75, 0.55, 5.0), bevel=0.05)
        for s in (-1, 1):
            a.bx("Timber", (x + s * 0.75 - 0.1, -0.6, 0.4), (x + s * 0.75 + 0.1, 0.6, 5.0))
        a.bx("Iron", (x - 0.62, 0.5, 1.2), (x + 0.62, 0.62, 2.0))                            # bac a tickets
        a.bx("Steel", (x - 0.35, 0.5, 2.55), (x + 0.35, 0.68, 2.95))                         # lecteur de carte
        a.box("Iron", (1.25, 0.12, 1.35), (x, 0.62, 3.85), rot=(R(-15), 0, 0))                # cadre d'ecran
        g = a.group
        a.group = f"Screen{i}"
        a.box("Screen", (1.05, 0.06, 1.15), (x, 0.69, 3.86), rot=(R(-15), 0, 0))
        a.group = g
        a.bx("Iron", (x - 0.9, -0.7, 5.0), (x + 0.9, 0.85, 5.22), bevel=0.04)                  # chapeau
        a.bx("Light", (x - 0.7, 0.62, 4.75), (x + 0.7, 0.72, 4.92))                          # bandeau lumineux
        a.bx("Snow", (x - 0.85, -0.65, 5.22), (x + 0.85, 0.8, 5.42), bevel=0.08, smooth=True)
        cols.add(f"Kiosk{i}", (x - 0.95, -0.75, 0), (x + 0.95, 0.85, 5.22))
        markers[f"Screen_{i}"] = ((x, 0.76, 3.86), (0, math.cos(R(15)), math.sin(R(15))))
        markers[f"Visitor_{i}"] = ((x, 2.2, 0.0), (0, -1, 0))
    V.drift(a, (0, 0.0, 0), (1.0, 0.8, 0.35))
    center_box(a)
    return dict(cols=cols, markers=markers,
                groups_doc=["`_Screen1_Screen` / `_Screen2_Screen` : écrans (Neon bleu clair) ; `_Light` : bandeau chaud sous le "
                            "chapeau. `Screen_1`, `Screen_2` : centre des écrans (inclinés de 15°) ; `Visitor_1`, `Visitor_2` : "
                            "point au sol devant chaque borne."])


# =========================================================================================================
# 7. Ardoise du plat du jour (SER-SA) : panneau vertical sur pieds, petit toit
def build_dish_board(a):
    cols, markers = V.Cols(), {}
    for s in (-1, 1):
        a.bx("Timber", (s * 2.0 - 0.17, -0.17, 0), (s * 2.0 + 0.17, 0.17, 6.5))
        a.bx("Timber", (s * 2.0 - 0.2, -0.9, 0), (s * 2.0 + 0.2, 0.9, 0.28), bevel=0.04)
        a.beam("Timber", (s * 2.0, -0.75, 0.25), (s * 2.0, -0.1, 1.4), 0.14, 0.14)
    a.bx("WoodLight", (-1.85, -0.14, 1.3), (1.85, 0.14, 5.4), bevel=0.03)                     # cadre (dos)
    g = a.group
    a.group = "Board"
    a.bx("Chalk", (-1.6, 0.1, 1.55), (1.6, 0.2, 5.15))
    a.group = g
    for z0, z1 in ((1.3, 1.55), (5.15, 5.4)):
        a.bx("WoodLight", (-1.85, 0.1, z0), (1.85, 0.3, z1), bevel=0.03)
    for s in (-1, 1):
        a.bx("WoodLight", (s * 1.725 - 0.125, 0.1, 1.55), (s * 1.725 + 0.125, 0.3, 5.15), bevel=0.03)
    a.bx("WoodLight", (-1.6, 0.25, 1.2), (1.6, 0.6, 1.32))                                   # auget a craies
    for x in (-0.9, -0.6, 0.7):
        a.bx("White", (x - 0.12, 0.35, 1.32), (x + 0.12, 0.5, 1.4))
    a.prism_x("WoodDark", [(-0.75, 6.35), (0.75, 6.35), (0.0, 7.0)], -2.35, 2.35)
    a.prism_x("Snow", [(-0.7, 6.55), (0.7, 6.55), (0.0, 7.15), ], -2.3, 2.3)
    V.lantern(a, (0, 0.0, 7.0), s=0.55)
    cols.add("Board", (-2.2, -0.9, 0), (2.2, 0.6, 7.0))
    markers["Board"] = ((0.0, 0.2, 3.35), (0, 1, 0))
    center_box(a)
    return dict(cols=cols, markers=markers,
                groups_doc=["`_Board_Chalk` : ardoise vierge, face avant = face **Front** de la MeshPart (−Z Roblox) : le jeu y "
                            "pose le plat du jour en SurfaceGui (texte crème façon craie). Repère `Board` au centre de la face."])


# =========================================================================================================
# 8. Chaudron de vin chaud (SER-09) : trepied, braises, louche, guirlande du soir
def build_cauldron(a):
    cols, markers = V.Cols(), {}
    apex = Vector((0, 0, 6.4))
    for k in range(3):
        ang = R(90 + 120 * k)
        foot = Vector((2.1 * math.cos(ang), 2.1 * math.sin(ang), 0))
        a.beam("Iron", tuple(foot), tuple(apex + (foot - apex) * 0.0), 0.16, 0.16)
    a.beam("Iron", (0, 0, 6.4), (0, 0, 3.9), 0.08, 0.08)                                    # chaine
    a.cyl("Iron", 0.42, 0.42, (0, 0, 1.15), r2=0.9, seg=12)                                  # fond
    a.cyl("Iron", 0.9, 1.6, (0, 0, 1.55), r2=1.3, seg=12, caps=False)                        # panse
    a.cyl("Iron", 1.38, 0.14, (0, 0, 3.05), seg=12, caps=False)                              # levre
    a.cyl("Wine", 1.24, 0.05, (0, 0, 3.0), seg=12)
    for s in (-1, 1):                                                                         # anse
        a.beam("Iron", (s * 1.33, 0, 3.1), (s * 0.7, 0, 3.75), 0.08, 0.08)
        a.beam("Iron", (s * 0.7, 0, 3.75), (0, 0, 3.95), 0.08, 0.08)
    a.beam("Timber", (0.3, -0.4, 2.9), (1.25, -1.6, 4.4), 0.12, 0.12)                        # louche
    a.uvsphere("Iron", 0.28, (0.25, -0.33, 2.98), scale=(1, 1, 0.6), seg=8, rings=5)
    # feu : bouches de pierres, buches croisees, braises
    for k in range(7):
        ang = 2 * math.pi * k / 7
        a.ico("Stone", 0.32, (1.25 * math.cos(ang), 1.25 * math.sin(ang), 0.12), scale=(1.1, 0.9, 0.7), sub=1)
    for k in range(3):
        ang = R(30 + 60 * k)
        d = Vector((math.cos(ang), math.sin(ang), 0)) * 1.0
        a.cyl("Bark", 0.17, 2.0, tuple(-d + Vector((0, 0, 0.3))), rot=(0, R(90), ang), seg=6)
    g = a.group
    a.group = "Fire"
    a.ico("Fire", 0.45, (0, 0, 0.35), scale=(1.3, 1.3, 0.55), sub=1)
    a.group = g
    # table d'appoint et tasses
    a.bx("WoodLight", (2.3, -1.6, 2.55), (4.1, -0.2, 2.75), bevel=0.03)
    for x in (2.5, 3.9):
        for y in (-1.4, -0.4):
            a.bx("Timber", (x - 0.1, y - 0.1, 0), (x + 0.1, y + 0.1, 2.55))
    for i, (x, y) in enumerate(((2.8, -1.1), (3.25, -0.6), (3.7, -1.15), (3.0, -0.45))):
        a.cyl("Red" if i % 2 else "White", 0.17, 0.36, (x, y, 2.75), seg=8)
    # guirlande sur deux poteaux (allumee le soir par le code : groupe Garland)
    for s in (-1, 1):
        a.bx("Timber", (s * 3.9 - 0.15, 1.45, 0), (s * 3.9 + 0.15, 1.75, 7.4))
        a.cone("Snow", 0.3, 0.3, (s * 3.9, 1.6, 7.4), seg=6)
    bulbs = V.garland(a, (-3.9, 1.6, 7.1), (3.9, 1.6, 7.1), 9, sag=1.1, group="Garland")
    V.drift(a, (-2.6, -1.8, 0), (1.3, 0.8, 0.35))
    cols.add("Pot", (-1.4, -1.4, 0), (1.4, 1.4, 3.2))
    cols.add("Table", (2.3, -1.6, 0), (4.1, -0.2, 2.75))
    for s in (-1, 1):
        cols.add(f"Post{1 if s < 0 else 2}", (s * 3.9 - 0.15, 1.45, 0), (s * 3.9 + 0.15, 1.75, 7.4))
    markers["Smoke_1"] = ((0, 0, 3.3), (0, 0, 1))
    markers["Fire_1"] = ((0, 0, 0.4), None)
    markers["Garland_1"] = (bulbs[len(bulbs) // 2], None)
    markers["Server"] = ((0.0, -2.6, 0.0), (0, 1, 0))
    center_box(a)
    return dict(cols=cols, markers=markers,
                groups_doc=["`_Fire_Fire` : braises (Neon orange) ; `Fire_1` pour une PointLight et des étincelles, `Smoke_1` "
                            "pour la vapeur au-dessus du vin (`_Wine`).",
                            "`_Garland_Light` : 9 ampoules, allumées le soir par le code (comme les autres guirlandes) ; "
                            "`Garland_1` = ampoule du milieu.",
                            "`Server` : place du serveur, derrière le chaudron, tourné vers l'avant."])


# =========================================================================================================
# 9. Canon a neige, version bois (PIS-06, PIS-12, PIS-SA) : planche 111, palier 2
def build_snow_cannon(a):
    cols, markers = V.Cols(), {}
    D = 4.8                    # dessus du plancher
    # tour : 4 pieds evases, entretoises en X, plancher
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.beam("Timber", (sx * 2.85, sy * 2.85, 0), (sx * 2.15, sy * 2.15, D - 0.3), 0.42, 0.42)
            a.bx("Iron", (sx * 2.85 - 0.35, sy * 2.85 - 0.35, 0), (sx * 2.85 + 0.35, sy * 2.85 + 0.35, 0.15))
    for face in range(4):
        for z0, z1 in ((0.6, D - 0.6),):
            for k in (-1, 1):
                if face < 2:
                    s = 1 if face == 0 else -1
                    p0 = (k * (2.75 - z0 * 0.15), s * (2.75 - z0 * 0.15), z0)
                    p1 = (-k * (2.75 - z1 * 0.15), s * (2.75 - z1 * 0.15), z1)
                else:
                    s = 1 if face == 2 else -1
                    p0 = (s * (2.75 - z0 * 0.15), k * (2.75 - z0 * 0.15), z0)
                    p1 = (s * (2.75 - z1 * 0.15), -k * (2.75 - z1 * 0.15), z1)
                a.beam("WoodLight", p0, p1, 0.22, 0.3)
    a.bx("Timber", (-2.5, -2.5, D - 0.6), (2.5, 2.5, D - 0.3))
    for i in range(7):
        x = -2.4 + 0.8 * i
        a.bx("WoodLight", (x - 0.37, -2.55, D - 0.3), (x + 0.37, 2.55, D), grain=(0, 1, 0))
    a.bx("Snow", (-2.5, 1.2, D), (-0.6, 2.5, D + 0.12), bevel=0.05, smooth=True)
    a.bx("Snow", (1.4, -2.5, D), (2.5, -1.2, D + 0.1), bevel=0.05, smooth=True)
    # echelle (avant gauche)
    for x in (-1.9, -1.1):
        a.beam("Timber", (x, 3.35, 0), (x, 2.6, D), 0.14, 0.14)
    for i in range(6):
        t = (i + 0.7) / 6.5
        a.bx("Timber", (-1.95, 3.35 - 0.75 * t - 0.07, D * t - 0.05), (-1.05, 3.35 - 0.75 * t + 0.07, D * t + 0.05))
    # panneau vierge sur l'entretoise avant droite
    V.sign_board(a, (1.25, 2.72, 2.2), 1.6, 0.85, t=0.14, snow=False)
    # coffret electrique et cable, tuyau d'eau au sol
    a.bx("Steel", (2.2, -1.9, 1.6), (2.75, -0.9, 2.6), bevel=0.04)
    a.bx("Red", (2.74, -1.55, 2.25), (2.8, -1.25, 2.45))
    a.beam("Rubber", (2.5, -1.4, 1.6), (2.5, -1.4, 0.15), 0.12, 0.12)
    pts = [(0.0, 0.0, D - 0.3), (0.4, -0.6, 2.0), (0.6, -1.4, 0.2), (1.4, -2.6, 0.15), (2.6, -3.4, 0.15), (3.6, -3.6, 0.15)]
    for i in range(len(pts) - 1):
        a.beam("Rubber", pts[i], pts[i + 1], 0.3, 0.3)
    # tete orientable : plateau tournant, fourche en A, canon en tonneau cercle de fer, helice
    g = a.group
    a.group = "Head"
    a.cyl("Iron", 0.95, 0.3, (0, 0, D), seg=12)
    P = Vector((0, 0, 7.25))
    for s in (-1, 1):
        for dy in (-0.75, 0.75):
            a.beam("Timber", (s * 1.7, dy, D + 0.3), (s * 1.7, 0, P.z + 0.2), 0.3, 0.3)
        a.cyl("Iron", 0.24, 0.55, (s * 1.35 if s > 0 else -1.9, 0, P.z), rot=(0, R(90), 0), seg=8)
    d = Vector((0, math.cos(R(15)), math.sin(R(15))))
    rot = (R(-75), 0, 0)
    Lb, rb = 4.8, 1.35
    a.cyl("WoodDark", rb, Lb, tuple(P), rot=rot, seg=12, base=False, smooth=True)
    for t in (-1.9, 0.0, 1.9):
        a.cyl("Iron", rb + 0.08, 0.24, tuple(P + d * t), rot=rot, seg=12, base=False, caps=False)
    cf = P + d * (Lb / 2)
    a.cyl("Iron", rb + 0.14, 0.5, tuple(cf + d * 0.15), rot=rot, seg=12, base=False, caps=False)
    a.cyl("Iron", rb - 0.02, 0.04, tuple(cf + d * 0.03), rot=rot, seg=12, base=False)
    a.cyl("Iron", rb - 0.1, 0.05, tuple(P - d * (Lb / 2 + 0.02)), rot=rot, seg=12, base=False)
    a.group = "Fan"
    u, v = Vector((1, 0, 0)), Vector((0, -math.sin(R(15)), math.cos(R(15))))
    hub = cf + d * 0.18
    for k in range(8):
        ang = 2 * math.pi * k / 8
        tip = hub + (u * math.cos(ang) + v * math.sin(ang)) * (rb - 0.12)
        a.beam("Steel", tuple(hub), tuple(tip), 0.34, 0.05)
    a.cone("Steel", 0.32, 0.5, tuple(hub), rot=rot, seg=8)
    a.group = g
    cols.add("Tower", (-2.9, -2.9, 0), (2.9, 2.9, D))
    cols.add("Head", (-1.9, -2.7, D), (1.9, 2.9, 9.4))
    markers["HeadPivot"] = ((0, 0, D), (0, 1, 0))
    markers["Nozzle"] = (tuple(cf + d * 0.8), tuple(d))
    markers["FanAxis"] = (tuple(hub), tuple(d))
    center_box(a)
    return dict(cols=cols, markers=markers,
                groups_doc=["Tête orientable : groupe `Head` (`_Head_WoodDark`, `_Head_Iron`, `_Head_Timber`) à tourner autour de "
                            "l'axe vertical du repère `HeadPivot` (centre du plateau tournant) ; hélice : groupe `Fan` "
                            "(`_Fan_Steel`) à faire tourner autour de l'axe de `FanAxis` (LookVector), et à tourner aussi avec la tête.",
                            "`Nozzle` : sortie du nuage de neige (ParticleEmitter orienté selon son LookVector : vers l'avant, "
                            "15° vers le haut).",
                            "`_Sign_WoodLight` : petit panneau vierge sur l'entretoise avant (texte éventuel en SurfaceGui)."])


# =========================================================================================================
# 10. Table d'orientation (PIS-09) : pilier de pierre, plateau de laiton incline
def build_view_table(a):
    cols, markers = V.Cols(), {}
    a.cyl("Stone", 1.7, 0.45, (0, 0, 0), seg=8, smooth=False)
    a.cyl("Stone", 1.15, 3.1, (0, 0, 0.45), r2=1.0, seg=8, smooth=False)
    tilt = R(-20)
    top = Vector((0, 0, 3.75))
    M = K.mat4(tuple(top), (tilt, 0, 0))
    a.cyl("Concrete", 1.95, 0.3, tuple(M @ Vector((0, 0, -0.3))), rot=(tilt, 0, 0), seg=16, smooth=True)
    a.cyl("Brass", 1.8, 0.1, tuple(M @ Vector((0, 0, 0.0))), rot=(tilt, 0, 0), seg=24, smooth=True)
    for k in range(12):                                                                       # rayons graves
        ang = 2 * math.pi * k / 12
        ln = 1.5 if k % 3 == 0 else 1.1
        p0 = M @ Vector((0.25 * math.cos(ang), 0.25 * math.sin(ang), 0.11))
        p1 = M @ Vector((ln * math.cos(ang), ln * math.sin(ang), 0.11))
        a.beam("Iron", tuple(p0), tuple(p1), 0.06, 0.03)
    for k in range(5):                                                                        # reliefs de sommets
        ang = R(55 + 18 * k)
        c = M @ Vector((1.35 * math.cos(ang), 1.35 * math.sin(ang), 0.1))
        a.cone("Brass", 0.18, 0.28 + 0.06 * (k % 2), tuple(c), rot=(tilt, 0, 0), seg=4)
    a.cone("Iron", 0.2, 0.3, tuple(M @ Vector((0, 0, 0.1))), rot=(tilt, 0, 0), seg=6)        # pointe centrale
    a.cyl("Snow", 1.6, 0.12, (0, 0, 0.45), r2=1.3, seg=8, caps=False)
    V.drift(a, (0.9, -1.2, 0), (1.3, 0.7, 0.4))
    V.drift(a, (-1.1, 0.6, 0), (0.9, 1.1, 0.35))
    cols.add("Table", (-1.7, -1.7, 0), (1.7, 1.7, 4.2))
    markers["Viewer"] = ((0.0, 3.0, 0.0), (0, -1, 0))
    center_box(a)
    return dict(cols=cols, markers=markers,
                groups_doc=["Plateau de laiton (`_Brass`) incliné de 20° vers l'avant (+Y Blender = −Z Roblox) : à poser face à "
                            "la vallée, le visiteur se tient au repère `Viewer`. Rayons gravés et reliefs de sommets, aucun nom "
                            "(les noms éventuels viendront d'une SurfaceGui)."])


# =========================================================================================================
# 11. Levier rouge de l'Heure de pointe (REM-SB), avec gyrophare
def build_rush_lever(a):
    cols, markers = V.Cols(), {}
    a.bx("Concrete", (-0.8, -0.8, 0), (0.8, 0.8, 0.5), bevel=0.05)
    a.bx("Iron", (-0.22, -0.22, 0.5), (0.22, 0.22, 3.1))
    a.bx("Steel", (-0.85, -0.5, 3.0), (0.85, 0.5, 4.9), bevel=0.06)                          # coffret
    a.bx("Iron", (-0.7, 0.5, 3.15), (0.7, 0.56, 4.75))                                       # face avant sombre
    a.bx("Iron", (-0.12, 0.56, 3.3), (0.12, 0.62, 4.6))                                      # guide du levier
    for s in (-1, 1):
        a.cyl("Steel", 0.16, 0.3, (s * 0.35, 0.56, 3.95), rot=(R(-90), 0, 0), seg=8)        # flasques
    a.bx("Snow", (-0.8, -0.45, 4.9), (0.8, 0.45, 5.08), bevel=0.05, smooth=True)
    piv = Vector((0, 0.72, 3.95))
    g = a.group
    a.group = "Lever"
    a.cyl("Steel", 0.13, 0.5, (-0.25, piv.y, piv.z), rot=(0, R(90), 0), seg=8)
    tip = piv + Vector((0, 0.55, 1.45))
    a.beam("Steel", tuple(piv), tuple(tip), 0.14, 0.14)
    a.cyl("Red", 0.2, 0.9, (tip.x - 0.45, tip.y, tip.z), rot=(0, R(90), 0), seg=10)
    a.ico("Red", 0.24, (tip.x - 0.5, tip.y, tip.z), sub=1)
    a.ico("Red", 0.24, (tip.x + 0.5, tip.y, tip.z), sub=1)
    a.group = g
    # gyrophare sur mat
    a.cyl("Iron", 0.08, 1.4, (0.55, -0.2, 4.9), seg=6)
    a.cyl("Iron", 0.36, 0.22, (0.55, -0.2, 6.3), seg=10)
    a.group = "Beacon"
    a.cyl("Orange", 0.3, 0.55, (0.55, -0.2, 6.52), r2=0.26, seg=12)
    a.cone("Orange", 0.26, 0.16, (0.55, -0.2, 7.07), seg=12)
    a.group = g
    cols.add("Post", (-0.85, -0.8, 0), (0.85, 0.8, 5.08))
    markers["LeverPivot"] = (tuple(piv), (1, 0, 0))
    markers["LeverTip"] = (tuple(tip), None)
    markers["Beacon_1"] = ((0.55, -0.2, 6.8), None)
    markers["Prompt"] = ((0.0, 2.3, 0.0), (0, -1, 0))
    center_box(a)
    return dict(cols=cols, markers=markers,
                groups_doc=["Levier : groupe `Lever` (`_Lever_Steel`, `_Lever_Red`), position de repos **relevé** (incliné de 21° "
                            "vers l'avant) ; le tirer = rotation autour de l'axe X du repère `LeverPivot` (LookVector = axe de "
                            "rotation), environ −110° pour l'abaisser.",
                            "Gyrophare : groupe `Beacon` (`_Beacon_Orange`) ; pendant l'Heure de pointe, le code passe la pièce en "
                            "Neon et fait tourner une SpotLight orange posée sur `Beacon_1`.",
                            "`Prompt` : point au sol devant le levier pour l'invite « Tirer le levier » (Carré)."])


# =========================================================================================================
# 12. Gyrophare seul, a poser sur les gares (REM-SB)
def build_beacon(a):
    cols, markers = V.Cols(), {}
    a.bx("Iron", (-0.5, -0.5, 0), (0.5, 0.5, 0.15), bevel=0.03)
    a.cyl("Iron", 0.12, 0.55, (0, 0, 0.15), seg=6)
    a.cyl("Iron", 0.42, 0.22, (0, 0, 0.7), seg=12)
    g = a.group
    a.group = "Beacon"
    a.cyl("Orange", 0.36, 0.62, (0, 0, 0.92), r2=0.31, seg=12)
    a.cone("Orange", 0.31, 0.2, (0, 0, 1.54), seg=12)
    a.group = g
    markers["Beacon_1"] = ((0, 0, 1.25), None)
    center_box(a)
    return dict(cols=cols, markers=markers,
                groups_doc=["À poser sur le toit ou l'auvent de chaque gare (socle de 1 × 1 stud, au sol du modèle). Groupe "
                            "`Beacon` et repère `Beacon_1` comme sur le levier. Aucune collision."])


# =========================================================================================================
# 13. Lampadaire de piste (PIS-SB, ski de nuit) : mat de bois, projecteur
def build_piste_lamp(a):
    cols, markers = V.Cols(), {}
    a.cyl("Concrete", 0.85, 0.6, (0, 0, 0), r2=0.7, seg=8, smooth=False)
    a.cyl("Snow", 0.95, 0.18, (0, 0, 0.0), r2=0.75, seg=8)
    a.bx("Timber", (-0.28, -0.28, 0.6), (0.28, 0.28, 16.6), bevel=0.05)
    for z in (1.4, 15.8):
        a.bx("Iron", (-0.33, -0.33, z), (0.33, 0.33, z + 0.25))
    a.bx("Iron", (-0.36, -0.36, 16.6), (0.36, 0.36, 16.8))
    a.bx("Snow", (-0.34, -0.34, 16.8), (0.34, 0.34, 17.0), bevel=0.06, smooth=True)
    a.beam("Iron", (0, 0.2, 16.2), (0, 2.6, 16.2), 0.16, 0.16)                              # potence
    a.beam("Iron", (0, 0.2, 14.9), (0, 1.8, 16.15), 0.12, 0.12)                             # jambe de force
    c = Vector((0, 2.55, 15.85))
    a.box("Iron", (1.4, 1.1, 0.4), tuple(c), rot=(R(-12), 0, 0), bevel=0.05)
    g = a.group
    a.group = "Lamp"
    a.box("Light", (1.15, 0.85, 0.08), tuple(c + Vector((0, -0.04, -0.23))), rot=(R(-12), 0, 0))
    a.group = g
    a.box("Snow", (1.3, 1.0, 0.14), tuple(c + Vector((0, 0.04, 0.26))), rot=(R(-12), 0, 0), bevel=0.04, smooth=True)
    cols.add("Mast", (-0.35, -0.35, 0), (0.35, 0.35, 16.8))
    markers["Light_1"] = (tuple(c + Vector((0, 0, -0.35))), (0, 0.35, -1))
    center_box(a)
    return dict(cols=cols, markers=markers,
                groups_doc=["Mât de bois de 17 studs, projecteur tourné vers +Y Blender (−Z Roblox) : poser le lampadaire au bord "
                            "de la piste, LookVector vers la piste. `_Lamp_Light` : verre du projecteur, éteint le jour par le "
                            "code (Material SmoothPlastic gris) et allumé à la nocturne (Neon) avec une SpotLight sur `Light_1` "
                            "(dirigée vers le bas et la piste, Range ≈ 40 studs, Angle ≈ 100°). Prévu pour de nombreuses copies."])


# =========================================================================================================
# 14. Cloche du guichet (ACC-SB, avec le car d'Emile) : potence de bois, cloche de bronze, corde
def build_counter_bell(a):
    cols, markers = V.Cols(), {}
    a.bx("Stone", (-0.6, -0.6, 0), (0.6, 0.6, 0.5), bevel=0.05)
    a.bx("Timber", (-0.25, -0.25, 0.5), (0.25, 0.25, 7.6), bevel=0.04)
    a.beam("Timber", (0, -0.25, 7.3), (0, 2.2, 7.3), 0.3, 0.3)                              # potence
    a.beam("Timber", (0, 0.1, 5.9), (0, 1.3, 7.2), 0.2, 0.2)                                # jambe de force
    a.prism_x("WoodDark", [(1.0, 7.45), (2.6, 7.45), (1.8, 8.1)], -0.7, 0.7)                # petit toit
    a.prism_x("Snow", [(1.0, 7.65), (2.6, 7.65), (1.8, 8.25)], -0.66, 0.66)
    bc = Vector((0, 1.8, 6.45))
    g = a.group
    a.group = "Bell"
    a.bx("Iron", (-0.35, bc.y - 0.1, 7.0), (0.35, bc.y + 0.1, 7.15))                         # joug
    a.cyl("Brass", 0.62, 0.95, (0, bc.y, 5.75), r2=0.38, seg=12)
    a.uvsphere("Brass", 0.38, (0, bc.y, 6.7), scale=(1, 1, 0.75), seg=12, rings=6)
    a.cyl("Brass", 0.66, 0.1, (0, bc.y, 5.68), seg=12)
    a.beam("Iron", (0, bc.y, 6.6), (0, bc.y, 5.6), 0.06, 0.06)
    a.ico("Iron", 0.14, (0, bc.y, 5.55), sub=1)
    a.beam("Iron", (0, bc.y + 0.1, 7.05), (0, bc.y + 0.9, 7.05), 0.08, 0.08)                 # bras de tirage
    a.beam("Rope", (0, bc.y + 0.9, 7.05), (0, bc.y + 0.9, 2.6), 0.08, 0.08)                  # corde
    a.ico("Rope", 0.13, (0, bc.y + 0.9, 2.55), sub=1)
    a.group = g
    cols.add("Post", (-0.6, -0.6, 0), (0.6, 0.6, 7.6))
    markers["BellPivot"] = ((0, bc.y, 7.05), (1, 0, 0))
    markers["Ring_1"] = (tuple(bc), None)
    markers["Prompt"] = ((0.0, 3.2, 0.0), (0, -1, 0))
    center_box(a)
    return dict(cols=cols, markers=markers,
                groups_doc=["Cloche : groupe `Bell` (`_Bell_Brass`, `_Bell_Iron`, `_Bell_Rope`) à balancer autour de l'axe X du "
                            "repère `BellPivot` (± 25°) quand on sonne ; `Ring_1` pour le son ; `Prompt` : point au sol devant "
                            "la corde pour l'invite « Sonner » (Carré). À poser à côté du guichet, potence vers la file."])


# =========================================================================================================
SPECS = [
    dict(name="MET_Tree_EmileBus", builder=build_emile_bus, folder="Tree", budget=4500, file="emile_bus"),
    dict(name="MET_Tree_Coach", builder=build_coach, folder="Tree", budget=4000, file="coach"),
    dict(name="MET_Tree_ShuttleBus", builder=build_shuttle, folder="Tree", budget=3500, file="shuttle_bus"),
    dict(name="MET_Tree_Minibus", builder=build_minibus, folder="Tree", budget=2800, file="minibus"),
    dict(name="MET_Tree_RushLever", builder=build_rush_lever, folder="Tree", budget=800, file="rush_lever"),
    dict(name="MET_Tree_Beacon", builder=build_beacon, folder="Tree", budget=300, file="beacon"),
    dict(name="MET_Tree_PisteLamp", builder=build_piste_lamp, folder="Tree", budget=500, file="piste_lamp"),
    dict(name="MET_Tree_CounterBell", builder=build_counter_bell, folder="Tree", budget=900, file="counter_bell"),
    dict(name="MET_Tree_TouristKiosk", builder=build_kiosk, folder="Tree", budget=2000, file="tourist_kiosk"),
    dict(name="MET_Tree_TicketKiosks", builder=build_ticket_kiosks, folder="Tree", budget=800, file="ticket_kiosks"),
    dict(name="MET_Tree_DishBoard", builder=build_dish_board, folder="Tree", budget=600, file="dish_board"),
    dict(name="MET_Tree_MulledCauldron", builder=build_cauldron, folder="Tree", budget=1600, file="mulled_cauldron"),
    dict(name="MET_Tree_SnowCannon", builder=build_snow_cannon, folder="Tree", budget=2000, file="snow_cannon"),
    dict(name="MET_Tree_ViewTable", builder=build_view_table, folder="Tree", budget=900, file="view_table"),
]

ROLE = {
    "MET_Tree_EmileBus": "ACC-SB ★ Le car d'Émile (signature, niv. 40)",
    "MET_Tree_Coach": "ACC-SA ★ Car du week-end (autocar bleu)",
    "MET_Tree_ShuttleBus": "ACC-12 ◆ Navette de la gare (bus jaune)",
    "MET_Tree_Minibus": "ACC-03 ◆ Navette du ski-club (minibus)",
    "MET_Tree_RushLever": "REM-SB ★ Heure de pointe : levier rouge + gyrophare (1 par gare)",
    "MET_Tree_Beacon": "REM-SB ★ gyrophare seul, à poser sur les gares",
    "MET_Tree_PisteLamp": "PIS-SB ★ Ski de nuit : lampadaire de piste (nombreuses copies)",
    "MET_Tree_CounterBell": "ACC-SB ★ la cloche du guichet (appelle le car d'Émile)",
    "MET_Tree_TouristKiosk": "ACC-09 ◆ Office du tourisme (kiosque et drapeau, au parking)",
    "MET_Tree_TicketKiosks": "ACC-10 Bornes de forfaits (2 bornes, à côté du guichet)",
    "MET_Tree_DishBoard": "SER-SA ★ Plat du jour (ardoise devant la buvette)",
    "MET_Tree_MulledCauldron": "SER-09 ◆ Vin chaud maison (chaudron et guirlande)",
    "MET_Tree_SnowCannon": "PIS-06 ◆ / PIS-12 ◆ / PIS-SA ★ canons à neige (version bois, planche 111)",
    "MET_Tree_ViewTable": "PIS-09 ◆ Panorama noté (table d'orientation au sommet)",
}


# =========================================================================================================
# Rendus de controle : une vignette par modele, meme eclairage, silhouette d'avatar (5 studs) pour l'echelle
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
            elif k == "Anchor":
                o.hide_render = True
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    ref = V.person(extra, 0.0, 0.0)
    tiles = []
    for b in built:
        for bb in built:
            for o in bb["objs"]:
                o.hide_render = (bb is not b) or o.name.endswith("_Anchor")
        mn, mx = b["bbox"]
        px = mx.x + 2.5
        for o in ref:
            o.location = (px * V.U, (mn.y + mx.y) / 2 * V.U, 0)
        fmn = (mn.x, mn.y, 0.0)
        fmx = (px + 1.0, mx.y, max(mx.z, 5.0))
        p = V.render_views(root, sc, fmn, fmx, [("v", (0.95, 1.25, 0.55), 50)],
                           os.path.join(mdir, f"lot1_tmp_{b['spec']['file']}"), res=(640, 460), samples=24, zoom=1.12)
        tiles.append(p[0])
    # assemblage 4 colonnes
    imgs = [load_rgba(p) for p in tiles]
    h, w = imgs[0].shape[:2]
    cols_n, gap = 4, 8
    rows_n = (len(imgs) + cols_n - 1) // cols_n
    Wc, Hc = cols_n * w + (cols_n - 1) * gap, rows_n * h + (rows_n - 1) * gap
    canvas = np.ones((Hc, Wc, 4), dtype=np.float32)
    for i, im in enumerate(imgs):
        r_, c_ = divmod(i, cols_n)
        y0 = Hc - (r_ + 1) * h - r_ * gap      # ligne 0 en haut (pixels Blender : origine en bas)
        x0 = c_ * (w + gap)
        canvas[y0:y0 + h, x0:x0 + w] = im
    canvas[..., 3] = 1.0
    out = os.path.join(mdir, "lot1_sheet.png")
    img = bpy.data.images.new("lot1_sheet", Wc, Hc, alpha=False)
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
    return ["assets/models/tree/lot1_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/ARBRE_COMPETENCES_XP.md` §7.1 « Art (lot 1) » et §2.3 bis (arbre v2, DEC-074, signatures "
           "validées DEC-080). Objets visibles du lot 1 (Accueil, Remontées, Services, Pistes). Le Lead pose chaque modèle sur "
           "son emplacement fixe (affiché si la compétence est acquise) ; le Studio Director fait le lien entre ces noms et "
           "les emplacements du Lead.", "",
           "**Conventions communes à tous les modèles** :",
           "- **Pivot = centre de la boîte englobante, au sol** (boîte forcée symétrique par 2 micro-tétraèdres `_Anchor` "
           "invisibles) : `FinishImport` donne exactement l'origine du script, donc les repères ci-dessous sont justes.",
           "- **Façade / avant = −Z Roblox (LookVector du pivot)** = +Y Blender, convention de tout le kit (Art Bible §21). "
           "Pour qu'un objet « regarde » un point : `CFrame.lookAt(position, cible)`. Si un emplacement du Lead attend "
           "l'avant vers +Z, tourner le modèle de 180° autour de Y (`* CFrame.Angles(0, math.pi, 0)`).",
           "- Une MeshPart par matière et par groupe (`<Modèle>_<Groupe>_<Clé>`), couleurs et matières posées par "
           "`tools/blender/apply_palette_studio.luau` puis la finition générée ; aucune MeshPart ne collisionne (Parts "
           "invisibles du dossier `Colliders`).",
           "- Aucun texte, aucun chiffre, aucune marque modélisés (DEC-050) : enseignes, ardoise et plaques sont **vierges**.",
           "- Véhicules : couleurs gardées (DEC-077 ne vise que les bâtiments de palier 1). Bois naturels partout ailleurs, "
           "une seule couleur vive par objet (§20).", "",
           "Statut honnête : **généré + exporté + FBX relu dans Blender**. Rien n'est importé, rien n'est vérifié en jeu."],
    sections=[],
    limits=["Rien n'est importé dans Studio ; pas de capture en qualité haute et basse (à faire à l'import, DEC-025).",
            "Véhicules en peinture unie (pas de texture PBR, comme le petit train) ; roues non séparées (pas de rotation des "
            "roues) ; portes non animées (les skieurs apparaissent au repère `Door_1`).",
            "Le canon à neige suit la planche 111 palier 2 pour les formes (tour de bois, tonneau cerclé, hélice) ; le nuage de "
            "neige est un effet du jeu (ParticleEmitter sur `Nozzle`), pas un maillage.",
            "Textures PBR des pièces `_WoodDark`, `_WoodLight`, `_Stone` : images Poly Haven CC0 déjà envoyées (IDs de "
            "`rental_l1_v2_FICHE.md`), posées par la finition ; aucun nouvel envoi d'image.",
            "Personnages des compétences (saisonnier, pisteur, photographe, mécaniciens, serveur) : hors de ce lot (PNJ "
            "habillés en vêtements du catalogue, DEC-073), comme décidé pour le moniteur."])


MAIN = __name__ == "__main__"   # False quand le module est importe pour ses outils (model_vehicles_station.py)
if MAIN:
  models = V.run_pipeline(root, "model_tree_lot1.py", "lot1", "Arbre de compétences v2, lot 1 (objets visibles)", SPECS,
                          render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="arbre v2 lot 1",
                          category="tree", fiche_prefix="import-arbre", finish_prefix="finish_tree")

  # Fiche reecrite avec le tableau de synthese mesure (nom, role, taille Studio, pivot, triangles, MeshParts)
  rows = ["| Modèle | Compétence | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |", "|---|---|---|---|---|---|"]
  for m in models:
      x, y, z = m["rr"]["size_studio"]
      rows.append(f"| `{m['name']}` | {ROLE[m['name']]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / {m['budget']} | "
                  f"{len(m['rr']['parts'])} | `{m['fbx']}` |")
  total = sum(m["rr"]["triangles"] for m in models)
  rows += ["", f"Total : **{total} triangles** pour {len(models)} modèles. Y = hauteur ; Z = profondeur (avant vers −Z). "
           "Pivot de chacun : centre de la boîte, au sol (y = 0)."]
  d = dict(title="Arbre de compétences v2, lot 1 (objets visibles)", script="model_tree_lot1.py", blend="assets/blender/tree/lot1.blend",
           models=models, renders=["assets/models/tree/lot1_sheet.png"] if DO_RENDER else [], finish="finish_tree_lot1_studio.luau")
  d.update(FICHE)
  d["sections"] = [("Synthèse (mesurée sur les FBX relus)", rows)]
  V.write_fiche(os.path.join(root, "docs", "reports", f"import-arbre-lot1-{V.TODAY}.md"), d)
  print(f"FICHE_SUMMARY total_tris={total} models={len(models)}", flush=True)
