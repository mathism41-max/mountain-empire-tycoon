# render_menus_v2_images.py : images de matiere des menus v2 (DEC-113, docs/ui/MENUS_V2.md §5.1).
# Proprietaire : art-blender-artist. Python 3 + numpy seulement (ni Blender ni PIL : PNG ecrits avec zlib).
# Usage : py -3 -I -X utf8 tools/blender/render_menus_v2_images.py [<racine>]
#
# Tout est dessine ici (champs de distance, bruits de valeur, flous par boites) : aucune image externe, aucun texte,
# aucune marque. Couleurs = jetons de src/client/UI/CarnetTheme.luau (Paper, Leather, Brass, Plank, Enamel...).
# Sorties (assets/ui/menus-v2/) :
#   MET_UI_Carnet_Cover.png      512 x 512   cuir surpique (9-slice)            -> Quetes, Carte, Cadeaux (A)
#   MET_UI_Carnet_PageLeft.png   512 x 512   page de gauche, pliure a droite    -> A
#   MET_UI_Carnet_PageRight.png  512 x 512   page de droite, pliure a gauche    -> A
#   MET_UI_Carnet_Lines.png      256 x 48    lignes du carnet (Tile)            -> A
#   MET_UI_Carnet_Margin.png      16 x 64    double marge rouge (Tile)          -> A
#   MET_UI_Carnet_Stitch.png      32 x 12    point de couture (Tile)            -> A (bord du cuir)
#   MET_UI_Wood_Planks.png       512 x 512   planches (Tile, raccord parfait)   -> Ma station, Construire, Parametres (B)
#   MET_UI_Wood_Frame.png        512 x 512   cadre de bois visse (9-slice, centre vide) -> B
#   MET_UI_Paper_Atlas.png      1024 x 512   petits objets de papier et traits (A et B)
#   MET_UI_Wood_Atlas.png       1024 x 512   plaque emaillee, fleche, voyants, ardoise, etiquette, bouton de laiton (B)
#   menus_v2_images.json         decoupes des atlas (ImageRectOffset / ImageRectSize) et SliceCenter de chaque image
#   _planche_menus_v2.png        planche de controle (maquettes B et A recomposees avec les images, atlas)
import json
import math
import os
import struct
import sys
import zlib

import numpy as np

ROOT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.getcwd())
OUT = os.path.join(ROOT, "assets", "ui", "menus-v2")
os.makedirs(OUT, exist_ok=True)


# ------------------------------------------------------------------------------------------------ outils
def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float32)


T = {k: hexc(v) for k, v in dict(
    Paper="F2E4C4", PaperLight="FAF1DC", PaperShade="E2CDA0", PaperEdge="C9AE7C",
    Leather="6E4326", LeatherLight="8C5833", LeatherDark="45281A", Stitch="EBD7A8",
    Brass="B8924A", BrassLight="E6CC80", BrassDark="7C5C26", Ink="2F2216", InkBrown="3B2416",
    Gold="E8B840", GoldDeep="C08A22", Selection="FFD27A", RedInk="A3322A",
    Plank="6E4526", PlankAlt="754A29", PlankLight="8B5B35", PlankGap="3A2312", Frame="3E2614",
    Enamel="F6EEDC", EnamelShade="E6D8B8", EnamelEdge="3B2A1C", Screw="BFB8A8", ScrewDark="6F675A",
    Slate="2C302F", Chalk="E9E6DC", Kraft="D6B485", KraftDark="A9844F", Oak="A87A4A", OakDark="6E4A2A",
    LineBlue="9DB4C8", MarginRed="D9837E", Wax="A8402F", Ice="CFE3F0", Pin="C23A2E").items()}


def canvas(h, w):
    return np.zeros((h, w, 4), dtype=np.float32)


def grid(h, w):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    return xx + 0.5, yy + 0.5


def paint(dst, rgb, a):
    """Peint rgb (3 ou HxWx3) avec l'opacite a (HxW) par-dessus dst (alpha droit)."""
    a = np.clip(a, 0, 1).astype(np.float32)
    rgb = np.broadcast_to(np.asarray(rgb, dtype=np.float32), dst[..., :3].shape)
    da = dst[..., 3]
    oa = a + da * (1 - a)
    num = rgb * a[..., None] + dst[..., :3] * (da * (1 - a))[..., None]
    dst[..., :3] = np.where(oa[..., None] > 1e-6, num / np.maximum(oa, 1e-6)[..., None], dst[..., :3])
    dst[..., 3] = oa


def shade(dst, factor, mask=None):
    """Multiplie la couleur (garde l'alpha) : factor scalaire ou HxW."""
    f = np.asarray(factor, dtype=np.float32)
    if f.ndim == 2:
        f = f[..., None]
    if mask is not None:
        f = 1 + (f - 1) * np.asarray(mask, dtype=np.float32)[..., None] if f.ndim == 3 else 1 + (f - 1) * mask[..., None]
    dst[..., :3] = np.clip(dst[..., :3] * f, 0, 1)


def cov(d, aa=1.0):
    return np.clip(0.5 - d / aa, 0, 1)


def sd_rrect(xx, yy, x0, y0, x1, y1, r):
    cx, cy, hx, hy = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2
    qx, qy = np.abs(xx - cx) - (hx - r), np.abs(yy - cy) - (hy - r)
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r


def sd_circle(xx, yy, cx, cy, r):
    return np.hypot(xx - cx, yy - cy) - r


def seg_dist(xx, yy, a, b):
    ax, ay = a
    bx, by = b
    vx, vy = bx - ax, by - ay
    t = np.clip(((xx - ax) * vx + (yy - ay) * vy) / max(vx * vx + vy * vy, 1e-9), 0, 1)
    return np.hypot(xx - (ax + vx * t), yy - (ay + vy * t))


def poly_dist(xx, yy, pts, closed=False):
    d = np.full(xx.shape, 1e9, dtype=np.float32)
    n = len(pts)
    for i in range(n if closed else n - 1):
        d = np.minimum(d, seg_dist(xx, yy, pts[i], pts[(i + 1) % n]))
    return d


def sd_poly(xx, yy, pts):
    """Champ signe d'un polygone ferme (negatif dedans, pair-impair)."""
    d = poly_dist(xx, yy, pts, closed=True)
    inside = np.zeros(xx.shape, dtype=bool)
    n = len(pts)
    for i in range(n):
        (x1, y1), (x2, y2) = pts[i], pts[(i + 1) % n]
        cond = (y1 > yy) != (y2 > yy)
        xint = (x2 - x1) * (yy - y1) / ((y2 - y1) if y2 != y1 else 1e-9) + x1
        inside ^= cond & (xx < xint)
    return np.where(inside, -d, d)


def arc_pts(cx, cy, r, a0, a1, n=24):
    return [(cx + r * math.cos(a0 + (a1 - a0) * i / n), cy + r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]


def vnoise(h, w, cy, cx, seed, tile=True):
    rng = np.random.default_rng(seed)
    gh, gw = int(math.ceil(h / cy)), int(math.ceil(w / cx))
    g = rng.random((gh + 1, gw + 1)).astype(np.float32)
    if tile:
        g[gh, :] = g[0, :]
        g[:, gw] = g[:, 0]
    y = (np.arange(h, dtype=np.float32) + 0.5) / cy
    x = (np.arange(w, dtype=np.float32) + 0.5) / cx
    y0, x0 = np.floor(y).astype(int), np.floor(x).astype(int)
    fy, fx = y - y0, x - x0
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    y0 %= gh
    x0 %= gw
    a = g[y0][:, x0]
    b = g[y0][:, x0 + 1]
    c = g[y0 + 1][:, x0]
    d = g[y0 + 1][:, x0 + 1]
    top = a + (b - a) * fx[None, :]
    bot = c + (d - c) * fx[None, :]
    return top + (bot - top) * fy[:, None]


def fbm(h, w, cy, cx, octaves, seed, tile=True):
    out = np.zeros((h, w), dtype=np.float32)
    amp, tot = 1.0, 0.0
    for i in range(octaves):
        sy, sx = max(1.0, cy / 2 ** i), max(1.0, cx / 2 ** i)
        out += amp * vnoise(h, w, sy, sx, seed + 17 * i, tile)
        tot += amp
        amp *= 0.5
    return out / tot


def box_blur(a, r, axis):
    if r < 1:
        return a
    r = int(r)
    pad = [(0, 0)] * a.ndim
    pad[axis] = (r + 1, r)
    p = np.pad(a, pad, mode="edge")
    c = np.cumsum(p, axis=axis, dtype=np.float64)
    n = a.shape[axis]
    hi = np.take(c, np.arange(2 * r + 1, 2 * r + 1 + n), axis=axis)
    lo = np.take(c, np.arange(0, n), axis=axis)
    return ((hi - lo) / (2 * r + 1)).astype(np.float32)


def blur(a, r):
    for _ in range(3):
        a = box_blur(box_blur(a, r, 0), r, 1)
    return a


def shift(a, dx, dy):
    out = np.zeros_like(a)
    h, w = a.shape[:2]
    ys, yd = (slice(0, h - dy), slice(dy, h)) if dy >= 0 else (slice(-dy, h), slice(0, h + dy))
    xs, xd = (slice(0, w - dx), slice(dx, w)) if dx >= 0 else (slice(-dx, w), slice(0, w + dx))
    out[yd, xd] = a[ys, xs]
    return out


def drop_shadow(img, dx=0, dy=4, r=4, opacity=0.35, color="2A1A0C"):
    """Ombre portee sous l'objet (dans l'image) : renvoie une nouvelle image."""
    sh = blur(shift(img[..., 3], dx, dy), r) * opacity
    out = canvas(*img.shape[:2])
    paint(out, T.get(color, None) if color in T else hexc(color), sh)
    paint(out, img[..., :3], img[..., 3])
    return out


def lerp(a, b, t):
    t = np.asarray(t, dtype=np.float32)
    return a + (b - a) * (t[..., None] if t.ndim else t)


def save_png(path, img):
    a = (np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)
    h, w = a.shape[:2]
    raw = b"".join(b"\x00" + a[y].tobytes() for y in range(h))

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    data = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))
    with open(path, "wb") as f:
        f.write(data)
    return len(data)


def stroke(img, pts, width, rgb, alpha=1.0, closed=False, grain=None):
    h, w = img.shape[:2]
    xx, yy = grid(h, w)
    d = poly_dist(xx, yy, pts, closed)
    a = cov(d - width / 2) * alpha
    if grain is not None:
        a = a * grain
    paint(img, rgb, a)


def wobble(pts, amp, seed, freq=0.08):
    rng = np.random.default_rng(abs(int(seed)))
    ph = rng.random(4) * 6.28
    out = []
    for i, (x, y) in enumerate(pts):
        out.append((x + amp * math.sin(i * freq * 6.28 + ph[0]) * 0.7 + amp * 0.3 * math.sin(i * freq * 17 + ph[1]),
                    y + amp * math.sin(i * freq * 5.1 + ph[2]) * 0.7 + amp * 0.3 * math.sin(i * freq * 13 + ph[3])))
    return out


def densify(pts, step=2.0):
    out = [pts[0]]
    for a, b in zip(pts, pts[1:]):
        n = max(1, int(math.dist(a, b) / step))
        out += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(1, n + 1)]
    return out


def graphite(h, w, seed):
    """Grain de crayon (alpha) : 0,55 a 1."""
    return 0.55 + 0.45 * np.clip(fbm(h, w, 3, 3, 2, seed) * 1.6 - 0.25, 0, 1)


# ------------------------------------------------------------------------------------------------ bois
def wood_rgb(h, w, seed, dark, mid, light, along="x", tile=True, ring=0.06, knots=()):
    """Bois : fil le long de x (planches horizontales) ou y ; veines + stries + noeuds."""
    hh, ww = (h, w) if along == "x" else (w, h)
    xx, yy = grid(hh, ww)
    warp = (fbm(hh, ww, 64, 256, 3, seed, tile) - 0.5) * 22
    for kx, ky, kr in knots:
        dk = np.hypot((xx - kx) / 2.4, yy - ky)
        warp += 14 * np.exp(-(dk / kr) ** 2) * np.sign(yy - ky + 1e-3)
    t = (yy + warp) * ring * 6.28
    rings = 0.5 + 0.5 * np.sin(t + 2.0 * fbm(hh, ww, 8, 64, 2, seed + 5, tile))
    streak = fbm(hh, ww, 2, 64, 3, seed + 9, tile)
    v = np.clip(0.15 + 0.55 * rings ** 2.2 + 0.5 * (streak - 0.5) + 0.25, 0, 1)
    rgb = np.where(v[..., None] < 0.5, lerp(dark, mid, v / 0.5), lerp(mid, light, (v - 0.5) / 0.5))
    for kx, ky, kr in knots:
        dk = np.hypot((xx - kx) / 1.6, yy - ky)
        k = np.exp(-(dk / (kr * 0.35)) ** 2)
        rgb = lerp(rgb, dark * 0.75, k * 0.9)
    if along != "x":
        rgb = np.transpose(rgb, (1, 0, 2))
    return rgb.astype(np.float32)


def screw(size=32, slot_angle=30.0, seed=0):
    img = canvas(size, size)
    xx, yy = grid(size, size)
    c = size / 2
    r = size * 0.34
    d = sd_circle(xx, yy, c, c, r)
    g = np.clip(((xx - c) * -0.6 + (yy - c) * -0.8) / r * 0.5 + 0.5, 0, 1)
    paint(img, lerp(T["ScrewDark"], T["Screw"] * 1.08, g), cov(d))
    ring = cov(np.abs(d + 0.8) - 0.8) * 0.55
    paint(img, T["EnamelEdge"], ring)
    a = math.radians(slot_angle)
    p0 = (c - math.cos(a) * r * 0.8, c - math.sin(a) * r * 0.8)
    p1 = (c + math.cos(a) * r * 0.8, c + math.sin(a) * r * 0.8)
    sl = cov(seg_dist(xx, yy, p0, p1) - 1.3) * (d < -1)
    paint(img, T["EnamelEdge"] * 0.8, sl * 0.9)
    hl = cov(seg_dist(xx, yy, (p0[0] + 1, p0[1] + 1.2), (p1[0] + 1, p1[1] + 1.2)) - 0.6) * (d < -1)
    paint(img, np.array([1, 1, 1], np.float32), hl * 0.35)
    return drop_shadow(img, 1, 1, 1, 0.45)


def wood_planks():
    S = 512
    img = canvas(S, S)
    xx, yy = grid(S, S)
    tones = [T["Plank"], T["PlankAlt"], T["Plank"] * 0.97, T["PlankAlt"] * 1.02]
    rng = np.random.default_rng(113)
    rgb = np.zeros((S, S, 3), np.float32)
    joints = [(0, 300), (1, 90), (2, 410), (3, 200)]
    for k in range(4):
        y0 = k * 128
        mid = tones[k]
        band = wood_rgb(128, S, 40 + k, mid * 0.72, mid, T["PlankLight"] * 1.04, "x", True, ring=0.045 + 0.01 * k,
                        knots=[(float(rng.uniform(80, 430)), float(rng.uniform(34, 94)), 9.0)] if k in (1, 3) else ())
        rgb[y0:y0 + 128] = band
    img[..., :3] = rgb
    img[..., 3] = 1.0
    # joints horizontaux (au raccord y = 0 / 512 aussi) : creux sombre + reflet sur le haut de la planche
    for k in range(5):
        y = k * 128
        g = cov(np.abs(yy - y) - 2.0)
        if k == 0:
            g = np.maximum(g, cov(np.abs(yy - S) - 2.0))
        shade(img, 1 - 0.75 * g)
        hl = np.exp(-((yy - (y + 3.5)) / 1.6) ** 2) * (yy > y)
        shade(img, 1 + 0.22 * hl)
        sh = np.exp(-(np.maximum(y - yy, 0) / 4.0) ** 2) * (yy < y) * (yy > y - 10)
        shade(img, 1 - 0.18 * sh)
    paint(img, T["PlankGap"], cov(np.minimum(np.abs(yy - 0.0), np.abs(yy - S)) - 1.2) * 0.9)
    for k in range(1, 4):
        paint(img, T["PlankGap"], cov(np.abs(yy - k * 128) - 1.2) * 0.9)
    # aboutements et clous
    for k, x in joints:
        y0 = k * 128
        m = (yy > y0 + 2) & (yy < y0 + 126)
        paint(img, T["PlankGap"], cov(np.abs(xx - x) - 1.0) * m * 0.85)
        shade(img, 1 + 0.15 * np.exp(-((xx - x - 2.5) / 1.4) ** 2) * m)
        for dx in (-9, 9):
            for dy in (22, 106):
                nd = sd_circle(xx, yy, x + dx, y0 + dy, 2.6)
                paint(img, T["PlankGap"] * 0.9, cov(nd))
                paint(img, T["Screw"] * 0.75, cov(sd_circle(xx, yy, x + dx - 0.7, y0 + dy - 0.7, 1.1)) * 0.8)
    # salissures douces (tuilables)
    shade(img, 0.92 + 0.16 * fbm(S, S, 128, 128, 3, 7))
    return img


def wood_frame():
    S, B = 512, 40   # B : largeur du cadre (px)
    img = canvas(S, S)
    xx, yy = grid(S, S)
    outer = sd_rrect(xx, yy, 1, 1, S - 1, S - 1, 10)
    inner = sd_rrect(xx, yy, B, B, S - B, S - B, 3)
    # fil : horizontal sur les traverses, vertical sur les montants ; coupe d'onglet aux coins
    hor = wood_rgb(S, S, 501, T["Frame"] * 0.8, T["Frame"] * 1.15, T["PlankLight"] * 0.95, "x", True, ring=0.07)
    ver = wood_rgb(S, S, 502, T["Frame"] * 0.8, T["Frame"] * 1.15, T["PlankLight"] * 0.95, "y", True, ring=0.07)
    dx = np.minimum(xx, S - xx)
    dy = np.minimum(yy, S - yy)
    use_h = (dy < dx)[..., None]
    rgb = np.where(use_h, hor, ver)
    ring = cov(outer) * (1 - cov(inner))
    paint(img, rgb, ring)
    miter = cov(np.abs(np.abs(xx - S / 2) - np.abs(yy - S / 2)) - 0.7) * ring * (np.minimum(dx, dy) < B)
    paint(img, T["PlankGap"], miter * 0.8)
    # biseaux : lumiere en haut a gauche, ombre en bas a droite
    ed = -outer
    shade(img, 1 + 0.35 * np.exp(-(ed / 2.0) ** 2) * ((yy < S / 2) | (xx < S / 2)) * ring)
    shade(img, 1 - 0.35 * np.exp(-(ed / 3.0) ** 2) * ((yy > S / 2) & (xx > S / 2)) * ring)
    id_ = inner
    paint(img, T["PlankLight"] * 1.25, cov(np.abs(id_ + 1.2) - 0.7) * 0.7 * ((yy > S / 2) | (xx > S / 2)))
    paint(img, T["PlankGap"], cov(np.abs(id_ - 0.6) - 0.9) * 0.9)
    # ombre portee du cadre sur le contenu (dans le centre, transparente ailleurs)
    sh = np.exp(-np.maximum(-inner, 0) / 7.0) * (inner < 0)
    paint(img, T["PlankGap"] * 0.6, sh * 0.55)
    # vis aux 4 coins
    sc = screw(26, 25)
    for cx, cy in ((B / 2, B / 2), (S - B / 2, B / 2), (B / 2, S - B / 2), (S - B / 2, S - B / 2)):
        x0, y0 = int(cx - 13), int(cy - 13)
        sub = img[y0:y0 + 26, x0:x0 + 26]
        paint(sub, sc[..., :3], sc[..., 3])
    return img


# ------------------------------------------------------------------------------------------------ carnet
def leather_cover():
    S = 512
    img = canvas(S, S)
    xx, yy = grid(S, S)
    d = sd_rrect(xx, yy, 2, 2, S - 2, S - 2, 26)
    mott = fbm(S, S, 96, 96, 3, 301)
    fine = fbm(S, S, 3, 3, 2, 302)
    rgb = lerp(T["LeatherDark"], T["LeatherLight"], np.clip(0.42 + 0.5 * (mott - 0.5) + 0.12 * (fine - 0.5), 0, 1))
    paint(img, rgb, cov(d))
    ed = -d
    shade(img, 1 - 0.45 * np.exp(-(ed / 5.0) ** 2))                                    # bord use, plus sombre
    shade(img, 1 + 0.25 * np.exp(-((ed - 7) / 2.0) ** 2) * (yy < S / 2))                # arete eclairee (haut)
    # sillon de couture continu (le point de couture lui-meme = MET_UI_Carnet_Stitch en Tile)
    g = sd_rrect(xx, yy, 22, 22, S - 22, S - 22, 10)
    paint(img, T["LeatherDark"] * 0.7, cov(np.abs(g) - 1.1) * 0.75)
    paint(img, T["LeatherLight"] * 1.15, cov(np.abs(g + 2.2) - 0.6) * 0.45)
    # creux central plus sombre (sous les pages)
    shade(img, 1 - 0.18 * np.clip((-d - 60) / 120, 0, 1))
    return drop_shadow(img, 0, 3, 3, 0.0)


def stitch_tile():
    img = canvas(12, 32)
    xx, yy = grid(12, 32)
    d = seg_dist(xx, yy, (7, 6), (25, 6)) - 1.8
    paint(img, T["LeatherDark"] * 0.6, cov(seg_dist(xx, yy, (7, 7.2), (25, 7.2)) - 2.0) * 0.5)
    paint(img, lerp(T["Stitch"] * 0.82, T["Stitch"] * 1.05, np.clip((7 - yy) / 2 + 0.5, 0, 1)), cov(d))
    for x in (5.0, 27.0):
        paint(img, T["LeatherDark"] * 0.5, cov(sd_circle(xx, yy, x, 6, 1.2)) * 0.8)
    return img


def page(left=True):
    S = 512
    img = canvas(S, S)
    xx, yy = grid(S, S)
    r = 6
    d = sd_rrect(xx, yy, 0, 0, S, S, r) if True else None
    base = lerp(T["PaperLight"], T["Paper"], np.clip(yy / S * 0.8 + 0.1, 0, 1))
    fib = fbm(S, S, 2, 6, 2, 411 if left else 412)
    blot = fbm(S, S, 128, 128, 3, 421 if left else 422)
    rgb = base * (0.97 + 0.04 * fib[..., None]) * (0.965 + 0.06 * blot[..., None])
    # coins droits cote reliure : pas d'arrondi sur ce bord
    if left:
        d = np.where(xx > S / 2, sd_rrect(xx, yy, 0, 0, S + 20, S, r), d)
    else:
        d = np.where(xx < S / 2, sd_rrect(xx, yy, -20, 0, S, S, r), d)
    paint(img, rgb, cov(d))
    edge = -d
    shade(img, 1 - 0.10 * np.exp(-(edge / 3.0) ** 2))
    paint(img, T["PaperEdge"], cov(np.abs(edge - 0.8) - 0.6) * 0.5)
    # pliure (ombre de reliure) dans la bande de 32 px cote reliure
    gx = (S - xx) if left else xx
    fold = np.exp(-(gx / 14.0) ** 1.6)
    shade(img, 1 - 0.32 * fold)
    hl = np.exp(-((gx - 22) / 6.0) ** 2) * 0.06
    shade(img, 1 + hl)
    return img


def lines_tile():
    img = canvas(48, 256)
    xx, yy = grid(48, 256)
    g = 0.75 + 0.25 * fbm(48, 256, 4, 32, 2, 431)
    paint(img, T["LineBlue"], cov(np.abs(yy - 44.5) - 0.7) * 0.75 * g)
    return img


def margin_tile():
    img = canvas(64, 16)
    xx, yy = grid(64, 16)
    for x in (5.5, 10.0):
        paint(img, T["MarginRed"], cov(np.abs(xx - x) - 0.65) * 0.8)
    return img


# ------------------------------------------------------------------------------------------------ atlas papier
def paper_sheet(w, h, base, seed, radius=3, curl=True, edge=None):
    img = canvas(h, w)
    xx, yy = grid(h, w)
    m = 6
    d = sd_rrect(xx, yy, m, m - 2, w - m, h - m - 2, radius)
    fib = fbm(h, w, 2, 5, 2, seed)
    blot = fbm(h, w, 48, 48, 2, seed + 1)
    rgb = base * (0.975 + 0.035 * fib[..., None]) * (0.97 + 0.05 * blot[..., None])
    paint(img, rgb, cov(d))
    ed = -d
    shade(img, 1 - 0.08 * np.exp(-(ed / 2.5) ** 2))
    if edge is not None:
        paint(img, edge, cov(np.abs(ed - 0.6) - 0.5) * 0.45)
    if curl:
        c = np.clip(((xx - w) + (yy - h)) / 60 + 1, 0, 1) ** 2
        shade(img, 1 - 0.07 * c)
    return drop_shadow(img, 1, 3, 3, 0.32), (m + 18, m + 16, w - m - 18, h - m - 18)


def ticket():
    w, h = 256, 128
    img, _ = paper_sheet(w, h, hexc("F4E8C8"), 501, radius=4, edge=T["PaperEdge"])
    xx, yy = grid(h, w)
    band = sd_rrect(xx, yy, 6, 4, w - 6, 30, 4)
    paint(img, T["Gold"] * 0.95, cov(np.maximum(band, -(yy - 4))) * (img[..., 3] > 0.5))
    shade(img, 1 - 0.12 * np.clip((yy - 8) / 22, 0, 1) * cov(band))
    paint(img, T["InkBrown"], cov(np.abs(yy - 31.5) - 0.6) * 0.55 * (xx > 10) * (xx < w - 10))
    # bord perfore a gauche (demi-cercles), dans la zone de coin / bord fixe (x < 24)
    for y in range(44, 118, 12):
        hole = cov(sd_circle(xx, yy, 6, y, 3.2))
        img[..., 3] *= 1 - hole
    return img, (24, 36, 232, 104)


def tape(w, h, seed):
    img = canvas(h, w)
    xx, yy = grid(h, w)
    rng = np.random.default_rng(seed)
    pts_l = [(8 + rng.uniform(-3, 3), y) for y in np.linspace(8, h - 8, 7)]
    pts_r = [(w - 8 + rng.uniform(-3, 3), y) for y in np.linspace(h - 8, 8, 7)]
    poly = pts_l + pts_r
    d = sd_poly(xx, yy, poly)
    tex = 0.85 + 0.15 * fbm(h, w, 6, 24, 2, seed)
    rgb = hexc("EADCB4") * tex[..., None]
    paint(img, rgb, cov(d) * 0.62)
    shade(img, 1 + 0.06 * np.exp(-((yy - 12) / 4) ** 2))
    paint(img, hexc("FFFFFF"), cov(np.abs(d + 2) - 0.5) * 0.18)
    return img


def push_pin(size=48):
    img = canvas(size, size)
    xx, yy = grid(size, size)
    c = size / 2
    sh = blur(cov(sd_circle(xx, yy, c + 4, c + 6, 12)), 3) * 0.45
    paint(img, hexc("2A1A0C"), sh)
    d = sd_circle(xx, yy, c, c, 12)
    g = np.clip(1 - np.hypot(xx - c + 4, yy - c + 4) / 16, 0, 1)
    paint(img, lerp(T["Pin"] * 0.6, T["Pin"] * 1.25, g), cov(d))
    paint(img, hexc("FFFFFF"), cov(sd_circle(xx, yy, c - 4, c - 4.5, 3.2)) * 0.7)
    paint(img, T["InkBrown"], cov(np.abs(d + 0.5) - 0.6) * 0.5)
    return img


def paperclip():
    w, h = 48, 128
    img = canvas(h, w)
    xx, yy = grid(h, w)
    pts = [(40, 108), (40, 24)] + arc_pts(24, 24, 16, 0, -math.pi, 20) + [(8, 24), (8, 112)]
    pts += arc_pts(18, 112, 10, math.pi, 0, 14) + [(28, 112), (28, 36)] + arc_pts(22, 36, 6, 0, -math.pi, 10)
    pts += [(16, 36), (16, 96)]
    d = poly_dist(xx, yy, pts)
    sh = blur(shift(cov(d - 1.7), 2, 3), 1.5) * 0.4
    paint(img, hexc("2A1A0C"), sh)
    g = np.clip(0.5 + 0.5 * np.sin((xx + yy) * 0.15), 0, 1)
    paint(img, lerp(hexc("7C7F84"), hexc("E4E7EA"), g), cov(d - 1.7))
    paint(img, hexc("FFFFFF"), cov(d - 0.5) * 0.35)
    return img


def stamp_frame(seed=601):
    w, h = 256, 96
    img = canvas(h, w)
    xx, yy = grid(h, w)
    outer = sd_rrect(xx, yy, 8, 8, w - 8, h - 8, 6)
    inner = sd_rrect(xx, yy, 17, 17, w - 17, h - 17, 3)
    ink = cov(np.abs(outer + 2.6) - 2.6) + cov(np.abs(inner) - 1.0)
    n = fbm(h, w, 4, 4, 3, seed)
    ink = ink * np.clip((n - 0.18) * 2.4, 0, 1)
    paint(img, np.ones(3, np.float32), np.clip(ink, 0, 1) * 0.95)
    return img, (24, 24, 232, 72)


def pencil_canvas(h, w):
    return canvas(h, w), graphite(h, w, 700 + h + w)


def pencil_circle():
    img, gr = pencil_canvas(128, 256)
    pts = []
    for i in range(140):
        t = -0.25 + (2 * math.pi + 0.55) * i / 139
        rx, ry = 100 + 4 * math.sin(3 * t), 48 + 3 * math.cos(2 * t)
        pts.append((122 + rx * math.cos(t) + 2 * t, 66 + ry * math.sin(t) - 1.5 * t))
    stroke(img, pts, 4.2, np.ones(3, np.float32), 0.95, grain=gr)
    return img


def pencil_underline():
    img, gr = pencil_canvas(32, 256)
    pts = [(10 + i * 2.36, 17 + 2.2 * math.sin(i * 0.05) - 0.03 * i) for i in range(101)]
    stroke(img, pts, 4.0, np.ones(3, np.float32), 0.95, grain=gr)
    return img


def pencil_wave():
    img, gr = pencil_canvas(32, 256)
    pts = [(10 + i * 2.36, 16 + 7 * math.sin(i * 0.23)) for i in range(101)]
    stroke(img, pts, 3.6, np.ones(3, np.float32), 0.95, grain=gr)
    return img


def pencil_arrow():
    img, gr = pencil_canvas(64, 192)
    pts = [(12 + i * 1.6, 44 - 18 * math.sin(i / 100 * math.pi * 0.85)) for i in range(101)]
    stroke(img, pts, 4.0, np.ones(3, np.float32), 0.95, grain=gr)
    tip = pts[-1]
    stroke(img, [(tip[0] - 22, tip[1] - 14), tip, (tip[0] - 24, tip[1] + 10)], 4.0, np.ones(3, np.float32), 0.95, grain=gr)
    return img


def pencil_check():
    img, gr = pencil_canvas(96, 96)
    pts = densify([(14, 50), (24, 60), (38, 78), (52, 52), (70, 26), (86, 10)], 2)
    stroke(img, wobble(pts, 1.0, 5), 7.0, np.ones(3, np.float32), 0.95, grain=gr)
    return img


def pencil_box():
    img, gr = pencil_canvas(64, 64)
    for a, b, s in (((8, 10), (56, 8), 1), ((55, 6), (57, 56), 2), ((58, 55), (7, 57), 3), ((9, 58), (8, 7), 4)):
        stroke(img, wobble(densify([a, b], 2), 0.8, s), 3.6, np.ones(3, np.float32), 0.95, grain=gr)
    return img


def pencil_rail():
    img, gr = pencil_canvas(32, 256)
    xx, yy = grid(32, 256)
    d = sd_rrect(xx, yy, 6, 6, 250, 26, 9)
    paint(img, np.ones(3, np.float32), cov(np.abs(d) - 1.6) * gr * 0.95)
    return img, (16, 10, 240, 22)


def hatch_tile():
    img = canvas(32, 32)
    xx, yy = grid(32, 32)
    v = np.mod(xx + yy, 8.0)
    d = np.minimum(v, 8 - v)
    paint(img, np.ones(3, np.float32), cov(d - 1.3) * 0.9)
    return img


# petits dessins a l'encre (128 x 128) : trait brun d'encre, lavis clair
def ink_canvas():
    return canvas(128, 128), grid(128, 128)


def ink_fill(img, pts, rgb, a=1.0):
    xx, yy = grid(*img.shape[:2])
    paint(img, rgb, cov(sd_poly(xx, yy, pts)) * a)


def ink_line(img, pts, width=4.2, closed=False, seed=0):
    if closed:
        pts = pts + [pts[0]]
    stroke(img, wobble(densify(pts, 2), 0.5, seed), width, T["InkBrown"], 1.0)


def draw_flake():
    img, _ = ink_canvas()
    c = 64
    for k in range(6):
        a = math.radians(90 + 60 * k)
        tip = (c + 48 * math.cos(a), c - 48 * math.sin(a))
        ink_line(img, [(c, c), tip], 5.0, seed=k)
        for t, ln in ((0.5, 14), (0.75, 10)):
            p = (c + 48 * t * math.cos(a), c - 48 * t * math.sin(a))
            for s in (-1, 1):
                b = a + s * math.radians(45)
                ink_line(img, [p, (p[0] + ln * math.cos(b), p[1] - ln * math.sin(b))], 4.0, seed=k * 7 + s)
    xx, yy = grid(128, 128)
    under = canvas(128, 128)
    paint(under, T["Ice"], cov(sd_circle(xx, yy, c, c, 12)) * 0.9)
    paint(under, img[..., :3], img[..., 3])
    ink_line(under, arc_pts(c, c, 12, 0, 2 * math.pi, 24), 3.2, seed=40)
    return under


def draw_envelope():
    img, (xx, yy) = ink_canvas()
    box = [(14, 34), (114, 34), (114, 100), (14, 100)]
    ink_fill(img, box, hexc("F1E2C0"))
    ink_fill(img, [(14, 34), (114, 34), (64, 72)], hexc("E4D0A4"))
    ink_line(img, box, closed=True, seed=1)
    ink_line(img, [(14, 34), (64, 72), (114, 34)], 3.6, seed=2)
    ink_line(img, [(14, 100), (52, 64)], 3.0, seed=3)
    ink_line(img, [(114, 100), (76, 64)], 3.0, seed=4)
    paint(img, T["Wax"], cov(sd_circle(xx, yy, 64, 72, 11)))
    paint(img, hexc("FFFFFF"), cov(sd_circle(xx, yy, 60, 68, 3)) * 0.35)
    ink_line(img, arc_pts(64, 72, 11, 0, 2 * math.pi, 24), 2.6, seed=5)
    return img


def draw_lock():
    img, (xx, yy) = ink_canvas()
    sh = arc_pts(64, 50, 22, math.pi, 2 * math.pi, 20)
    stroke(img, [(42, 62)] + sh + [(86, 62)], 10, T["InkBrown"])
    stroke(img, [(42, 62)] + sh + [(86, 62)], 4.5, hexc("C9CCCF"))
    body = [(30, 60), (98, 60), (98, 112), (30, 112)]
    ink_fill(img, body, hexc("D9B25A"))
    paint(img, hexc("FFF0C0"), cov(sd_rrect(xx, yy, 36, 64, 92, 70, 2)) * 0.5)
    ink_line(img, body, closed=True, seed=6)
    paint(img, T["InkBrown"], cov(sd_circle(xx, yy, 64, 82, 6)))
    ink_fill(img, [(60, 84), (68, 84), (70, 100), (58, 100)], T["InkBrown"])
    return img


def star_pts(cx, cy, ro, ri, n=5):
    return [(cx + (ro if i % 2 == 0 else ri) * math.cos(math.radians(-90 + 36 * i)),
             cy + (ro if i % 2 == 0 else ri) * math.sin(math.radians(-90 + 36 * i))) for i in range(2 * n)]


def draw_star(full=True):
    img, _ = ink_canvas()
    pts = star_pts(64, 68, 54, 23)
    if full:
        ink_fill(img, pts, T["Gold"])
        ink_fill(img, star_pts(58, 62, 22, 9), hexc("F6DC8A"), 0.7)
    ink_line(img, pts, 4.6, closed=True, seed=8 if full else 9)
    return img


def draw_parcel():
    img, (xx, yy) = ink_canvas()
    front = [(18, 52), (88, 52), (88, 112), (18, 112)]
    side = [(88, 52), (110, 38), (110, 96), (88, 112)]
    top = [(18, 52), (40, 38), (110, 38), (88, 52)]
    ink_fill(img, front, hexc("C99B62"))
    ink_fill(img, side, hexc("A97E48"))
    ink_fill(img, top, hexc("DDB57E"))
    for p in (front, side, top):
        ink_line(img, p, 3.6, closed=True, seed=len(p) + int(p[0][0]))
    stroke(img, [(53, 52), (53, 112)], 6, T["Wax"])
    stroke(img, [(29, 45), (99, 45)], 5, T["Wax"])
    stroke(img, [(88, 82), (110, 67)], 5, T["Wax"])
    for s in (-1, 1):
        loop = [(64, 44), (64 + s * 18, 30), (64 + s * 22, 40), (64, 44)]
        ink_fill(img, loop, T["Wax"])
        ink_line(img, loop, 2.6, closed=True, seed=20 + s)
    return img


def selection_frame():
    S = 128
    img = canvas(S, S)
    xx, yy = grid(S, S)
    d = sd_rrect(xx, yy, 20, 20, S - 20, S - 20, 10)
    halo = np.exp(-np.maximum(d, 0) / 6.0) * (d > 0)
    paint(img, T["Selection"], halo * 0.85)
    paint(img, T["Ink"], cov(np.abs(d) - 2.0))
    paint(img, T["Selection"], cov(np.abs(d - 3.2) - 0.9) * 0.9)
    return img, (32, 32, 96, 96)


def brass_arrow():
    S = 48
    img = canvas(S, S)
    xx, yy = grid(S, S)
    pts = [(8, 12), (30, 12), (42, 24), (30, 36), (8, 36), (16, 24)]
    d = sd_poly(xx, yy, pts)
    g = np.clip((36 - yy) / 24, 0, 1)
    paint(img, lerp(T["BrassDark"], T["BrassLight"], g), cov(d))
    paint(img, T["Ink"], cov(np.abs(d) - 1.1))
    return drop_shadow(img, 1, 2, 1, 0.4)


def brass_corner():
    S = 96
    img = canvas(S, S)
    xx, yy = grid(S, S)
    pts = [(4, 4 + 16)] + arc_pts(4 + 16, 4 + 16, 16, math.pi, 1.5 * math.pi, 8)[1:] + [(90, 4), (4, 90)]
    d = sd_poly(xx, yy, pts)
    g = np.clip(1 - (xx + yy) / 120, 0, 1)
    brush = 0.94 + 0.06 * fbm(S, S, 1, 24, 2, 801)
    paint(img, lerp(T["BrassDark"], T["BrassLight"], g) * brush[..., None], cov(d))
    shade(img, 1 + 0.35 * np.exp(-((-d - 3) / 1.5) ** 2) * (d < 0))
    paint(img, T["Ink"], cov(np.abs(d) - 1.2) * 0.9)
    ri = sd_circle(xx, yy, 24, 24, 5)
    paint(img, lerp(T["BrassDark"], T["BrassLight"], np.clip((30 - xx - yy + 48) / 12, 0, 1)), cov(ri))
    paint(img, T["Ink"], cov(np.abs(ri) - 0.8) * 0.8)
    return drop_shadow(img, 1, 2, 2, 0.4)


def divider_tab():
    w, h = 192, 96
    img = canvas(h, w)
    xx, yy = grid(h, w)
    pts = [(6, h + 2), (14, 22)] + arc_pts(30, 22, 16, math.pi, 1.5 * math.pi, 8)[1:] + \
        arc_pts(w - 30, 22, 16, 1.5 * math.pi, 2 * math.pi, 8) + [(w - 14, 22), (w - 6, h + 2)]
    d = sd_poly(xx, yy, pts)
    base = np.ones(3, np.float32) * 0.985
    fib = fbm(h, w, 2, 5, 2, 811)
    paint(img, base * (0.97 + 0.035 * fib[..., None]), cov(d))
    shade(img, 1 - 0.10 * np.exp(-((-d) / 3.0) ** 2) * (yy < h - 4))
    paint(img, hexc("8A7A62"), cov(np.abs(d + 0.6) - 0.6) * 0.5 * (yy < h - 2))
    return drop_shadow(img, 0, -2, 2, 0.18), (28, 30, 164, 80)


# ------------------------------------------------------------------------------------------------ atlas bois
def enamel_plate():
    S = 256
    img = canvas(S, S)
    xx, yy = grid(S, S)
    d = sd_rrect(xx, yy, 6, 4, S - 6, S - 8, 16)
    rim = lerp(hexc("2E2620"), hexc("5A4A3C"), np.clip((S - yy) / S, 0, 1))
    paint(img, rim, cov(d))
    face = sd_rrect(xx, yy, 12, 10, S - 12, S - 14, 11)
    g = np.clip(yy / S, 0, 1)
    rgb = lerp(T["Enamel"] * 1.01, T["EnamelShade"], g * 0.9) * (0.985 + 0.02 * fbm(S, S, 16, 16, 2, 901)[..., None])
    paint(img, rgb, cov(face))
    shade(img, 1 + 0.1 * np.exp(-((yy - 18) / 8) ** 2) * (face < 0))
    paint(img, T["EnamelEdge"], cov(np.abs(sd_rrect(xx, yy, 20, 18, S - 20, S - 22, 6)) - 1.2) * 0.85)
    # eclats d'email dans les coins seulement (zone fixe du 9-slice)
    rng = np.random.default_rng(902)
    for cx, cy in ((16, 14), (S - 16, 14), (16, S - 18), (S - 16, S - 18)):
        for _ in range(2):
            ex, ey = cx + rng.uniform(-5, 5), cy + rng.uniform(-5, 5)
            paint(img, hexc("3A3430"), cov(sd_circle(xx, yy, ex, ey, rng.uniform(1.5, 3.2))) * (face < 0) * 0.8)
    sc = screw(24, 40)
    for cx, cy in ((30, 28), (S - 30, 28), (30, S - 34), (S - 30, S - 34)):
        sub = img[int(cy - 12):int(cy + 12), int(cx - 12):int(cx + 12)]
        paint(sub, sc[..., :3], sc[..., 3])
    return drop_shadow(img, 0, 4, 3, 0.45), (44, 44, 212, 208)


def arrow_sign():
    w, h = 256, 96
    img = canvas(h, w)
    xx, yy = grid(h, w)
    pts = [(6, 10), (206, 10), (248, 48), (206, 86), (6, 86), (30, 48)]
    d = sd_poly(xx, yy, pts)
    pale = wood_rgb(h, w, 911, hexc("D9C7A6"), hexc("EFE3CB"), hexc("FBF4E6"), "x", False, ring=0.05)
    paint(img, pale, cov(d))
    shade(img, 1 + 0.12 * np.exp(-((-d - 3) / 1.8) ** 2) * (yy < h / 2))
    shade(img, 1 - 0.14 * np.exp(-((-d - 3) / 2.2) ** 2) * (yy > h / 2))
    paint(img, T["EnamelEdge"], cov(np.abs(d) - 1.2) * 0.8)
    return drop_shadow(img, 2, 3, 2, 0.45), (52, 32, 196, 64)


def voyant(on=True):
    w, h = 32, 48
    img = canvas(h, w)
    xx, yy = grid(h, w)
    d = sd_rrect(xx, yy, 4, 4, w - 4, h - 4, 4)
    if on:
        g = np.clip(1 - np.hypot((xx - w / 2) / 14, (yy - h / 2.4) / 22), 0, 1)
        paint(img, lerp(hexc("C9C9C9"), hexc("FFFFFF"), g), cov(d))
        paint(img, hexc("FFFFFF"), cov(sd_rrect(xx, yy, 8, 7, w - 8, 14, 3)) * 0.85)
    else:
        paint(img, lerp(hexc("1E1A17"), hexc("3A332D"), np.clip((h - yy) / h, 0, 1)), cov(d))
        paint(img, hexc("FFFFFF"), cov(sd_rrect(xx, yy, 8, 7, w - 8, 12, 2)) * 0.12)
    paint(img, hexc("1A120B"), cov(np.abs(d) - 1.0) * 0.9)
    return img


def slate():
    w, h = 512, 256
    img = canvas(h, w)
    xx, yy = grid(h, w)
    outer = sd_rrect(xx, yy, 4, 4, w - 4, h - 8, 6)
    B = 22
    inner = sd_rrect(xx, yy, B, B, w - B, h - B - 4, 2)
    hor = wood_rgb(h, w, 921, T["OakDark"], T["Oak"], hexc("C9975E"), "x", False, ring=0.08)
    ver = wood_rgb(h, w, 922, T["OakDark"], T["Oak"], hexc("C9975E"), "y", False, ring=0.08)
    dx = np.minimum(xx, w - xx)
    dy = np.minimum(yy, h - yy)
    rgb = np.where((dy < dx)[..., None], hor, ver)
    paint(img, rgb, cov(outer))
    shade(img, 1 + 0.25 * np.exp(-((-outer - 2) / 1.6) ** 2) * (yy < h / 2))
    sl = fbm(h, w, 64, 64, 3, 923)
    dust = fbm(h, w, 6, 6, 2, 924)
    srgb = T["Slate"] * (0.9 + 0.18 * sl[..., None])
    paint(img, srgb, cov(inner))
    smudge = np.clip((fbm(h, w, 96, 160, 3, 925) - 0.48) * 2.2, 0, 1) * 0.16 + np.clip((dust - 0.6) * 3, 0, 1) * 0.06
    paint(img, T["Chalk"], smudge * cov(inner + 3))
    paint(img, hexc("0E0F0F"), cov(np.abs(inner) - 1.2) * 0.9)
    sh = np.exp(-np.maximum(-inner, 0) / 6.0) * (inner < 0) * ((yy < h / 2) | (xx < w / 2))
    paint(img, hexc("000000"), sh * 0.35)
    return drop_shadow(img, 0, 4, 3, 0.45), (40, 40, 472, 212)


def luggage_tag():
    w, h = 256, 96
    img = canvas(h, w)
    xx, yy = grid(h, w)
    pts = [(38, 8), (250, 8), (250, 84), (38, 84), (6, 46)]
    d = sd_poly(xx, yy, pts)
    tex = 0.95 + 0.07 * fbm(h, w, 3, 10, 2, 931)[..., None]
    paint(img, T["Kraft"] * tex, cov(d))
    ring = sd_circle(xx, yy, 34, 46, 11)
    paint(img, T["KraftDark"], cov(ring) * 0.9)
    paint(img, hexc("FFFFFF"), cov(np.abs(ring + 2) - 0.6) * 0.25)
    img[..., 3] *= 1 - cov(sd_circle(xx, yy, 34, 46, 5.5))
    paint(img, T["KraftDark"] * 0.8, cov(np.abs(d) - 0.9) * 0.7)
    return drop_shadow(img, 1, 3, 2, 0.4), (64, 24, 232, 68)


def brass_button():
    w, h = 256, 96
    img = canvas(h, w)
    xx, yy = grid(h, w)
    d = sd_rrect(xx, yy, 4, 4, w - 4, h - 6, 16)
    g = np.clip(yy / h, 0, 1)
    paint(img, lerp(hexc("F6DC8A"), T["GoldDeep"] * 0.95, g), cov(d))
    field = sd_rrect(xx, yy, 13, 13, w - 13, h - 15, 9)
    paint(img, lerp(hexc("7C6630"), hexc("564620"), g), cov(field))
    shade(img, 1 + 0.25 * np.exp(-((yy - 18) / 5) ** 2) * (field < 0))
    paint(img, hexc("3A2A10"), cov(np.abs(field) - 1.1) * 0.9)
    paint(img, hexc("3A2A10"), cov(np.abs(d) - 1.1) * 0.9)
    paint(img, hexc("FFF4D0"), cov(np.abs(d + 3) - 0.7) * 0.5 * (yy < h / 2))
    return drop_shadow(img, 0, 3, 2, 0.4), (32, 28, 224, 64)


# ------------------------------------------------------------------------------------------------ atlas
def pack(items, W, H, pad=4):
    """Rangement « ligne d'horizon » (bas-gauche). items : {nom: image}. Renvoie (atlas, {nom: (x, y, w, h)})."""
    order = sorted(items, key=lambda k: (-items[k].shape[0] * items[k].shape[1], -items[k].shape[0]))
    sky = np.zeros(W, dtype=np.int64)       # hauteur occupee par colonne
    atlas = canvas(H, W)
    rects = {}
    for k in order:
        h, w = items[k].shape[:2]
        bw, bh = w + pad, h + pad
        best = None
        for x in range(0, W - w + 1, 4):
            y = int(sky[x:min(W, x + bw)].max())
            if y + h <= H and (best is None or (y + h, x) < (best[0] + h, best[1])):
                best = (y, x)
        if best is None:
            raise SystemExit(f"atlas {W}x{H} trop petit pour {k}")
        y, x = best
        atlas[y:y + h, x:x + w] = items[k]
        sky[x:min(W, x + bw)] = y + bh
        rects[k] = (x, y, w, h)
    return atlas, rects


# ------------------------------------------------------------------------------------------------ planche
def resize(img, w, h):
    sh, sw = img.shape[:2]
    if w <= 0 or h <= 0:
        return canvas(max(h, 0), max(w, 0))
    ys = np.clip((np.arange(h) + 0.5) * sh / h - 0.5, 0, sh - 1)
    xs = np.clip((np.arange(w) + 0.5) * sw / w - 0.5, 0, sw - 1)
    y0, x0 = np.floor(ys).astype(int), np.floor(xs).astype(int)
    y1, x1 = np.minimum(y0 + 1, sh - 1), np.minimum(x0 + 1, sw - 1)
    fy, fx = (ys - y0)[:, None, None], (xs - x0)[None, :, None]
    pm = img.copy()
    pm[..., :3] *= pm[..., 3:4]
    a = pm[y0][:, x0] * (1 - fx) + pm[y0][:, x1] * fx
    b = pm[y1][:, x0] * (1 - fx) + pm[y1][:, x1] * fx
    out = a * (1 - fy) + b * fy
    out[..., :3] /= np.maximum(out[..., 3:4], 1e-6)
    return out.astype(np.float32)


def slice9(img, sc, w, h, scale=1.0):
    l, t, r, b = sc
    sh, sw = img.shape[:2]
    L, Tt, R, Bb = [int(round(v * scale)) for v in (l, t, sw - r, sh - b)]
    out = canvas(h, w)
    xs = [(0, l, 0, L), (l, r, L, w - R), (r, sw, w - R, w)]
    ys = [(0, t, 0, Tt), (t, b, Tt, h - Bb), (b, sh, h - Bb, h)]
    for sy0, sy1, dy0, dy1 in ys:
        for sx0, sx1, dx0, dx1 in xs:
            if dy1 > dy0 and dx1 > dx0:
                out[dy0:dy1, dx0:dx1] = resize(img[sy0:sy1, sx0:sx1], dx1 - dx0, dy1 - dy0)
    return out


def tile(img, w, h):
    th, tw = img.shape[:2]
    reps = np.tile(img, (h // th + 1, w // tw + 1, 1))
    return reps[:h, :w]


def put(dst, img, x, y, tint=None):
    h, w = img.shape[:2]
    H, W = dst.shape[:2]
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, W), min(y + h, H)
    if x1 <= x0 or y1 <= y0:
        return
    src = img[y0 - y:y1 - y, x0 - x:x1 - x]
    rgb = src[..., :3] * (np.asarray(tint, np.float32) if tint is not None else 1)
    paint(dst[y0:y1, x0:x1], rgb, src[..., 3])


def main():
    big = {
        "MET_UI_Carnet_Cover": (leather_cover(), (64, 64, 448, 448), "Slice", "Quêtes, Carte, Cadeaux (A) : couverture de cuir sous les 2 pages"),
        "MET_UI_Carnet_PageLeft": (page(True), (32, 32, 480, 480), "Slice", "A : page de gauche (pliure à droite, dans la bande de 32 px)"),
        "MET_UI_Carnet_PageRight": (page(False), (32, 32, 480, 480), "Slice", "A : page de droite (pliure à gauche)"),
        "MET_UI_Carnet_Lines": (lines_tile(), None, "Tile 256 × 48", "A : lignes bleues par-dessus les pages"),
        "MET_UI_Carnet_Margin": (margin_tile(), None, "Tile 16 × 64", "A : double marge rouge (bande verticale de 16 px)"),
        "MET_UI_Carnet_Stitch": (stitch_tile(), None, "Tile 32 × 12", "A : point de couture du cuir, posé dans le sillon (4 bandes ; verticales : Rotation 90)"),
        "MET_UI_Wood_Planks": (wood_planks(), None, "Tile 512 × 512 (ou 256 × 256)", "Ma station, Construire, Paramètres (B) : fond de planches, raccord parfait"),
        "MET_UI_Wood_Frame": (wood_frame(), (64, 64, 448, 448), "Slice (centre vide)", "B : cadre de bois vissé par-dessus les planches"),
    }
    paper_items = {
        "Ticket": ticket(), "Note": paper_sheet(256, 256, hexc("FBF6EA"), 511, radius=3, edge=hexc("D8CBB0")),
        "Stamp": stamp_frame(), "PencilRail": pencil_rail(), "Selection": selection_frame(), "Tab": divider_tab(),
    }
    paper_plain = {
        "TapeA": tape(160, 64, 521), "TapeB": tape(128, 56, 522), "Pin": push_pin(), "Paperclip": paperclip(),
        "PencilCircle": pencil_circle(), "PencilUnderline": pencil_underline(), "PencilWave": pencil_wave(),
        "PencilArrow": pencil_arrow(), "PencilCheck": pencil_check(), "PencilBox": pencil_box(), "Hatch": hatch_tile(),
        "DrawFlake": draw_flake(), "DrawEnvelope": draw_envelope(), "DrawLock": draw_lock(), "DrawStarFull": draw_star(True),
        "DrawStarEmpty": draw_star(False), "DrawParcel": draw_parcel(), "BrassArrow": brass_arrow(),
        "BrassCorner": brass_corner(),
    }
    wood_items = {"Enamel": enamel_plate(), "ArrowSign": arrow_sign(), "Slate": slate(), "LuggageTag": luggage_tag(),
                  "BrassButton": brass_button()}
    wood_plain = {"LampOn": voyant(True), "LampOff": voyant(False), "Screw": screw(32, 30)}

    usage = {
        "Ticket": "forfait, ticket scotché (prix, points ❄) ; Slice", "Note": "pense-bête (ImageColor3 jaune #FFE9A8), fiche bristol (blanc), feuille de la Lettre ; Slice",
        "Stamp": "cadre de tampon (EN COURS, RÉUSSIE, NOUVEAU, REÇU) ; ImageColor3 = encre ; Slice", "PencilRail": "barre au crayon : rail ; Slice ; teinte ImageColor3",
        "Selection": "image de sélection manette / survol (contour d'encre 4 px + halo or #FFD27A) ; Slice", "Tab": "onglet intercalaire ; 3 teintes par ImageColor3 ; Slice",
        "TapeA": "ruban adhésif (forme 1), posé en biais", "TapeB": "ruban adhésif (forme 2)", "Pin": "punaise rouge (A et B)", "Paperclip": "trombone (fiche bristol)",
        "PencilCircle": "cercle au crayon autour d'un chiffre ; ImageColor3", "PencilUnderline": "souligné au crayon", "PencilWave": "vague au crayon",
        "PencilArrow": "flèche au crayon (« ← en cours »)", "PencilCheck": "coche (étape faite) ; vert ForestInk", "PencilBox": "case à cocher",
        "Hatch": "hachures de remplissage de la barre (ScaleType.Tile 32 × 32 : à poser en image séparée si Tile n'accepte pas l'atlas, voir la fiche)",
        "DrawFlake": "flocon (remplace ❄)", "DrawEnvelope": "enveloppe de Steve", "DrawLock": "cadenas (remplace 🔒)", "DrawStarFull": "étoile pleine (★)",
        "DrawStarEmpty": "étoile vide (☆)", "DrawParcel": "colis (remplace 🎁)", "BrassArrow": "petite flèche de laiton de la sélection (à gauche de l'élément)",
        "BrassCorner": "coin de laiton du carnet (Rotation 0 / 90 / 180 / 270)",
        "Enamel": "plaque émaillée vissée (note de la station, Fermer) ; Slice", "ArrowSign": "onglet en flèche de direction : ImageColor3 blanc = actif (émail crème), #8A5A3A = inactif (bois) ; Slice",
        "Slate": "ardoise « Bulletin du jour » (texte craie par-dessus) ; Slice", "LuggageTag": "étiquette de bagage (« 3 remontées en service ») ; Slice",
        "BrassButton": "bouton de laiton (« Damer la piste », « Y aller », « Débloquer ») ; Slice", "LampOn": "voyant allumé : ImageColor3 vert / rouge / or",
        "LampOff": "voyant éteint", "Screw": "vis seule (plaques, ardoise)",
    }

    manifest = {"images": {}, "atlases": {}}
    total = 0
    for name, (img, sc, mode, use) in big.items():
        p = os.path.join(OUT, name + ".png")
        n = save_png(p, img)
        total += 1
        manifest["images"][name] = dict(size=[img.shape[1], img.shape[0]], mode=mode, slice_center=list(sc) if sc else None,
                                        use=use, bytes=n)
        print(f"IMAGE {name} {img.shape[1]}x{img.shape[0]} {mode} slice={sc} {n // 1024} Ko", flush=True)

    for aname, items, plain, (W, H) in (("MET_UI_Paper_Atlas", paper_items, paper_plain, (1024, 512)),
                                       ("MET_UI_Wood_Atlas", wood_items, wood_plain, (1024, 512))):
        imgs = {k: v[0] for k, v in items.items()}
        imgs.update(plain)
        atlas, rects = pack(imgs, W, H)
        p = os.path.join(OUT, aname + ".png")
        n = save_png(p, atlas)
        total += 1
        entries = {}
        for k, (x, y, w, h) in rects.items():
            sc = items[k][1] if k in items else None
            entries[k] = dict(offset=[x, y], size=[w, h], slice_center=list(sc) if sc else None, use=usage.get(k, ""))
        manifest["atlases"][aname] = dict(size=[W, H], bytes=n, rects=entries)
        print(f"ATLAS {aname} {W}x{H} {len(rects)} decoupes {n // 1024} Ko", flush=True)
        globals()["_" + aname] = (atlas, rects, items)

    manifest["total_images"] = total
    with open(os.path.join(OUT, "menus_v2_images.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=1)

    sheet(big, manifest)
    print(f"DONE images={total}", flush=True)


def sc_of(aname, key):
    return globals()["_" + aname][2][key][1]


def crop(aname, key):
    atlas, rects, _ = globals()["_" + aname]
    x, y, w, h = rects[key]
    return atlas[y:y + h, x:x + w]


def sheet(big, manifest):
    """Planche : maquette B (Ma station) et maquette A (Quetes) recomposees avec les images, puis les 2 atlas."""
    W = 1920
    bg = canvas(1960, W)
    bg[..., :3] = hexc("8E9AA8")
    bg[..., 3] = 1
    # --- B : panneau de bois 1680 x 900 a (120, 40)
    px, py, pw, ph = 120, 40, 1680, 900
    panel = canvas(ph, pw)
    planks = tile(big["MET_UI_Wood_Planks"][0], pw, ph)
    paint(panel, planks[..., :3], np.ones((ph, pw)))
    fr = slice9(big["MET_UI_Wood_Frame"][0], (64, 64, 448, 448), pw, ph, 0.75)
    paint(panel, fr[..., :3], fr[..., 3])
    WA = "MET_UI_Wood_Atlas"
    PA = "MET_UI_Paper_Atlas"
    for i, x in enumerate((560, 740, 900, 1060, 1220)):
        put(panel, slice9(crop(WA, "ArrowSign"), sc_of(WA, "ArrowSign"), 170, 72, 0.75), x, 50,
            tint=None if i == 0 else hexc("8A5A3A"))
    put(panel, slice9(crop(WA, "Enamel"), sc_of(WA, "Enamel"), 400, 240, 0.75), 60, 200)
    put(panel, slice9(crop(PA, "Ticket"), sc_of(PA, "Ticket"), 380, 180, 1.0), 70, 470)
    put(panel, crop(PA, "Pin"), 236, 452)
    put(panel, slice9(crop(WA, "LuggageTag"), sc_of(WA, "LuggageTag"), 360, 80, 1.0), 110, 690)
    put(panel, slice9(crop(WA, "Slate"), sc_of(WA, "Slate"), 480, 190, 0.8), 1150, 600)
    put(panel, slice9(crop(PA, "Note"), sc_of(PA, "Note"), 600, 230, 1.0), 500, 520)
    put(panel, crop(PA, "Pin"), 780, 500)
    put(panel, slice9(crop(WA, "BrassButton"), sc_of(WA, "BrassButton"), 330, 86, 1.0), 640, 780)
    for r in range(4):
        for k in range(10):
            put(panel, crop(WA, "LampOn" if k < 6 + (r % 3) else "LampOff"), 700 + k * 22, 250 + r * 60,
                tint=hexc("5FD068") if k < 6 + (r % 3) else None)
    put(bg, panel, px, py)
    # --- A : carnet 1680 x 900 a (120, 980)
    px, py = 120, 1000
    book = slice9(big["MET_UI_Carnet_Cover"][0], (64, 64, 448, 448), pw, ph, 0.55)
    st = big["MET_UI_Carnet_Stitch"][0]
    stripe = tile(st, pw - 60, 12)
    put(book, stripe, 30, 6)
    put(book, stripe, 30, ph - 12 - 6)
    for i, x0 in enumerate((500, 700, 900)):
        put(book, slice9(crop(PA, "Tab"), sc_of(PA, "Tab"), 180, 72, 0.8), x0, 30, tint=None if i == 0 else hexc("E9C98A"))
    left = slice9(big["MET_UI_Carnet_PageLeft"][0], (32, 32, 480, 480), 810, 740)
    right = slice9(big["MET_UI_Carnet_PageRight"][0], (32, 32, 480, 480), 810, 740)
    lines = tile(big["MET_UI_Carnet_Lines"][0], 780, 700)
    for pg, x in ((left, 30), (right, 840)):
        p2 = pg.copy()
        paint(p2[30:730, 10:790], lines[..., :3], lines[..., 3])
        put(book, p2, x, 100)
    put(book, tile(big["MET_UI_Carnet_Margin"][0], 16, 740), 100, 100)
    for (x, y, rot) in ((0, 0, 0), (pw - 96, 0, 1), (0, ph - 96, 3), (pw - 96, ph - 96, 2)):
        put(book, np.rot90(crop(PA, "BrassCorner"), k=-rot if rot else 0).copy(), x, y)
    put(book, crop(PA, "Stamp"), 560, 150, tint=hexc("8A6A4A"))
    put(book, crop(PA, "PencilCheck"), 130, 480, tint=hexc("2F6B2A"))
    put(book, crop(PA, "PencilBox"), 140, 560, tint=hexc("2F2216"))
    put(book, crop(PA, "PencilBox"), 140, 630, tint=hexc("2F2216"))
    put(book, crop(PA, "PencilArrow"), 440, 560, tint=hexc("74500C"))
    put(book, crop(PA, "DrawEnvelope"), 130, 700)
    put(book, slice9(crop(PA, "Note"), sc_of(PA, "Note"), 700, 220), 900, 130)
    put(book, crop(PA, "Paperclip"), 930, 110)
    put(book, slice9(crop(PA, "Ticket"), sc_of(PA, "Ticket"), 300, 120), 900, 400)
    put(book, crop(PA, "TapeA"), 960, 385)
    put(book, crop(PA, "PencilCircle"), 1300, 400, tint=hexc("A3322A"))
    put(book, slice9(crop(PA, "PencilRail"), sc_of(PA, "PencilRail"), 420, 32), 900, 560, tint=hexc("2F2216"))
    put(book, tile(crop(PA, "Hatch"), 250, 20), 906, 566, tint=hexc("C08A22"))
    for i, k in enumerate(("DrawFlake", "DrawLock", "DrawStarFull", "DrawStarEmpty", "DrawParcel")):
        put(book, resize(crop(PA, k), 80, 80), 900 + i * 100, 640)
    put(book, slice9(crop(PA, "Selection"), sc_of(PA, "Selection"), 300, 110), 1240, 130)
    put(book, crop(PA, "BrassArrow"), 1196, 160)
    put(bg, book, px, py)
    save_png(os.path.join(OUT, "_planche_menus_v2.png"), bg)
    # --- atlas sur damier
    ch = canvas(1100, 1080)
    xx, yy = grid(1100, 1080)
    chk = ((np.floor(xx / 16) + np.floor(yy / 16)) % 2)[..., None]
    ch[..., :3] = lerp(hexc("6F7884"), hexc("8C96A2"), chk[..., 0])
    ch[..., 3] = 1
    for i, aname in enumerate(("MET_UI_Paper_Atlas", "MET_UI_Wood_Atlas")):
        atlas, rects, _ = globals()["_" + aname]
        y0 = 20 + i * 540
        put(ch, atlas, 28, y0)
        for k, (x, y, w, h) in rects.items():
            d = sd_rrect(xx, yy, 28 + x, y0 + y, 28 + x + w, y0 + y + h, 0)
            paint(ch, hexc("FFD27A"), cov(np.abs(d) - 0.5) * 0.7)
    save_png(os.path.join(OUT, "_planche_atlas_menus_v2.png"), ch)
    print("SHEET _planche_menus_v2.png 1920x1960, _planche_atlas_menus_v2.png 1080x1100", flush=True)


if __name__ == "__main__":
    main()
