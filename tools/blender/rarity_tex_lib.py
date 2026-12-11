# rarity_tex_lib.py : outils d'images en numpy pur (aucun bpy, aucune image exterieure, aucune IA) pour les textures de
# rarete (DEC-149, DEC-150, DEC-154). Proprietaire : art-blender-artist.
# Convention : tableaux (H, W, C) flottants 0..1, LIGNE 0 = BAS de l'image (v = 0, convention Blender et UV des FBX) ;
# save_png retourne l'image pour l'ecrire de haut en bas. Bruits periodiques : une image « tileable » se raccorde sur
# ses bords si les nombres de cellules sont entiers.
import math
import os
import struct
import zlib

import numpy as np

F = np.float32


def hexf(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], F)


def grid(w, h):
    """U, V au centre des pixels, 0..1 ; forme (h, w)."""
    u = (np.arange(w, dtype=F) + 0.5) / w
    v = (np.arange(h, dtype=F) + 0.5) / h
    return np.meshgrid(u, v)


def save_png(arr, path):
    """arr (H, W) ou (H, W, 1|3|4), ligne 0 = bas. Niveaux de gris -> PNG RVB (accepte partout)."""
    a = np.clip(np.asarray(arr, F), 0.0, 1.0)
    if a.ndim == 2:
        a = a[:, :, None]
    if a.shape[2] == 1:
        a = np.repeat(a, 3, axis=2)
    a = np.flipud((a * 255.0 + 0.5).astype(np.uint8))
    h, w, c = a.shape
    ctype = {3: 2, 4: 6}[c]
    raw = b"".join(b"\x00" + a[y].tobytes() for y in range(h))

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)

    png = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, ctype, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(png)
    return w, h


# ------------------------------------------------------------------------------------------------ bruits
def vnoise(U, V, cx, cy, rng):
    """Bruit de valeur periodique (cx x cy cellules sur 0..1), interpolation quintique."""
    g = rng.random((cy, cx)).astype(F)
    x = U * cx
    y = V * cy
    x0 = np.floor(x)
    y0 = np.floor(y)
    fx = x - x0
    fy = y - y0
    fx = fx * fx * fx * (fx * (fx * 6 - 15) + 10)
    fy = fy * fy * fy * (fy * (fy * 6 - 15) + 10)
    xi0 = x0.astype(np.int64) % cx
    yi0 = y0.astype(np.int64) % cy
    xi1 = (xi0 + 1) % cx
    yi1 = (yi0 + 1) % cy
    a = g[yi0, xi0]
    b = g[yi0, xi1]
    c = g[yi1, xi0]
    d = g[yi1, xi1]
    top = a + (b - a) * fx
    bot = c + (d - c) * fx
    return top + (bot - top) * fy


def fbm(U, V, cx, cy, rng, octaves=4, gain=0.5):
    s = np.zeros_like(U)
    amp = 1.0
    tot = 0.0
    for o in range(octaves):
        s += amp * vnoise(U, V, cx * 2 ** o, cy * 2 ** o, rng)
        tot += amp
        amp *= gain
    return s / tot


def norm01(a):
    lo, hi = float(a.min()), float(a.max())
    return (a - lo) / max(hi - lo, 1e-6)


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def blur(a, sx, sy=None, wrap=True):
    """Flou gaussien par FFT (periodique). sx, sy en pixels. wrap=False : bords etendus avant le flou."""
    sy = sx if sy is None else sy
    if sx <= 0 and sy <= 0:
        return a
    pad = 0
    if not wrap:
        pad = int(3 * max(sx, sy)) + 2
        widths = ((pad, pad), (pad, pad)) + (((0, 0),) if a.ndim == 3 else ())
        a = np.pad(a, widths, mode="edge")
    H, W = a.shape[:2]
    ky = np.fft.fftfreq(H)[:, None]
    kx = np.fft.fftfreq(W)[None, :]
    k = np.exp(-2 * math.pi ** 2 * ((sx * kx) ** 2 + (sy * ky) ** 2))
    if a.ndim == 2:
        r = np.fft.ifft2(np.fft.fft2(a) * k).real
    else:
        r = np.stack([np.fft.ifft2(np.fft.fft2(a[..., i]) * k).real for i in range(a.shape[2])], -1)
    r = r.astype(F)
    if pad:
        r = r[pad:-pad, pad:-pad]
    return r


def voronoi(U, V, pts, ax=1.0, ay=1.0, wrap=True):
    """Distances F1, F2 aux points (N x 2, 0..1), metrique etiree (ax, ay), torique si wrap."""
    f1 = np.full(U.shape, 1e9, F)
    f2 = np.full(U.shape, 1e9, F)
    for px, py in pts:
        dx = U - px
        dy = V - py
        if wrap:
            dx = dx - np.round(dx)
            dy = dy - np.round(dy)
        d = np.sqrt((dx * ax) ** 2 + (dy * ay) ** 2)
        f2 = np.where(d < f1, f1, np.minimum(f2, d))
        f1 = np.minimum(f1, d)
    return f1, f2


def cracks(U, V, rng, n, ax, ay, width, warp=0.06, breakup=0.45, wrap=True, cells=4):
    """Reseau de fissures (bords de Voronoi deformes), 1 sur la fissure. width : en unites de la metrique."""
    wu = U + warp * (fbm(U, V, cells, cells, rng, 3) - 0.5) * 2
    wv = V + warp * (fbm(U, V, cells, cells, rng, 3) - 0.5) * 2
    pts = rng.random((n, 2))
    f1, f2 = voronoi(wu, wv, pts, ax, ay, wrap)
    e = f2 - f1
    wmod = width * (0.35 + 1.3 * fbm(U, V, cells + 2, cells + 2, rng, 2))
    c = np.clip(1.0 - e / wmod, 0.0, 1.0) ** 1.4
    if breakup > 0:
        c *= smoothstep(breakup - 0.12, breakup + 0.08, fbm(U, V, cells + 1, cells + 1, rng, 3))
    return c


def ramp(t, stops):
    """Degrade : stops = [(position, hex), ...] croissants."""
    t = np.clip(t, 0.0, 1.0)
    out = np.zeros(t.shape + (3,), F)
    pos = [s[0] for s in stops]
    cols = [hexf(s[1]) for s in stops]
    for i in range(len(stops) - 1):
        a, b = pos[i], pos[i + 1]
        m = (t >= a) & (t <= b) if i == len(stops) - 2 else (t >= a) & (t < b)
        k = ((t - a) / max(b - a, 1e-6))[..., None]
        out = np.where(m[..., None], cols[i] * (1 - k) + cols[i + 1] * k, out)
    out = np.where((t < pos[0])[..., None], cols[0], out)
    return out


def mix(a, b, m):
    m = np.asarray(m, F)
    if m.ndim == a.ndim - 1:
        m = m[..., None]
    return a * (1 - m) + b * m


def fill(shape, hexc):
    return np.broadcast_to(hexf(hexc), shape + (3,)).astype(F).copy()


def normal_from_height(h, strength, wrap=True):
    """Carte de normales OpenGL (vert = +v), convention du projet (Art Bible : nor_gl)."""
    if wrap:
        dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
        dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
    else:
        dx = np.gradient(h, axis=1)
        dy = np.gradient(h, axis=0)
    n = np.stack([-dx * strength, -dy * strength, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5


def star4(dx, dy, size, p=0.62):
    """Etoile a 4 branches (astroide), 1 a l'interieur ; dx, dy et size dans la meme unite."""
    q = (np.abs(dx) / size) ** p + (np.abs(dy) / size) ** p
    return np.clip((1.0 - q) / 0.25, 0.0, 1.0)


# ------------------------------------------------------------------------------------------------ formes UV
def seg_dist(X, Y, ax_, ay_, bx_, by_):
    vx, vy = bx_ - ax_, by_ - ay_
    L = vx * vx + vy * vy
    t = np.clip(((X - ax_) * vx + (Y - ay_) * vy) / max(L, 1e-12), 0, 1)
    return np.hypot(X - (ax_ + t * vx), Y - (ay_ + t * vy))


def outline_fields(segs, W, H):
    """Masque (pair-impair) et distance au bord (pixels de la toile) d'un contour UV donne en aretes."""
    X = (np.arange(W, dtype=F) + 0.5)[None, :].repeat(H, 0)
    Y = (np.arange(H, dtype=F) + 0.5)[:, None].repeat(W, 1)
    inside = np.zeros((H, W), bool)
    dist = np.full((H, W), 1e9, F)
    # les deux skis partagent les memes UV : chaque arete de bord apparait deux fois -> on garde une seule copie
    uniq = {}
    for (u0, v0), (u1, v1) in segs:
        a, b = (round(u0, 3), round(v0, 3)), (round(u1, 3), round(v1, 3))
        uniq[tuple(sorted((a, b)))] = ((u0, v0), (u1, v1))
    for (u0, v0), (u1, v1) in uniq.values():
        x0, y0, x1, y1 = u0 * W, v0 * H, u1 * W, v1 * H
        dist = np.minimum(dist, seg_dist(X, Y, x0, y0, x1, y1))
        if y0 != y1:
            cond = (y0 > Y) != (y1 > Y)
            xi = x0 + (Y - y0) * (x1 - x0) / (y1 - y0)
            inside ^= cond & (X < xi)
    return inside, dist


def polyline_dist(X, Y, pts):
    d = np.full(X.shape, 1e9, F)
    for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
        d = np.minimum(d, seg_dist(X, Y, x0, y0, x1, y1))
    return d


def line_mask(d, width, soft=1.0):
    return np.clip((width * 0.5 - d) / soft + 0.5, 0.0, 1.0)


def down_cols(a, k):
    """Moyenne de k colonnes (toile allongee -> image finale)."""
    h, w = a.shape[:2]
    if a.ndim == 2:
        return a.reshape(h, w // k, k).mean(axis=2)
    return a.reshape(h, w // k, k, a.shape[2]).mean(axis=2)
