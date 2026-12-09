# model_kit_story.py : OBJETS DE L'HISTOIRE (lot J de l'agent Art permanent, DEC-084, DEC-088 ; U4 « histoire plus presente »).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_kit_story.py -- <racine> [--no-render]
# Produit : assets/blender/kit_story/kit_story.blend, assets/models/kit_story/<piece>.fbx (+ _parts.json),
#   assets/textures/story/*.png (lettre, carte, photo, halo de la Lueur), planches kit_story_sheet.png (objets etiquetes,
#   avatar de 5 studs), kit_story_objets.png (petits objets sur une table), kit_story_vs_planches.png (planches 85, 84 et
#   52 a gauche, rendus sous le meme angle a droite), tools/blender/finish_kit_story_studio.luau,
#   docs/reports/import-kit-story-<date>.md, assets/models/kit_story/kit_summary.json
#
# Commande : lot J de docs/reports/art-inventaire-planches-2026-12-09.md :
#  - planche 85 : enveloppe a cachet, lettre manuscrite, journal en cuir, carte ancienne, photo ancienne, lanterne en laiton ;
#  - planche 84 : vieille cabine verte n° 1 des annees 1960 (prologue : arrivee du joueur ; vestiges) ;
#  - planche 52 : grande poulie tordue et moteur rouille d'origine (le siege casse existe : MET_Lift_ChairSeat_A, P7 ;
#    le moteur revise aussi : MET_Tree_LiftMotor) ;
#  - planche 86 : support de la Lueur au sommet (cairn, mat, lanterne de signal) + image du halo pour une BillboardGui.
# Aucun texte lisible, aucun logo ni marque (DEC-050) : ecriture, carte et photo sont des images dessinees par le script
# (numpy), illisibles, sans nom ; seul le chiffre « 1 » de la cabine est modelise (numero peint, signe universel).
#
# GRILLE (Art Bible §35.1) : pivot au centre, au sol ; l'avant = +Y Blender = -Z Roblox.
import bpy, sys, os, math, json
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

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "kit_story"
PFX = "MET_Story_"
TEXDIR = os.path.join(root, "assets", "textures", "story")
FXDIR = os.path.join(root, "assets", "textures", "fx")

KEYS = {
    "PaperOld": ("E3D3B0", "SmoothPlastic", 0.90, 0.0, False, "papier jauni : enveloppe, revers des feuilles, tranche des pages"),
    "Wax": ("9E1E22", "SmoothPlastic", 0.35, 0.0, False, "cire rouge du cachet"),
    "LetterPaper": ("E8DCC0", "SmoothPlastic", 0.90, 0.0, False, "lettre : recoit l'image MET_Story_Letter.png (UV dediees)"),
    "MapPaper": ("E0CFA6", "SmoothPlastic", 0.90, 0.0, False, "carte : recoit l'image MET_Story_Map.png (UV dediees)"),
    "PhotoPrint": ("D9CCB0", "SmoothPlastic", 0.60, 0.0, False, "photo : recoit l'image MET_Story_Photo.png (UV dediees)"),
    "LeatherTan": ("7A4A2A", "Leather", 0.60, 0.0, False, "cuir fauve du journal"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton : coins du journal, boucle, lanterne, lanterne de signal"),
    "LampGlass": ("F6E7C2", "Glass", 0.10, 0.0, False, "verre de lampe (transparence posee par la finition)"),
    "PaintGreen": ("3C6B4E", "SmoothPlastic", 0.50, 0.0, True, "peinture vert sapin : bas de la vieille cabine"),
}
S.register_keys(KEYS)
TRANSP = {"LampGlass": 0.45, "GlassDark": 0.4}

# =========================================================================================================
# Images (aucun texte lisible)
INK = "3A3226"


def paper_base(w, h, base, seed, edge=0.10, stains=0.10):
    rng = np.random.default_rng(seed)
    X, Y = T.grid(w, h)
    c = T.canvas(w, h, base)
    n1 = T.value_noise(w, h, 6, 6, rng, octaves=4)
    n2 = T.value_noise(w, h, 40, 40, rng, octaves=2)
    T.blend(c, np.clip((n1 - 0.55) * 2.5, 0, 1) * stains * 3, "B89B66")
    T.blend(c, (n2 - 0.5) * 0.5, "A88C5C", 0.4)
    d = np.minimum(np.minimum(X, w - X) / w, np.minimum(Y, h - Y) / h)
    T.blend(c, np.clip(1 - d / edge, 0, 1) ** 2 * 0.6, "9C7A48")
    return c, X, Y, rng


def handwriting(c, X, Y, rng, x0, x1, y_top, y_bot, line_h, ink=INK, width=2.2):
    y = y_top
    while y > y_bot:
        x = x0 + rng.uniform(0, 18)
        end = x1 - rng.uniform(0, 60)
        while x < end:
            wl = rng.uniform(18, 70)
            pts = []
            n = max(int(wl / 3), 4)
            ph = rng.uniform(0, 6)
            for i in range(n + 1):
                t = i / n
                px = x + wl * t
                py = y + math.sin(t * wl / 4.0 + ph) * line_h * 0.18 + rng.normal(0, 0.6) + (line_h * 0.12 if i % 7 == 3 else 0)
                pts.append((px, py))
            T.stroke(c, X, Y, pts, width * rng.uniform(0.8, 1.15), ink, 0.85)
            x += wl + rng.uniform(8, 16)
        y -= line_h


def tex_letter():
    w, h = 512, 704
    c, X, Y, rng = paper_base(w, h, "E8DCC0", 3)
    for fy in (h / 3, 2 * h / 3):          # plis en trois
        T.blend(c, np.clip(1 - np.abs(Y - fy) / 3.0, 0, 1) * 0.35, "9C7A48")
        T.blend(c, np.clip(1 - np.abs(Y - fy - 4) / 3.0, 0, 1) * 0.25, "FFF6E2")
    handwriting(c, X, Y, rng, 70, 330, h - 70, h - 110, 34)          # en-tete court
    handwriting(c, X, Y, rng, 55, w - 45, h - 140, 150, 30)
    T.stroke(c, X, Y, [(320, 95), (340, 108), (352, 92), (368, 104), (385, 96), (420, 100), (450, 90)], 3.0, INK)  # paraphe
    T.stroke(c, X, Y, [(330, 78), (455, 82)], 1.8, INK, 0.8)
    return c


def tex_map():
    w, h = 768, 576
    c, X, Y, rng = paper_base(w, h, "E0CFA6", 7, edge=0.14, stains=0.16)
    brown = "6B4F33"
    for m in (26, 36):                      # double cadre
        T.stroke(c, X, Y, [(m, m), (w - m, m), (w - m, h - m), (m, h - m), (m, m)], 2.2, brown, 0.8)
    T.blend(c, np.clip(1 - np.abs(X - w / 2) / 3.0, 0, 1) * 0.3, "8A6A40")    # plis en croix
    T.blend(c, np.clip(1 - np.abs(Y - h / 2) / 3.0, 0, 1) * 0.3, "8A6A40")
    # montagnes hachurees (haut de la carte)
    peaks = [(120, 330, 70), (200, 380, 95), (300, 350, 80), (390, 420, 110), (500, 390, 90), (600, 430, 105), (680, 360, 70),
             (160, 470, 60), (450, 490, 70), (620, 500, 60), (260, 470, 55)]
    for px, py, s in peaks:
        L = (px - s * 0.9, py - s * 0.85)
        Rr = (px + s * 0.9, py - s * 0.85)
        T.stroke(c, X, Y, [L, (px, py), Rr], 2.4, brown, 0.85)
        for k in range(1, 5):               # hachures du versant a l'ombre
            t = k / 5
            a = (px + (Rr[0] - px) * t, py + (Rr[1] - py) * t)
            T.stroke(c, X, Y, [a, (a[0] - s * 0.18, a[1] - s * 0.22)], 1.4, brown, 0.6)
    # riviere (bas gauche vers le centre) et sapins de la vallee
    river = [(40, 120), (110, 150), (170, 130), (240, 170), (300, 160), (360, 205), (420, 215), (470, 250)]
    T.stroke(c, X, Y, river, 5.0, "6F8FA0", 0.8)
    T.stroke(c, X, Y, river, 2.0, "4E6E80", 0.8)
    for i in range(26):
        tx, ty = rng.uniform(60, 700), rng.uniform(60, 240)
        if abs(ty - (120 + (tx - 40) * 0.28)) < 22:
            continue
        T.stroke(c, X, Y, [(tx - 6, ty - 7), (tx, ty + 9), (tx + 6, ty - 7), (tx - 6, ty - 7)], 1.5, "4F5E3A", 0.8)
    # chemin pointille du bas de la vallee vers le haut du papier
    path = [(330, 60), (350, 110), (330, 160), (380, 220), (420, 280), (470, 330), (520, 360), (560, 420), (600, 470)]
    for (a, b) in zip(path, path[1:]):
        n = int(math.hypot(b[0] - a[0], b[1] - a[1]) / 14)
        for k in range(n):
            if k % 2 == 0:
                t0, t1 = k / n, (k + 0.6) / n
                T.stroke(c, X, Y, [(a[0] + (b[0] - a[0]) * t0, a[1] + (b[1] - a[1]) * t0),
                                   (a[0] + (b[0] - a[0]) * t1, a[1] + (b[1] - a[1]) * t1)], 2.6, "7A2A22", 0.85)
    # flocon a six branches a l'encre bleue, pres du bord (planche 85 ; CHAPITRE_01 §4.5)
    T.snowflake(c, X, Y, 640, 500, 30, 3.0, "2C5C9A", 0.9, rot=math.pi / 6)
    T.ring(c, X, Y, 640, 500, 40, 2.0, "2C5C9A", 0.7)
    return c


def tex_photo():
    w, h = 640, 448
    rng = np.random.default_rng(19)
    X, Y = T.grid(w, h)
    b = 28
    g = np.zeros((h, w), np.float32)        # image en niveaux de gris, puis virage sepia
    v = (Y - b) / (h - 2 * b)
    g[:] = 0.78 + 0.12 * v                  # ciel
    ridge = [(b, 230), (90, 280), (160, 250), (230, 320), (300, 270), (360, 300), (430, 350), (500, 290), (560, 310), (w - b, 260),
             (w - b, b), (b, b)]
    m = T.poly_mask(X, Y, ridge)
    g = g * (1 - m) + m * 0.55
    snow = T.poly_mask(X, Y, [(200, 296), (230, 320), (262, 300), (230, 306)]) + T.poly_mask(
        X, Y, [(395, 325), (430, 350), (468, 322), (430, 330)])
    g = np.maximum(g, np.clip(snow, 0, 1) * 0.9)
    for fx in list(range(40, 170, 22)) + list(range(470, 610, 24)):     # sapins sombres sur les cotes
        hh = rng.uniform(70, 120)
        tri = [(fx - 16, 150), (fx + 16, 150), (fx, 150 + hh)]
        g = g * (1 - T.poly_mask(X, Y, tri)) + T.poly_mask(X, Y, tri) * 0.30
    g[Y < 150] = np.minimum(g[Y < 150], 0.62)          # sol
    # deux hommes : a gauche le vieil homme au manteau (barbe claire), a droite l'homme au chapeau, visage dans l'ombre
    def fig(cx, top, sh, tone):
        body = [(cx - sh * 0.62, b + 2), (cx + sh * 0.62, b + 2), (cx + sh * 0.50, top - sh * 0.55), (cx + sh * 0.30, top - sh * 0.32),
                (cx - sh * 0.30, top - sh * 0.32), (cx - sh * 0.50, top - sh * 0.55)]
        mk = T.poly_mask(X, Y, body)
        return mk * tone, mk
    m1, k1 = fig(255, 330, 110, 0.26)
    g = g * (1 - k1) + m1
    head1 = np.clip((24 - np.hypot(X - 255, Y - 318)) / 1.5, 0, 1)
    g = g * (1 - head1) + head1 * 0.66
    beard = np.clip((20 - np.hypot((X - 255) * 1.1, (Y - 296) * 0.8)) / 1.5, 0, 1)
    g = g * (1 - beard) + beard * 0.86
    m2, k2 = fig(390, 350, 112, 0.18)
    g = g * (1 - k2) + m2
    head2 = np.clip((22 - np.hypot(X - 390, Y - 338)) / 1.5, 0, 1)
    g = g * (1 - head2) + head2 * 0.24                  # visage dans l'ombre
    hat = T.poly_mask(X, Y, [(352, 352), (428, 352), (428, 357), (352, 357)]) + T.poly_mask(
        X, Y, [(368, 356), (412, 356), (408, 384), (372, 384)])
    g = g * (1 - np.clip(hat, 0, 1)) + np.clip(hat, 0, 1) * 0.10
    # grain, rayures, vignette
    g += (rng.random((h, w)).astype(np.float32) - 0.5) * 0.06
    for _ in range(14):
        x0, y0 = rng.uniform(b, w - b), rng.uniform(b, h - b)
        ang = rng.uniform(0, math.pi)
        L = rng.uniform(20, 90)
        tmp = np.zeros((h, w, 3), np.float32)
        T.stroke(tmp, X, Y, [(x0, y0), (x0 + L * math.cos(ang), y0 + L * math.sin(ang))], 1.0, "FFFFFF")
        g = np.maximum(g, tmp[..., 0] * 0.85)
    vig = np.hypot((X - w / 2) / (w / 2), (Y - h / 2) / (h / 2))
    g *= 1 - np.clip(vig - 0.55, 0, 1) * 0.45
    sep_dark, sep_light = T.hexf("2E2218"), T.hexf("E8D9B8")
    img = sep_dark + (sep_light - sep_dark) * np.clip(g, 0, 1)[..., None]
    out = T.canvas(w, h, "EDE6D3")             # bord blanc casse
    inner = (X > b) & (X < w - b) & (Y > b) & (Y < h - b)
    out[inner] = img[inner]
    n = T.value_noise(w, h, 5, 4, rng, octaves=3)
    T.blend(out, np.clip((n - 0.5) * 1.6, 0, 1) * 0.25, "B89B66")
    return out


def tex_halo():
    w = h = 256
    X, Y = T.grid(w, h)
    cx = cy = 128
    r = np.hypot(X - cx, Y - cy) / 128
    core = np.exp(-(r / 0.06) ** 2)
    glow = np.exp(-(r / 0.28) ** 2) * 0.55
    ang = np.arctan2(Y - cy, X - cx)
    rays = (np.abs(np.cos(2 * ang)) ** 60) * np.exp(-(r / 0.75) ** 2) * 0.9
    ringm = np.exp(-((r - 0.62) / 0.025) ** 2) * 0.45
    a = np.clip(core + glow + rays + ringm, 0, 1)
    col = np.zeros((h, w, 3), np.float32)
    blue, white = T.hexf("6FD0FF"), T.hexf("F2FBFF")
    wcore = np.clip(core * 1.4 + rays * 0.4, 0, 1)[..., None]
    col[:] = blue * (1 - wcore) + white * wcore
    return np.concatenate([col, a[..., None]], axis=2)


TEX_SPECS = {
    "LetterPaper": ("MET_Story_Letter.png", tex_letter, "lettre manuscrite (écriture illisible, paraphe)"),
    "MapPaper": ("MET_Story_Map.png", tex_map, "carte ancienne : vallée, rivière, chemin pointillé, montagnes hachurées, flocon bleu"),
    "PhotoPrint": ("MET_Story_Photo.png", tex_photo, "photo sépia : deux hommes devant les montagnes (sans visage détaillé)"),
}
TEX_FILES = {}
for _k, (_fn, _f, _) in TEX_SPECS.items():
    _p = os.path.join(TEXDIR, _fn)
    _w, _h = T.save_png(_f(), _p)
    TEX_FILES[_k] = _p
    print(f"TEX {os.path.relpath(_p, root)} {_w}x{_h}", flush=True)
HALO = os.path.join(FXDIR, "MET_FX_GlowHalo.png")
print(f"TEX {os.path.relpath(HALO, root)} {T.save_png(tex_halo(), HALO)}", flush=True)


def uv_hook(objs):
    for ob in objs:
        if T.key_of(ob) in TEX_SPECS:
            T.uv_planar(ob, (0, 1))


T.add_uv_hook(uv_hook)


# =========================================================================================================
# Outils
def lathe(a, key, prof, seg=16, c=(0.0, 0.0, 0.0), smooth=True):
    """Solide de revolution d'axe Z (profil (r, z) de l'axe a l'axe)."""
    b = a.bm(key)
    rings = []
    for r, z in prof:
        if r < 1e-5:
            rings.append([b.verts.new((c[0], c[1], c[2] + z))])
        else:
            rings.append([b.verts.new((c[0] + r * math.cos(2 * math.pi * j / seg), c[1] + r * math.sin(2 * math.pi * j / seg),
                                       c[2] + z)) for j in range(seg)])
    for A, B in zip(rings, rings[1:]):
        if len(A) == 1 and len(B) == 1:
            continue
        for j in range(seg):
            jn = (j + 1) % seg
            if len(A) == 1:
                b.faces.new((A[0], B[jn], B[j]))
            elif len(B) == 1:
                b.faces.new((A[j], A[jn], B[0]))
            else:
                b.faces.new((A[j], A[jn], B[jn], B[j]))
    return a._piece(b, [v for r in rings for v in r], smooth, 0)


def sheet(a, top_key, back_key, pts_grid, thick=0.004):
    """Feuille a deux faces : grille de points (lignes x colonnes) ; face du dessus `top_key`, revers `back_key`."""
    for key, dz, up in ((top_key, 0.0, True), (back_key, -thick, False)):
        b = a.bm(key)
        a.keep_normals.add(key if not a.group else f"{a.group}_{key}")
        vs = [[b.verts.new((x, y, z + dz)) for x, y, z in row] for row in pts_grid]
        for i in range(len(vs) - 1):
            for j in range(len(vs[0]) - 1):
                q = (vs[i][j], vs[i][j + 1], vs[i + 1][j + 1], vs[i + 1][j])
                b.faces.new(q if up else tuple(reversed(q)))


def fan(a, top_key, back_key, outline, zfn, thick=0.004):
    """Feuille dechiree : eventail depuis le centre vers un contour (studs) ; z = zfn(x, y)."""
    for key, dz, up in ((top_key, 0.0, True), (back_key, -thick, False)):
        b = a.bm(key)
        a.keep_normals.add(key if not a.group else f"{a.group}_{key}")
        c = b.verts.new((0.0, 0.0, zfn(0.0, 0.0) + dz))
        ring_ = [b.verts.new((x, y, zfn(x, y) + dz)) for x, y in outline]
        n = len(ring_)
        for i in range(n):
            f = (c, ring_[i], ring_[(i + 1) % n])
            b.faces.new(f if up else tuple(reversed(f)))


def gear(a, key, center, r_in, r_out, teeth, thick, axis="Y", hub=None):
    """Roue dentee (prisme a dents trapezoidales) ; axis = axe de rotation (Y ou X)."""
    prof = []
    for i in range(teeth):
        a0 = 2 * math.pi * i / teeth
        da = 2 * math.pi / teeth
        for f, r in ((0.0, r_in), (0.18, r_out), (0.50, r_out), (0.68, r_in)):
            ang = a0 + f * da
            prof.append((r * math.cos(ang), r * math.sin(ang)))
    rot = (0, 0, 0) if axis == "Y" else (0, 0, R(90))
    a.prism(key, prof, thick, center, rot=rot)
    if hub:
        hr, hl, hk = hub
        q = (Vector((0, 1, 0)) if axis == "Y" else Vector((1, 0, 0))).to_track_quat("Z", "Y").to_euler()
        d = Vector((0, 1, 0)) if axis == "Y" else Vector((1, 0, 0))
        a.cyl(hk, hr, hl, tuple(Vector(center) - d * hl / 2), rot=tuple(q), seg=12)


def digit_one(a, key, c, h, face, depth=0.04, stroke=0.16):
    """Chiffre « 1 » peint en leger relief. face : '+Y', '+X', '-X' (plan du chiffre), c = centre."""
    cx, cy, cz = c
    w = h * 0.12 * (stroke / 0.16)
    lines = [((0.05, -0.5), (0.05, 0.5)), ((0.05, 0.5), (-0.22, 0.30)), ((-0.22, -0.5), (0.30, -0.5))]
    for (u0, v0), (u1, v1) in lines:
        du, dv = (u1 - u0) * h, (v1 - v0) * h
        L = math.hypot(du, dv) + w
        um, vm = (u0 + u1) / 2 * h, (v0 + v1) / 2 * h
        if face == "+Y":       # lecteur face a -Y : sa droite = -X
            a.box(key, (L, depth, w), (cx - um, cy + depth / 2, cz + vm), rot=(0, math.atan2(-dv, -du), 0))
        elif face == "+X":     # lecteur face a -X : sa droite = +Y
            a.box(key, (depth, L, w), (cx + depth / 2, cy + um, cz + vm), rot=(math.atan2(dv, du), 0, 0))
        else:                  # -X : sa droite = -Y
            a.box(key, (depth, L, w), (cx - depth / 2, cy - um, cz + vm), rot=(math.atan2(dv, -du), 0, 0))


def cols(*boxes):
    c = V.Cols()
    for i, (mn, mx) in enumerate(boxes):
        c.add(f"Body_{i + 1}" if len(boxes) > 1 else "Body", mn, mx)
    return c


# =========================================================================================================
# Planche 85 : petits objets (echelle « objet a ramasser » : x 2 environ du reel, lisible pres de l'avatar de 5 studs)
def b_envelope(a):
    W, H = 1.50, 1.00
    a.box("PaperOld", (W, H, 0.03), (0, 0, 0.015), bevel=0.006)
    z = 0.03
    flaps = [[(-W / 2, -H / 2), (-0.02, 0.02), (-W / 2, H / 2)], [(W / 2, -H / 2), (W / 2, H / 2), (0.02, 0.02)],
             [(-W / 2, -H / 2), (W / 2, -H / 2), (0.0, 0.06)]]
    for i, poly in enumerate(flaps):
        a.prism("PaperOld", [(x, y) for x, y in poly], 0.006, (0, 0, z + 0.003 + i * 0.004), rot=(R(-90), 0, 0))
    top = [(-W / 2, H / 2), (W / 2, H / 2), (0.0, -0.10)]          # rabat du haut, par-dessus
    a.prism("PaperOld", top, 0.006, (0, 0, z + 0.018), rot=(R(-90), 0, 0))
    # cachet de cire : galette irreguliere, empreinte (montagne) en relief
    zc = z + 0.021
    prof = []
    rng = np.random.default_rng(4)
    for i in range(14):
        ang = 2 * math.pi * i / 14
        r = 0.15 * (1 + 0.10 * math.sin(3 * ang) + rng.uniform(-0.05, 0.05))
        prof.append((r * math.cos(ang), r * math.sin(ang) - 0.10))
    a.prism("Wax", prof, 0.03, (0, 0, zc + 0.015), rot=(R(-90), 0, 0))
    a.cyl("Wax", 0.105, 0.025, (0, -0.10, zc + 0.03), seg=14)
    a.prism("Wax", [(-0.07, -0.15), (0.07, -0.15), (0.015, -0.05), (0.0, -0.065), (-0.025, -0.035)], 0.02,
            (0, 0, zc + 0.065), rot=(R(-90), 0, 0))
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"Seal": ((0, -0.10, zc + 0.07), (0, 0, 1))},
                groups_doc=["Enveloppe vue de dos (rabats croisés), cachet de cire rouge à empreinte de montagne (sans lettre). "
                            "Texte « Pour la station — É. » : SurfaceGui facultative (ui-ux), jamais modélisé."])


# Prisme de a.prism : profil (x, z) extrude sur Y ; rot X -90 -> profil dans le plan XY, epaisseur selon Z. Verifie :
# a.prism(key, [(x, y)...], d, (0, 0, zc), rot=(R(-90), 0, 0)) donne une plaque horizontale centree en zc.

def b_letter(a):
    W, H = 1.30, 1.75
    ys = [-H / 2, -H / 6, H / 6, H / 2]
    zs = [0.05, 0.012, 0.04, 0.012]          # plis en trois mal remis a plat
    xs = [-W / 2, 0.0, W / 2]
    grid_ = [[(x, y, z + (0.018 if (abs(x) > 0.6 and y > 0.8) else 0.0)) for x in xs] for y, z in zip(ys, zs)]
    sheet(a, "LetterPaper", "PaperOld", grid_)
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"Text": ((0, 0, 0.05), (0, 0, 1))},
                groups_doc=["Lettre pliée en trois (3 plis légers), recto = image `MET_Story_Letter.png` (écriture illisible), "
                            "verso jauni. Le texte de la lettre reste dans l'interface (ui-ux)."])


def b_journal(a):
    W, H, Tk = 1.30, 1.75, 0.44
    a.box("LeatherTan", (W, H, 0.055), (0.0, 0.0, 0.0275), bevel=0.02)                 # plat inferieur
    a.box("LeatherTan", (W, H, 0.055), (0.0, 0.0, Tk - 0.0275), bevel=0.02)            # plat superieur
    a.cyl("LeatherTan", Tk / 2, H, (-W / 2 + 0.04, -H / 2, Tk / 2), rot=(R(-90), 0, 0), seg=12, scale=(0.55, 1, 1))  # dos
    a.box("PaperOld", (W - 0.10, H - 0.10, Tk - 0.11), (0.03, 0.0, Tk / 2))           # bloc des pages
    rng = np.random.default_rng(9)
    for i in range(4):                                                                     # feuilles qui depassent
        z = 0.10 + i * 0.07
        a.box("PaperOld", (0.5, rng.uniform(0.9, 1.4), 0.012), (W / 2 - 0.2 + rng.uniform(0.02, 0.06), rng.uniform(-0.15, 0.15), z),
              rot=(0, 0, R(rng.uniform(-4, 4))))
    for sx, sy in ((1, 1), (1, -1)):                                                       # coins de laiton
        for z in (Tk + 0.004, -0.004):
            cx, cy = sx * (W / 2 - 0.10), sy * (H / 2 - 0.10)
            prof = [(sx * W / 2 + sx * 0.01, sy * H / 2 + sy * 0.01), (sx * (W / 2 - 0.24), sy * H / 2 + sy * 0.01),
                    (sx * W / 2 + sx * 0.01, sy * (H / 2 - 0.24))]
            if z > 0:
                a.prism("Brass", prof, 0.012, (0, 0, z), rot=(R(-90), 0, 0))
    # sangle et boucle
    xs = W / 2 - 0.30
    a.bx("LeatherTan", (xs - 0.11, -H / 2 - 0.01, Tk), (xs + 0.11, H / 2 + 0.01, Tk + 0.02))
    a.bx("LeatherTan", (W / 2 - 0.02, -0.11, 0.02), (W / 2 + 0.03, 0.11, Tk + 0.02))
    a.bx("LeatherTan", (xs, -0.11, Tk + 0.005), (W / 2 + 0.02, 0.11, Tk + 0.025))
    a.bx("Brass", (xs - 0.15, -0.15, Tk + 0.02), (xs + 0.15, 0.15, Tk + 0.05))
    a.bx("LeatherTan", (xs - 0.09, -0.09, Tk + 0.045), (xs + 0.09, 0.09, Tk + 0.055))
    # signet
    a.beam("FabricCream", (0.1, -H / 2 + 0.05, Tk - 0.06), (0.16, -H / 2 - 0.25, 0.004), 0.06, 0.008)
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"Cover": ((0, 0, Tk + 0.06), (0, 0, 1))},
                groups_doc=["Journal de cuir fauve fermé : dos arrondi, coins de laiton, sangle à boucle, feuillets qui dépassent, "
                            "signet de tissu crème."])


def b_map(a):
    W, H = 2.40, 1.80
    rng = np.random.default_rng(12)
    out = []
    n = 52
    for i in range(n):                       # contour dechire (rectangle bruite), sens trigonometrique
        t = i / n
        per = 2 * (W + H)
        s = t * per
        if s < W:
            x, y = -W / 2 + s, -H / 2
        elif s < W + H:
            x, y = W / 2, -H / 2 + (s - W)
        elif s < 2 * W + H:
            x, y = W / 2 - (s - W - H), H / 2
        else:
            x, y = -W / 2, H / 2 - (s - 2 * W - H)
        j = rng.uniform(0.0, 0.07)
        x -= math.copysign(j, x) if abs(abs(x) - W / 2) < 1e-6 else 0
        y -= math.copysign(j, y) if abs(abs(y) - H / 2) < 1e-6 else 0
        out.append((x, y))
    out[13] = (out[13][0] - 0.12, out[13][1] - 0.10)           # morceau arrache au bord droit
    zfn = lambda x, y: 0.012 + 0.05 * (abs(x) / (W / 2)) ** 2 + 0.02 * (abs(y) / (H / 2)) ** 3
    fan(a, "MapPaper", "PaperOld", out, zfn)
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"Snowflake": ((0.27 * W, 0.37 * H, 0.06), (0, 0, 1))},
                groups_doc=["Carte d'Émile, bords déchirés, légèrement relevée sur les côtés ; image `MET_Story_Map.png` (sans "
                            "texte) : vallée, rivière, chemin pointillé qui monte, montagnes hachurées, **flocon à six branches "
                            "à l'encre bleue** près du bord (repère `Snowflake`)."])


def b_photo(a):
    W, H = 1.50, 1.05
    xs = [-W / 2, 0.0, W / 2]
    ys = [-H / 2, 0.0, H / 2]
    grid_ = [[(x, y, 0.010 + (0.09 if (x > 0.5 and y > 0.4) else 0.0) + (0.02 if x < -0.5 and y < -0.4 else 0.0)) for x in xs]
             for y in ys]
    sheet(a, "PhotoPrint", "PaperOld", grid_, thick=0.008)
    S.center_box(a)
    return dict(cols=V.Cols(), markers={}, groups_doc=["Photo ancienne à bord blanc, un coin corné ; image `MET_Story_Photo.png` "
                                                       "(sépia, deux silhouettes devant les montagnes, visages non détaillés)."])


def b_lantern(a):
    s = 1.0
    lathe(a, "Brass", [(0, 0), (0.34, 0), (0.36, 0.03), (0.36, 0.16), (0.30, 0.24), (0.20, 0.28), (0.18, 0.33), (0, 0.33)])
    lathe(a, "LampGlass", [(0, 0.33), (0.17, 0.33), (0.25, 0.45), (0.28, 0.58), (0.25, 0.72), (0.17, 0.84), (0, 0.84)])
    a.cyl("Brass", 0.06, 0.08, (0, 0, 0.33), seg=8)
    g = a.group
    a.group = "Flame"
    lathe(a, "Light", [(0, 0.41), (0.045, 0.44), (0.055, 0.49), (0.03, 0.55), (0, 0.60)], seg=8)
    a.group = g
    for k in range(4):                                                 # gardes
        ang = math.pi / 4 + k * math.pi / 2
        prof = [(0.21, 0.34), (0.30, 0.46), (0.32, 0.58), (0.29, 0.72), (0.21, 0.84)]
        pts = [(r * math.cos(ang), r * math.sin(ang), z) for r, z in prof]
        for p0, p1 in zip(pts, pts[1:]):
            a.beam("Brass", p0, p1, 0.025, 0.025)
    lathe(a, "Brass", [(0, 0.84), (0.23, 0.84), (0.25, 0.88), (0.23, 0.95), (0.15, 1.02), (0.10, 1.08), (0.10, 1.14), (0.13, 1.16),
                       (0, 1.18)])
    for sx in (-1, 1):                                                 # tubes lateraux
        pts = [(sx * 0.33, 0, 0.18), (sx * 0.33, 0, 0.86), (sx * 0.17, 0, 1.02)]
        for p0, p1 in zip(pts, pts[1:]):
            S.rod(a, "Brass", p0, p1, 0.035, seg=6)
    arc = [(0.33 * math.cos(t), 0, 1.0 + 0.45 * math.sin(t)) for t in [i * math.pi / 8 for i in range(9)]]
    for p0, p1 in zip(arc, arc[1:]):
        S.rod(a, "Brass", p0, p1, 0.02, seg=6)
    S.rod(a, "Brass", (0, 0.20, 0.27), (0, 0.32, 0.27), 0.04, seg=8)  # molette de la meche
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"Light": ((0, 0, 0.50), None), "Handle": ((0, 0, 1.45), None)},
                transp={"LampGlass": TRANSP["LampGlass"]},
                groups_doc=["Lanterne-tempête de laiton (planche 85) : réservoir, verre bombé (`LampGlass`, transparence 0,45), "
                            "4 gardes, tubes latéraux, chapeau à évents, anse. Flamme = groupe `Flame` (Neon) ; PointLight "
                            "chaude au repère `Light` posée par le code, `Handle` pour la tenir."])


# =========================================================================================================
# Planche 84 : vieille cabine n° 1 (annees 1960)
def rr_ring(hx, hy, r, z, nc=4):
    pts = []
    centers = [(hx - r, hy - r), (-(hx - r), hy - r), (-(hx - r), -(hy - r)), (hx - r, -(hy - r))]
    for k, (cx, cy) in enumerate(centers):
        for i in range(nc + 1):
            t = R(90 * k + 90 * i / nc)
            pts.append((cx + r * math.cos(t), cy + r * math.sin(t), z))
    return pts


def loft(b, rings):
    vs = [[b.verts.new(p) for p in ring_] for ring_ in rings]
    for A, B in zip(vs, vs[1:]):
        n = len(A)
        for i in range(n):
            j = (i + 1) % n
            b.faces.new((A[i], A[j], B[j], B[i]))
    return vs


def shell_band(a, key, hx, hy, r, z0, z1, t, nc=4, out=0.0):
    """Anneau plein (bandeau) entre z0 et z1, epaisseur t vers l'interieur ; out = debord vers l'exterieur."""
    b = a.bm(key)
    o = loft(b, [rr_ring(hx + out, hy + out, r + out, z0, nc), rr_ring(hx + out, hy + out, r + out, z1, nc)])
    i = loft(b, [rr_ring(hx - t, hy - t, max(r - t, 0.05), z1, nc), rr_ring(hx - t, hy - t, max(r - t, 0.05), z0, nc)])
    n = len(o[0])
    for k in range(n):
        j = (k + 1) % n
        b.faces.new((o[1][k], o[1][j], i[0][j], i[0][k]))
        b.faces.new((i[1][k], i[1][j], o[0][j], o[0][k]))
    a._piece(b, [v for r_ in o + i for v in r_], False, 0)


CAB = dict(hx=4.20, hy=5.40, r=1.65)


def perim(s, hx, hy, r):
    """Point et tangente (sens trigonometrique) a l'abscisse s du contour arrondi, depart (hx, hy - r)."""
    arc = r * math.pi / 2
    fx, sy = 2 * (hx - r), 2 * (hy - r)
    segs = [("arc", (hx - r, hy - r), 0), ("line", (hx - r, hy), (-1, 0), fx), ("arc", (-(hx - r), hy - r), 90),
            ("line", (-hx, hy - r), (0, -1), sy), ("arc", (-(hx - r), -(hy - r)), 180), ("line", (-(hx - r), -hy), (1, 0), fx),
            ("arc", (hx - r, -(hy - r)), 270), ("line", (hx, -(hy - r)), (0, 1), sy)]
    total = 4 * arc + 2 * fx + 2 * sy
    s %= total
    for sg in segs:
        L = arc if sg[0] == "arc" else sg[3]
        if s <= L + 1e-9:
            if sg[0] == "arc":
                t = R(sg[2]) + s / r
                c = sg[1]
                return Vector((c[0] + r * math.cos(t), c[1] + r * math.sin(t))), Vector((-math.sin(t), math.cos(t)))
            p0, d = sg[1], sg[2]
            return Vector((p0[0] + d[0] * s, p0[1] + d[1] * s)), Vector(d)
        s -= L
    return Vector((hx, hy - r)), Vector((0, 1))


def perim_marks(hx, hy, r):
    arc = r * math.pi / 2
    fx, sy = 2 * (hx - r), 2 * (hy - r)
    s0 = 0.0
    marks = []
    for L, inner in ((arc, 0), (fx, 2), (arc, 0), (sy, 3), (arc, 0), (fx, 2), (arc, 0), (sy, 3)):
        marks.append(s0)
        for k in range(1, inner + 1):
            marks.append(s0 + L * k / (inner + 1))
        s0 += L
    return marks, s0


def b_cabin(a):
    hx, hy, r = CAB["hx"], CAB["hy"], CAB["r"]
    b = a.bm("PaintGreen")
    outer = [rr_ring(3.50, 4.70, 1.30, 0.0), rr_ring(3.95, 5.15, 1.55, 0.40), rr_ring(4.15, 5.35, 1.62, 0.90),
             rr_ring(hx, hy, r, 3.60)]
    o = loft(b, outer)
    t = 0.15
    i = loft(b, [rr_ring(hx - t, hy - t, r - t, 3.60), rr_ring(hx - t - 0.05, hy - t - 0.05, r - t - 0.05, 0.55)])
    n = len(o[0])
    for k in range(n):
        j = (k + 1) % n
        b.faces.new((o[-1][k], o[-1][j], i[0][j], i[0][k]))
    b.faces.new(list(reversed(o[0])))          # dessous
    b.faces.new(i[-1])                          # plancher
    a._piece(b, [v for r_ in o + i for v in r_], False, 0)
    # liseres d'acier (frottement bas, ceinture sous les vitres)
    shell_band(a, "Steel", 4.15, 5.35, 1.62, 0.90, 1.05, 0.06, out=0.05)
    shell_band(a, "Steel", hx, hy, r, 3.48, 3.62, 0.06, out=0.06)
    # partie haute creme : appui, linteau, montants
    shell_band(a, "Cream", hx, hy, r, 3.62, 3.86, 0.14)
    shell_band(a, "Cream", hx, hy, r, 5.86, 6.30, 0.14)
    marks, total = perim_marks(hx, hy, r)
    for s in marks:
        p, tg = perim(s, hx, hy, r)
        yaw = math.atan2(tg.y, tg.x)
        a.box("Cream", (0.34, 0.16, 2.02), (p.x - tg.y * (-0.0), p.y, 4.86), rot=(0, 0, yaw))
    # vitres (groupe Glass : cachees pour l'etat « vestiges »)
    g = a.group
    a.group = "Glass"
    ms = marks + [total]
    for s0, s1 in zip(ms, ms[1:]):
        a0, a1 = s0 + 0.17, s1 - 0.17
        nseg = max(1, int(round((a1 - a0) / 0.7)))
        for k in range(nseg):
            pa, ta = perim(a0 + (a1 - a0) * k / nseg, hx, hy, r)
            pb, tb = perim(a0 + (a1 - a0) * (k + 1) / nseg, hx, hy, r)
            pa3 = Vector((pa.x, pa.y, 3.86))
            pb3 = Vector((pb.x, pb.y, 3.86))
            mid = (pa3 + pb3) / 2
            inward = -Vector((ta.y + tb.y, -(ta.x + tb.x), 0)).normalized() * 0.06
            d = pb3 - pa3
            yaw = math.atan2(d.y, d.x)
            a.box("GlassDark", (d.length + 0.02, 0.04, 2.0), (mid.x + inward.x, mid.y + inward.y, 4.86), rot=(0, 0, yaw))
    a.group = g
    # toit bombe creme
    b2 = a.bm("Cream")
    roof = [rr_ring(hx + 0.06, hy + 0.06, r + 0.06, 6.30), rr_ring(hx + 0.06, hy + 0.06, r + 0.06, 6.45),
            rr_ring(3.95, 5.15, 1.60, 6.90), rr_ring(3.30, 4.50, 1.40, 7.25), rr_ring(2.40, 3.60, 1.00, 7.42)]
    rv = loft(b2, roof)
    b2.faces.new(list(reversed(rv[0])))
    b2.faces.new(rv[-1])
    a._piece(b2, [v for r_ in rv for v in r_], True, 0)
    # banquettes de bois le long des grands cotes
    for sx in (-1, 1):
        a.bx("WoodLight", (sx * 3.85 - (0.9 if sx > 0 else 0), -3.6, 1.80), (sx * 3.85 + (0.9 if sx < 0 else 0), 3.6, 1.95))
        a.bx("WoodLight", (sx * 3.92 - 0.06, -3.6, 2.10), (sx * 3.92 + 0.06, 3.6, 3.30))
        a.bx("Timber", (sx * 3.4 - 0.08, -3.4, 0.55), (sx * 3.4 + 0.08, 3.4, 1.80))
    # porte (cote +X) : joints, poignee, charnieres
    for y in (-1.25, 1.25):
        a.bx("Steel", (hx - 0.005, y - 0.03, 1.05), (hx + 0.03, y + 0.03, 5.86))
    a.bx("Steel", (hx, -1.0, 2.85), (hx + 0.04, -0.82, 3.25))
    a.beam("Steel", (hx + 0.08, -0.92, 3.10), (hx + 0.08, -0.45, 3.05), 0.07, 0.07)
    for z in (1.6, 3.0, 4.6):
        a.bx("Iron", (hx, 1.18, z), (hx + 0.05, 1.42, z + 0.22))
    # joints rivetes du bas vert (cotes)
    for sx in (-1, 1):
        for y in (-3.4, 3.4):
            a.bx("Steel", (sx * hx - 0.02, y - 0.025, 1.05), (sx * hx + 0.02, y + 0.025, 3.48))
    # chiffre « 1 » peint (creme) : avant et deux cotes
    digit_one(a, "Cream", (0.0, hy + 0.005, 2.20), 1.5, "+Y")
    digit_one(a, "Cream", (hx + 0.005, 2.55, 2.20), 1.3, "+X")
    digit_one(a, "Cream", (-hx - 0.005, -2.55, 2.20), 1.3, "-X")
    # suspente : berceau sur le toit, bras en A, chariot a deux galets
    for y in (-2.6, 2.6):
        a.beam("Steel", (-2.7, y, 7.45), (2.7, y, 7.45), 0.26, 0.26)
        for sx in (-1, 1):
            a.beam("Steel", (sx * 2.6, y, 7.45), (sx * 2.9, y, 6.85), 0.2, 0.2)
    a.beam("Steel", (0, -2.9, 7.70), (0, 2.9, 7.70), 0.36, 0.30)
    top = 12.3
    for sy in (-1, 1):
        a.beam("Steel", (0, sy * 2.5, 7.75), (0.42, sy * 0.45, top), 0.34, 0.34)
    for z, half in ((9.2, 1.85), (11.1, 0.95)):
        a.beam("Steel", (0.15, -half, z), (0.15, half, z), 0.26, 0.24)
    a.bx("Steel", (0.30, -1.95, 12.15), (0.52, 1.95, 13.45))           # flasque exterieur du chariot
    a.bx("Steel", (-0.52, -1.95, 12.55), (-0.30, 1.95, 13.45))         # flasque interieur
    for y in (-1.3, 1.3):
        a.cyl("Iron", 0.55, 0.28, (-0.14, y, 13.0), rot=(0, R(90), 0), seg=16)
        a.cyl("Steel", 0.12, 1.2, (-0.6, y, 13.0), rot=(0, R(90), 0), seg=8)
    a.bx("Iron", (-0.55, -0.35, 12.15), (0.55, 0.35, 12.4))            # pince du cable tracteur
    S.center_box(a)
    markers = {"TrackCable": ((0.0, 0.0, 12.45), (0, 1, 0)), "HaulCable": ((0.0, 0.0, 12.1), (0, 1, 0)),
               "Door": ((hx + 0.6, 0.0, 0.55), (1, 0, 0)), "Seat_L": ((-3.4, 0.0, 1.95), None), "Seat_R": ((3.4, 0.0, 1.95), None)}
    return dict(cols=cols(((-hx, -hy, 0.0), (hx, hy, 0.55)), ((-hx, -hy, 6.3), (hx, hy, 7.42))), markers=markers,
                transp={"GlassDark": TRANSP["GlassDark"]},
                groups_doc=["Cabine de téléphérique 4 à 6 places : bas vert sapin bombé (`PaintGreen`), haut crème à montants, "
                            "18 fenêtres dont 4 d'angle (groupe `Glass`, `GlassDark` transparence 0,4 : **cacher le groupe pour "
                            "l'état « vestiges »**), toit crème bombé, liserés d'acier, porte sur le côté +X (−Z Roblox = avant), "
                            "chiffre « 1 » crème en relief (avant et côtés), 2 banquettes de bois.",
                            "Suspente : berceau sur le toit, bras en A, chariot à 2 galets ; le câble porteur n'est pas modélisé : "
                            "repère `TrackCable` (dessous des galets, regard = sens du câble, axe Z Roblox) et `HaulCable` (pince "
                            "du câble tracteur). Repères `Door` (sol devant la porte), `Seat_L`, `Seat_R`.",
                            "Collisions : plancher et toit seulement (la cabine n'est pas un lieu où l'on marche librement)."])


# =========================================================================================================
# Planche 52 : poulie tordue et moteur rouille
def b_pulley(a):
    Rr = 2.45
    zc = Rr - 0.15
    prof = [(-0.18 + 2.20, -0.28), (2.55 - 0.1, -0.28), (2.55 - 0.1, -0.18), (2.30, -0.10), (2.30, 0.10), (2.45, 0.18), (2.45, 0.28),
            (2.02, 0.28)]
    b = a.bm("Rust")
    rings = []
    N = 30
    gap = (R(200), R(222))
    angs = [2 * math.pi * k / N for k in range(N + 1)]
    angs = [t for t in angs if not (gap[0] < t < gap[1])]
    angs = sorted(set(angs + [gap[0], gap[1]]))
    for t in angs:
        bend = 0.0
        if R(30) < t < R(110):
            bend = math.sin((t - R(30)) / R(80) * math.pi) * 0.55        # partie tordue hors du plan
        rad_k = 1.0 + (0.06 * math.sin((t - R(30)) / R(80) * math.pi) if R(30) < t < R(110) else 0.0)
        ring_ = []
        for rr, yy in prof:
            rr2 = rr * rad_k
            ring_.append(b.verts.new((rr2 * math.cos(t), yy + bend, zc + rr2 * math.sin(t))))
        rings.append((t, ring_))
    for (ta, A), (tb, B) in zip(rings, rings[1:]):
        if abs(ta - gap[0]) < 1e-9 and abs(tb - gap[1]) < 1e-9:
            continue
        for i in range(len(A)):
            j = (i + 1) % len(A)
            b.faces.new((A[i], A[j], B[j], B[i]))
    for t, ring_ in rings:
        if abs(t - gap[0]) < 1e-9 or abs(t - gap[1]) < 1e-9:
            b.faces.new(ring_)
    a._piece(b, [v for _, r_ in rings for v in r_], False, 0)
    q = Vector((0, 1, 0)).to_track_quat("Z", "Y").to_euler()
    a.cyl("Iron", 0.48, 0.70, (0, -0.35, zc), rot=tuple(q), seg=14)
    a.cyl("Rust", 0.20, 1.30, (0, -0.65, zc), rot=tuple(q), seg=10)
    for k in range(6):
        t = R(30 + 60 * k)
        p0 = Vector((0.45 * math.cos(t), 0.0, zc + 0.45 * math.sin(t)))
        p1 = Vector((2.04 * math.cos(t), 0.0, zc + 2.04 * math.sin(t)))
        if k == 1:                         # rayon plie (suit la jante tordue)
            mid = (p0 + p1) / 2 + Vector((0, 0.32, 0))
            p1.y += 0.5
            a.beam("Rust", tuple(p0), tuple(mid), 0.20, 0.16)
            a.beam("Rust", tuple(mid), tuple(p1), 0.20, 0.16)
        elif k == 3:                       # rayon casse
            a.beam("Rust", tuple(p0), tuple(p0 + (p1 - p0) * 0.55), 0.20, 0.16)
        else:
            a.beam("Rust", tuple(p0), tuple(p1), 0.20, 0.16)
    a.beam("Rust", (-2.3, 0.9, 0.06), (-1.5, 1.2, 0.10), 0.18, 0.14)      # morceau du rayon tombe dans la neige
    V.drift(a, (0.0, 0.0, 0.0), (2.4, 1.1, 0.55), key="Snow", sub=2)
    S.center_box(a)
    return dict(cols=cols(((-2.5, -0.5, 0.0), (2.5, 0.5, 4.8))), markers={"Fix": ((0, -0.4, zc), (0, -1, 0))},
                groups_doc=["Grande poulie du vieux télésiège (planche 52) : jante à gorge rouillée, tordue sur un quart, "
                            "morceau manquant, rayon plié, rayon cassé (le bout est tombé dans la neige), moyeu et axe ; "
                            "à moitié prise dans une congère."])


def b_motor(a):
    q = Vector((1, 0, 0)).to_track_quat("Z", "Y").to_euler()
    zc = 1.05
    a.cyl("Rust", 0.88, 2.10, (-1.25, 0, zc), rot=tuple(q), seg=16)                     # carcasse
    for k in range(7):                                                                    # ailettes
        a.cyl("Iron", 0.96, 0.08, (-1.10 + k * 0.30, 0, zc), rot=tuple(q), seg=16)
    a.cyl("Iron", 0.55, 0.22, (-1.47, 0, zc), rot=tuple(q), seg=16, r2=0.80)            # flasque arriere
    a.cyl("Iron", 0.20, 0.53, (-2.0, 0, zc), rot=tuple(q), seg=10)
    a.bx("Iron", (-0.75, -0.35, zc + 0.80), (-0.05, 0.35, zc + 1.20))                    # boite a bornes
    for x in (-0.95, 0.45):                                                               # pattes
        a.bx("Iron", (x - 0.22, -0.85, 0.0), (x + 0.22, 0.85, 0.30))
    a.bx("Rust", (0.85, -0.80, 0.05), (1.65, 0.80, 1.95))                                # carter du reducteur
    a.cyl("Steel", 0.14, 1.2, (0.80, 0, zc), rot=tuple(q), seg=10)                       # arbre
    gear(a, "Rust", (1.80, 0.0, 1.10), 0.88, 1.02, 22, 0.18, axis="X", hub=(0.25, 0.32, "Iron"))
    gear(a, "Rust", (2.05, 0.95, 0.48), 0.36, 0.46, 11, 0.16, axis="X")
    gear(a, "Rust", (2.05, -0.9, 1.78), 0.30, 0.38, 10, 0.16, axis="X")
    gear(a, "Rust", (-2.0, 0.0, zc), 0.50, 0.60, 14, 0.16, axis="X", hub=(0.16, 0.24, "Iron"))
    V.drift(a, (0.2, 0.3, 0.0), (2.6, 1.6, 0.45), key="Snow", sub=2)
    V.drift(a, (-1.9, -0.6, 0.0), (0.9, 0.8, 0.35), key="SnowShade", sub=1)
    S.center_box(a)
    return dict(cols=cols(((-2.1, -0.95, 0.0), (2.1, 0.95, 2.1))), markers={"Fix": ((0.0, -1.0, 1.2), (0, -1, 0))},
                groups_doc=["Moteur d'origine de la gare (planche 52, « avant réparation ») : carcasse rouillée à ailettes, "
                            "boîte à bornes, pattes, réducteur à 4 roues dentées, pris dans la neige. Le moteur révisé existe "
                            "(`MET_Tree_LiftMotor`)."])


# =========================================================================================================
# Planche 86 : support de la Lueur
def b_beacon(a):
    rng = np.random.default_rng(21)
    stones = [((0, 0, 0.35), (1.6, 1.4, 0.75)), ((0.3, -0.2, 1.0), (1.2, 1.1, 0.6)), ((-0.2, 0.2, 1.55), (0.9, 0.85, 0.5)),
              ((1.2, 0.6, 0.25), (0.7, 0.6, 0.4)), ((-1.1, -0.5, 0.25), (0.8, 0.7, 0.45))]
    for c, s in stones:
        a.ico("Stone", 1.0, c, scale=s, rot=(0, 0, R(rng.uniform(0, 90))), sub=1, smooth=False)
    S.rod(a, "Iron", (0, 0, 1.6), (0, 0, 5.2), 0.12, seg=8)
    for k in range(3):                                                     # haubans
        t = R(30 + 120 * k)
        S.rod(a, "Iron", (0, 0, 3.6), (1.5 * math.cos(t), 1.5 * math.sin(t), 0.4), 0.035, seg=6)
    lathe(a, "Brass", [(0, 5.15), (0.42, 5.15), (0.45, 5.25), (0, 5.25)], seg=12)
    g = a.group
    a.group = "Lens"
    a.cyl("Glow", 0.30, 0.55, (0, 0, 5.27), seg=12)
    a.group = g
    for k in range(4):
        t = R(45 + 90 * k)
        a.beam("Iron", (0.36 * math.cos(t), 0.36 * math.sin(t), 5.25), (0.36 * math.cos(t), 0.36 * math.sin(t), 5.85), 0.06, 0.06)
    lathe(a, "Iron", [(0, 5.82), (0.48, 5.82), (0.18, 6.18), (0.08, 6.25), (0, 6.32)], seg=12)
    lathe(a, "Snow", [(0, 6.0), (0.44, 5.92), (0.20, 6.22), (0.06, 6.36), (0, 6.38)], seg=12)
    V.drift(a, (0.3, 0.2, 1.35), (0.8, 0.7, 0.28), key="Snow", sub=1)
    V.drift(a, (0.0, 0.0, 0.0), (2.2, 1.9, 0.35), key="Snow", sub=2)
    S.center_box(a)
    return dict(cols=cols(((-1.3, -1.1, 0.0), (1.3, 1.1, 1.6))),
                markers={"Light": ((0, 0, 5.55), None), "Halo": ((0, 0, 5.55), None)},
                groups_doc=["Support de la Lueur (planche 86, vue de loin : lumière seule) : cairn de pierres, mât de fer haubané, "
                            "lanterne de signal à lentille (`Lens`, clé `Glow` Neon #6FD0FF), chapeau enneigé.",
                            "Effet : BillboardGui au repère `Halo` avec l'image `assets/textures/fx/MET_FX_GlowHalo.png` (256 × 256, "
                            "transparente : cœur blanc, 4 rayons, halo et anneau bleus) + PointLight bleue au repère `Light` ; "
                            "pulsation lente (≤ 1 par seconde, NARRATIVE_BIBLE §10 sécurité photosensible), effet **local** "
                            "par joueur. Avant le chapitre 8 : aucun objet bleu lumineux visible de près (CHAPITRES_02_07 §5) : "
                            "le support reste au sommet, hors d'atteinte, ou la lentille passe en `GlassDark` par le code."])


# =========================================================================================================
SPECS = []
ROLE = {}


def add(short, fn, budget, role):
    def builder(a, fn=fn):
        info = fn(a) or {}
        if info.get("cols") is None:
            info["cols"] = V.Cols()
        return info
    SPECS.append(dict(name=PFX + short, builder=builder, folder="Story", budget=budget, file=short.lower(), short=short))
    ROLE[short] = role


add("Envelope", b_envelope, 400, "enveloppe à cachet de cire (planche 85 ; trouvailles d'Émile)")
add("Letter", b_letter, 200, "lettre manuscrite pliée (planche 85 ; lettre d'Émile)")
add("Journal", b_journal, 700, "journal en cuir à sangle (planche 85)")
add("Map", b_map, 300, "carte ancienne déchirée (planche 85 ; morceaux de carte)")
add("Photo", b_photo, 100, "photo ancienne (planche 85)")
add("LanternBrass", b_lantern, 1200, "lanterne-tempête en laiton (planche 85 ; lanterne de Marcel)")
add("OldCabin_1", b_cabin, 6000, "vieille cabine n° 1 des années 1960 (planche 84 ; prologue, vestiges)")
add("Pulley_Bent", b_pulley, 1400, "grande poulie tordue du vieux télésiège (planche 52)")
add("Motor_Rusty", b_motor, 2600, "moteur rouillé d'origine de la gare (planche 52)")
add("GlowBeacon", b_beacon, 1500, "support de la Lueur au sommet (planche 86) + image du halo")


# =========================================================================================================
# Rendus
def tex_preview(objs):
    mats = {k: T.image_mat(f"M_{k}_img", p, rough=0.85) for k, p in TEX_FILES.items()}
    for o in objs:
        k = T.key_of(o)
        if k in mats:
            o.data.materials[0] = mats[k]
        elif k == "LampGlass":
            o.data.materials[0] = V.simple_mat("M_LampGlass_prev", "F6E7C2", 0.05, alpha=0.35)
        elif k == "GlassDark":
            o.data.materials[0] = V.simple_mat("M_GlassDark_prev", "2B3A4F", 0.05, alpha=0.55)
        elif k == "Light":
            o.data.materials[0] = V.simple_mat("M_Flame_prev", "FFB65C", 0.3, emit=4.0)
        elif k == "Glow":
            o.data.materials[0] = V.simple_mat("M_Glow_prev", "6FD0FF", 0.3, emit=3.0)


def place(objs, coll, loc, rz=0.0, s=1.0):
    out = []
    M = Matrix.Translation(Vector(loc) * U) @ Matrix.Rotation(R(rz), 4, "Z") @ Matrix.Scale(s, 4)
    for o in objs:
        if o.name.endswith("_Anchor"):
            continue
        c = o.copy()
        coll.objects.link(c)
        c.matrix_world = M @ o.matrix_world
        c.hide_render = False
        out.append(c)
    return out


def hide_all(built):
    for b in built:
        for o in b["objs"]:
            o.hide_render = True


def compose_table(sc, built, out):
    by = {b["spec"]["short"]: b["objs"] for b in built}
    hide_all(built)
    coll = bpy.data.collections.new("ComposeTable")
    sc.collection.children.link(coll)
    cp = []
    tb = V.ghost_box(coll, "Table", (-4.6, -2.4, 0), (4.6, 2.4, 0.3), V.make_pbr(root, "WoodLight"))
    cp.append(tb)
    z = 0.3
    cp += place(by["Envelope"], coll, (-3.3, 1.0, z), 8)
    cp += place(by["Letter"], coll, (-1.2, 1.0, z), -6)
    cp += place(by["Journal"], coll, (1.0, 1.0, z), 10)
    cp += place(by["LanternBrass"], coll, (3.4, 1.2, z), 0)
    cp += place(by["Map"], coll, (-2.4, -1.2, z), -4)
    cp += place(by["Photo"], coll, (1.2, -1.2, z), 7)
    S.render_view(sc, (-4.6, -2.4, 0.3), (4.6, 2.4, 1.8), out, res=(1800, 1000), samples=48, direction=(0.0, -0.9, 1.0), lens=45,
                  zoom=1.25)
    for c in cp:
        bpy.data.objects.remove(c)


# vignettes des planches (x, y depuis le BAS, largeur, hauteur) en pixels
P84 = os.path.join(root, "assets", "references", "objets", "84_vieille-cabine-1960.jpg")
P85 = os.path.join(root, "assets", "references", "objets", "85_objets-histoire.jpg")
P52 = os.path.join(root, "assets", "references", "objets", "52_telesiege-emile-3-morceaux.jpg")
CROPS = [
    ("OldCabin_1", P84, (22, 564, 828, 740), (0.0, 1.0, 0.08), 28),        # FACE
    ("OldCabin_1", P84, (873, 564, 828, 740), (1.0, 0.0, 0.05), 32),       # COTE (porte)
    ("OldCabin_1", P84, (1722, 564, 830, 740), (1.0, 0.9, 0.18), 32),      # 3/4
    ("Envelope", P85, (52, 701, 796, 561), (0.0, -0.5, 1.0), 50),
    ("Letter", P85, (890, 701, 798, 561), (0.0, -0.5, 1.0), 50),
    ("Journal", P85, (1728, 701, 796, 561), (0.6, -0.6, 1.0), 50),
    ("Map", P85, (52, 71, 796, 560), (0.0, -0.6, 1.0), 50),
    ("Photo", P85, (890, 71, 798, 560), (0.0, -0.5, 1.0), 50),
    ("LanternBrass", P85, (1728, 71, 796, 560), (0.2, 1.0, 0.25), 50),
    ("Pulley_Bent", P52, (2130, 413, 352, 217), (0.15, -1.0, 0.25), 40),
    ("Motor_Rusty", P52, (1722, 413, 368, 217), (0.6, -1.0, 0.45), 40),
]


def crop_px(path, box):
    px = S.load_rgba(path)
    x, y, w, h = box
    return px[y:y + h, x:x + w]


def resize_h(px, h2):
    h, w = px.shape[:2]
    w2 = max(1, int(round(w * h2 / h)))
    ys = (np.arange(h2) * h / h2).astype(int)
    xs = (np.arange(w2) * w / w2).astype(int)
    return px[ys][:, xs]


def compose_compare(sc, built, out):
    by = {b["spec"]["short"]: b for b in built}
    rows = []
    tmp = os.path.join(os.path.dirname(out), "cmp_tmp.png")
    H = 300
    for short, ref, box, direction, lens in CROPS:
        b = by[short]
        hide_all(built)
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor") or ("_Glass_" in o.name and False)
        mn, mx = V.bbox_studs([o for o in b["objs"] if not o.name.endswith("_Anchor")])
        w, h = box[2], box[3]
        z_ = 0.8 if short == "OldCabin_1" else 1.0
        S.render_view(sc, tuple(mn), tuple(mx), tmp, res=(int(w * H / h), H), samples=32, direction=direction, lens=lens, zoom=z_)
        r_ = S.load_rgba(tmp)
        c_ = resize_h(crop_px(ref, box), H)
        rows.append((c_, r_))
    gap = 8
    pair_w = max(c.shape[1] + r.shape[1] + gap for c, r in rows)
    ncol = 2
    nrow = (len(rows) + ncol - 1) // ncol
    Wc = ncol * pair_w + (ncol - 1) * 24
    Hc = nrow * H + (nrow - 1) * gap
    canvas = np.ones((Hc, Wc, 4), np.float32)
    for i, (c_, r_) in enumerate(rows):
        rr_, cc_ = divmod(i, ncol)
        y0 = Hc - (rr_ + 1) * H - rr_ * gap
        x0 = cc_ * (pair_w + 24)
        canvas[y0:y0 + H, x0:x0 + c_.shape[1]] = c_
        canvas[y0:y0 + H, x0 + c_.shape[1] + gap:x0 + c_.shape[1] + gap + r_.shape[1]] = r_
    canvas[..., 3] = 1.0
    img = bpy.data.images.new("cmp", Wc, Hc, alpha=False)
    img.colorspace_settings.name = "Non-Color"
    img.pixels[:] = canvas.ravel()
    img.filepath_raw = out
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    try:
        os.remove(tmp)
    except OSError:
        pass
    return Wc, Hc


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
        tex_preview(b["objs"])
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "st_tmp", ref, res=(560, 430), samples=24)
    W_, H_ = S.save_grid(t, 4, os.path.join(mdir, "kit_story_sheet.png"))
    print(f"SHEET kit_story_sheet.png {W_}x{H_} ({len(t)} objets)", flush=True)
    for o in ref:
        o.hide_render = True
    compose_table(sc, built, os.path.join(mdir, "kit_story_objets.png"))
    print("SHEET kit_story_objets.png 1800x1000", flush=True)
    W_, H_ = compose_compare(sc, built, os.path.join(mdir, "kit_story_vs_planches.png"))
    print(f"SHEET kit_story_vs_planches.png {W_}x{H_}", flush=True)
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/kit_story_sheet.png", f"assets/models/{CAT}/kit_story_objets.png",
            f"assets/models/{CAT}/kit_story_vs_planches.png"]


INTRO = ["Commande : agent Art permanent (DEC-088), lot J de `docs/reports/art-inventaire-planches-2026-12-09.md` (U4, histoire "
         "plus présente).",
         "", "Planches suivies (`assets/references/objets/`) : **85** (enveloppe, lettre, journal en cuir, carte, photo, lanterne en "
         "laiton), **84** (vieille cabine n° 1 des années 1960), **52** (poulie tordue, moteur rouillé ; le siège cassé existe : "
         "`MET_Lift_ChairSeat_A`, lot P7), **86** (Lueur bleue au sommet : support + image du halo). Les noms et logos des "
         "planches (« ALPIKA », plaque « Télésiège Émile ») ne sont pas repris (DEC-050).",
         "", "Échelle : la cabine, la poulie, le moteur et la balise sont à l'échelle de l'avatar ; les petits objets de la planche 85 "
         "sont à **≈ 2 fois** leur taille réelle (objets à ramasser, lisibles près d'un avatar de 5 studs) ; la lanterne est à "
         "taille de main (1,45 stud de haut avec l'anse). `Model:ScaleTo()` suffit pour un gros plan.",
         "", "Images dessinées par le script (numpy, aucune ressource extérieure, aucun texte lisible) : "
         + ", ".join(f"`assets/textures/story/{fn}` ({d})" for fn, _, d in TEX_SPECS.values())
         + ", `assets/textures/fx/MET_FX_GlowHalo.png` (halo de la Lueur, 256 × 256 transparent). **À envoyer** une fois chacune "
         "(type Image) ; les pièces `_LetterPaper`, `_MapPaper`, `_PhotoPrint` ont des **UV dédiées** (image entière sur la "
         "feuille) : poser l'ID en `SurfaceAppearance.ColorMap` (ou `MeshPart.TextureID`)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "4 images à envoyer (lettre, carte, photo, halo) : sans image, les feuilles gardent leur couleur de papier.",
          "Photo : silhouettes simples en sépia (aucun visage détaillé, l'homme au chapeau a le visage dans l'ombre comme sur la "
          "planche) ; un vrai portrait d'Émile demanderait une image faite à la main par le créateur ou un artiste.",
          "Cabine : rivets, rouille et salissures de la planche non modélisés (couleurs unies) ; câble non modélisé (repères).",
          "Lueur : effet (BillboardGui, PointLight, pulsation) à coder par le Lead ; l'objet n'est qu'un support.",
          "Ressources gratuites (DEC-083) : aucune ressource déjà téléchargée ne suit ces planches ; Poly Haven propose des "
          "lanternes CC0, mais pas la lanterne-tempête de la planche : tout est modélisé."]


def sections(models):
    rows = ["| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |", "|---|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        short = m["name"].replace(PFX, "")
        rows.append(f"| `{m['name']}` | {ROLE[short]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / {m['budget']} | "
                    f"{len(m['rr']['parts'])} | `{m['fbx']}` |")
    tp = [m["rr"]["triangles"] for m in models]
    rows += ["", f"**{len(models)} objets** : {sum(tp)} triangles en tout, de {min(tp)} à {max(tp)} par objet."]
    use = ["- **Trouvailles d'Émile** (CHAPITRE_01 §4.4) : `Envelope` posée à l'endroit du texte de lieu (quai de la gare, "
           "derrière le guichet…) ; ouverture = interface (ui-ux).",
           "- **Lettre d'Émile** (prologue, bannière) : `Letter` ; **morceaux de carte** : `Map` (une seule carte ; un morceau = "
           "même modèle réduit ou recadré par l'interface).",
           "- **Marcel** : `LanternBrass` en main (repère `Handle`) dans les scènes du soir ; **journal** et **photo** : objets du "
           "musée et des fins de chapitre (souvenirs).",
           "- **Prologue** : `OldCabin_1` glisse le long du câble (repère `TrackCable`) jusqu'à la gare historique ; **vestiges** : "
           "même cabine, groupe `Glass` caché, posée à l'arrivée.",
           "- **Vieux télésiège** (chapitres 2 et 3) : `Pulley_Bent` et `Motor_Rusty` aux emplacements des morceaux à réparer, "
           "à côté de `MET_Lift_ChairSeat_A` ; une fois réparés : `MET_Tree_LiftMotor`.",
           "- **Lueur** : `GlowBeacon` au sommet du massif (`MET_Map.Massif.Summit`) ; halo et lumière par le code."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Où les poser", use)]


models = V.run_pipeline(root, "model_kit_story.py", CAT, "Objets de l'histoire (lot J)", SPECS, render_fn=render, do_render=DO_RENDER,
                        fiche=dict(intro=[], sections=[], limits=[]), finish_title="objets de l'histoire (lot J)", category=CAT,
                        fiche_prefix="import", finish_prefix="finish")
json.dump({m["name"]: dict(tris=m["rr"]["triangles"], parts=len(m["rr"]["parts"]), size=m["rr"]["size_studio"],
                           kb=m["fbx_kb"], role=ROLE[m["name"].replace(PFX, "")]) for m in models},
          open(os.path.join(root, "assets", "models", CAT, "kit_summary.json"), "w", encoding="utf-8"), indent=1, ensure_ascii=False)
print(f"KIT_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
d = dict(title="Objets de l'histoire (lot J)", script="model_kit_story.py", blend=f"assets/blender/{CAT}/{CAT}.blend",
         models=models, renders=([f"assets/models/{CAT}/kit_story_sheet.png", f"assets/models/{CAT}/kit_story_objets.png",
                                  f"assets/models/{CAT}/kit_story_vs_planches.png"] if DO_RENDER else []),
         finish=f"finish_{CAT}_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-kit-story-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
