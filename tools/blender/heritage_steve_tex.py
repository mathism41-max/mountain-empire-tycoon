# heritage_steve_tex.py : images de l'Heritage de Steve (DEC-147), dessinees en numpy (aucune IA, aucune image exterieure).
# Proprietaire : art-blender-artist. Appele par tools/blender/model_heritage_steve.py (ne se lance pas seul).
#  - Dessus des skis de Steve, 5 skins de rarete (Rare, Epique, Legendaire, Mythique, Divin) : 512 x 128, meme UV que
#    `MET_Skis_Emile_SkiTop` (u = talon -> pointe, v = largeur). Dessin sur une toile 2048 x 128 (pixels presque carres a
#    l'ecran : 0,0026 x 0,0022 stud), puis moyenne de 4 colonnes -> 512 x 128.
#    Zones utiles : la bande `Stripe` (piece a part) couvre v = 0,37 a 0,63 du talon a u = 0,93 ; le decor vit donc sur
#    les deux couloirs lateraux, les chants et la spatule (u > 0,93).
#  - Cartes de metal et de rugosite (Legendaire, Mythique, Divin : or brillant) : niveaux de gris, memes UV.
#  - Particules : MET_FX_PowderTrail.png (ruban de poudreuse d'une Trail, 256 x 64) et MET_FX_CrystalShard.png (eclat de
#    cristal, 128 x 128), blancs sur fond transparent, teintes par le code (Color / ColorSequence).
import math
import numpy as np

import tex_tools as T

DW, DH, TW, TH = 2048, 128, 512, 128
STRIPE_V = (0.369, 0.631)
STRIPE_U_END = 0.928
LANE_LO = (5, 45)     # couloir bas (pixels v)
LANE_HI = (83, 123)   # couloir haut
TIP_X = int(STRIPE_U_END * DW)

# Arc-en-ciel dore de l'Art Bible §47.2 (7 cles, pastel tire vers l'or)
AURORA_KEYS = ["F0C85A", "F6C3A0", "EFB3C8", "CDB8EE", "A9D3F2", "B5E8CF", "F0C85A"]


def down(c):
    """Toile 2048 x 128 -> image 512 x 128 (moyenne de 4 colonnes)."""
    h, w, k = c.shape
    return c.reshape(h, w // 4, 4, k).mean(axis=2)


def wood(base, dark, light, seed, contrast=1.0):
    rng = np.random.default_rng(seed)
    X, Y = T.grid(DW, DH)
    c = T.canvas(DW, DH, base)
    warp = T.value_noise(DW, DH, 12, 3, rng, octaves=3)
    fine = T.value_noise(DW, DH, 200, 24, rng, octaves=2)
    v = Y / DH
    grain = np.sin((v * 9.0 + warp * 2.4) * 2 * math.pi)
    T.blend(c, np.clip(grain, 0, 1) ** 3 * 0.55 * contrast, dark)
    T.blend(c, np.clip(-grain, 0, 1) ** 4 * 0.35 * contrast, light)
    T.blend(c, (fine - 0.5) * 0.6 * contrast, dark, 0.35)
    return c


def lacquer(base, seed, grain=0.35):
    """Laque coloree sur bois : couleur pleine, veinage du bois a peine visible dessous, reflet doux le long du ski."""
    w = wood(base, "000000", "FFFFFF", seed, contrast=grain)
    c = T.canvas(DW, DH, base)
    T.blend(c, np.ones((DH, DW), np.float32) * 0.0, base)
    out = c * 0.55 + w * 0.45
    X, Y = T.grid(DW, DH)
    v = Y / DH
    sheen = np.exp(-((v - 0.22) / 0.10) ** 2) * 0.10
    T.blend(out, sheen, "FFFFFF")
    return out


def edges(c, X, Y, hexc, inset=3.0, width=2.2, double=False):
    for vy in (inset, DH - inset):
        T.stroke(c, X, Y, [(0, vy), (DW, vy)], width, hexc)
    if double:
        for vy in (inset + 5, DH - inset - 5):
            T.stroke(c, X, Y, [(0, vy), (DW, vy)], width * 0.6, hexc)


def ends(c, X, hexc, alpha=0.55):
    u = X / DW
    T.blend(c, np.clip(1 - u / 0.012, 0, 1) * alpha, hexc)
    T.blend(c, np.clip(1 - (1 - u) / 0.008, 0, 1) * alpha, hexc)


def star(c, X, Y, cx, cy, r_out, r_in, n, hexc, alpha=1.0, rot=0.0):
    pts = []
    for i in range(2 * n):
        rr = r_out if i % 2 == 0 else r_in
        a = rot + math.pi * i / n
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    m = T.poly_mask(X, Y, pts)
    T.blend(c, m, hexc, alpha)
    return m


def lane_mask(Y):
    return (((Y >= LANE_LO[0]) & (Y <= LANE_LO[1])) | ((Y >= LANE_HI[0]) & (Y <= LANE_HI[1]))).astype(np.float32)


def lane_centers():
    return ((LANE_LO[0] + LANE_LO[1]) / 2, (LANE_HI[0] + LANE_HI[1]) / 2)


# =========================================================================================================
def ski_rare():
    """Rare (bleu) : laque bleue sur bois, double filet creme sur les chants, flocons blancs dans les couloirs, grand flocon
    sur la spatule."""
    X, Y = T.grid(DW, DH)
    c = lacquer("3D74CC", 41)
    edges(c, X, Y, "E6DCC3", inset=3.0, width=2.6, double=True)
    for cy in lane_centers():
        for x in range(150, TIP_X - 60, 260):
            T.snowflake(c, X, Y, x, cy, 11.0, 2.0, "F4F7FB", 0.95, rot=math.pi / 6)
    T.snowflake(c, X, Y, TIP_X + 70, DH / 2, 42.0, 4.0, "F4F7FB", 1.0, rot=math.pi / 6)
    ends(c, X, "1F3E78")
    return down(c), None, None


def volute(c, X, Y, x0, cy, s, hexc, flip=1):
    """Volute de fer forge : S couche le long du ski (deux spirales)."""
    pts = []
    for k in range(40):
        t = k / 39
        a = t * 2.6 * math.pi
        r = s * (1 - 0.75 * t)
        pts.append((x0 - r * math.cos(a) * 1.3, cy + flip * r * math.sin(a)))
    T.stroke(c, X, Y, pts, 2.4, hexc)
    pts2 = [(x0 + (x0 - px) * 0 + (px - x0) * -1 + 2 * s * 1.3, 2 * cy - py) for px, py in pts]
    T.stroke(c, X, Y, pts2, 2.4, hexc)
    T.stroke(c, X, Y, [(x0, cy), (x0 + 2 * s * 1.3, cy)], 2.0, hexc)


def ski_epic():
    """Epique (violet) : laque violette profonde, filets de laiton, volutes de fer forge noir dans les couloirs (le fer
    forge est la signature Epique de l'Art Bible §55), rose des vents de laiton sur la spatule."""
    X, Y = T.grid(DW, DH)
    c = lacquer("7440AE", 53)
    edges(c, X, Y, "C9A46A", inset=3.0, width=2.8, double=True)
    for i, cy in enumerate(lane_centers()):
        for x in range(120, TIP_X - 120, 300):
            volute(c, X, Y, x, cy, 12.0, "1E1A22", flip=1 if i == 0 else -1)
            T.disc(c, X, Y, x + 168, cy, 4.0, "C9A46A")
    cx, cy = TIP_X + 70, DH / 2
    star(c, X, Y, cx, cy, 44, 9, 4, "C9A46A", rot=math.pi / 4)
    star(c, X, Y, cx, cy, 30, 7, 4, "E0C48C", rot=0.0)
    T.disc(c, X, Y, cx, cy, 6, "1E1A22")
    ends(c, X, "3A1F57")
    return down(c), None, None


def ski_legendary():
    """Legendaire (or brillant) : bois miel verni, couloirs a la feuille d'or gravee d'etoiles, chants dores, soleil d'or
    sur la spatule. Metal = 1 sur l'or ; rugosite 0,22 sur l'or, 0,42 sur le bois."""
    X, Y = T.grid(DW, DH)
    c = wood("D29A55", "8F5A2A", "E8B977", 61)
    gold = T.canvas(DW, DH, "E2B03C")
    rng = np.random.default_rng(7)
    leaf = T.value_noise(DW, DH, 120, 10, rng, octaves=2)
    T.blend(gold, (leaf - 0.5) * 0.5, "B9852A", 0.8)
    T.blend(gold, np.clip(leaf - 0.62, 0, 1) * 1.6, "FFE6A0", 0.9)
    m = lane_mask(Y)
    for vy in (1.5, DH - 1.5):
        m = np.maximum(m, np.clip(1 - np.abs(Y - vy) / 2.2, 0, 1))
    tip = (X > TIP_X + 6).astype(np.float32)
    ms = np.zeros((DH, DW), np.float32)
    cx, cy = TIP_X + 70, DH / 2
    ms = np.maximum(ms, star(np.zeros_like(c), X, Y, cx, cy, 50, 20, 8, "FFFFFF"))
    m = np.clip(m + ms * tip, 0, 1)
    c = c * (1 - m[..., None]) + gold * m[..., None]
    # gravures : etoiles a 5 branches, plus sombres, tous les 128 px dans les couloirs
    for cyl in lane_centers():
        for x in range(90, TIP_X - 40, 128):
            star(c, X, Y, x, cyl, 12, 5, 5, "9C6E1E", 0.85, rot=math.pi / 2)
    T.disc(c, X, Y, cx, cy, 8, "9C6E1E")
    ends(c, X, "6E4520")
    metal = m
    rough = 0.42 * (1 - m) + 0.22 * m
    return down(c), down(np.repeat(metal[..., None], 3, axis=2)), down(np.repeat(rough[..., None], 3, axis=2))


def flame(c, X, Y, x0, cy, L, H, hexc, flip=1, alpha=1.0):
    """Langue de flamme couchee le long du ski (part du talon, pointe vers la spatule)."""
    pts = []
    n = 24
    for k in range(n + 1):
        t = k / n
        w = H * math.sin(math.pi * t) ** 0.8 * (1 - 0.55 * t)
        pts.append((x0 + L * t, cy + flip * (w * 0.5 + 0.25 * H * math.sin(2.5 * math.pi * t) * t)))
    for k in range(n, -1, -1):
        t = k / n
        w = H * math.sin(math.pi * t) ** 0.8 * (1 - 0.55 * t)
        pts.append((x0 + L * t, cy - flip * (w * 0.5 - 0.25 * H * math.sin(2.5 * math.pi * t) * t)))
    m = T.poly_mask(X, Y, pts)
    T.blend(c, m, hexc, alpha)
    return m


def ski_mythic():
    """Mythique (rouge brillant) : laque rouge profond, langues de flamme d'or a coeur braise qui montent du talon dans les
    couloirs, spatule en degrade braise (#E8343F -> #FF7A5C) avec une flamme d'or. Metal = 1 sur l'or ; laque tres
    brillante (rugosite 0,18), or 0,2."""
    X, Y = T.grid(DW, DH)
    c = lacquer("A81E2A", 71, grain=0.25)
    u = X / DW
    T.blend(c, np.clip((u - 0.80) / 0.20, 0, 1) * 0.85, "E8343F")
    T.blend(c, np.clip((u - 0.93) / 0.07, 0, 1) * 0.7, "FF7A5C")
    mg = np.zeros((DH, DW), np.float32)
    for i, cy in enumerate(lane_centers()):
        flip = 1 if i == 0 else -1
        for k, x0 in enumerate(range(20, TIP_X - 300, 210)):
            L = 300 - 40 * (k % 2)
            mg = np.maximum(mg, flame(c, X, Y, x0, cy, L, 34, "E2B03C", flip))
            flame(c, X, Y, x0 + 20, cy, L * 0.62, 16, "FF7A5C", flip, 0.95)
    edges(c, X, Y, "E2B03C", inset=2.0, width=2.6)
    for vy in (2.0, DH - 2.0):
        mg = np.maximum(mg, np.clip(1 - np.abs(Y - vy) / 1.8, 0, 1))
    cx = TIP_X + 30
    mg = np.maximum(mg, flame(c, X, Y, cx, DH / 2, 110, 70, "E2B03C", 1))
    flame(c, X, Y, cx + 14, DH / 2, 70, 34, "FFB65C", 1)
    ends(c, X, "4A0A10")
    metal = mg
    rough = 0.18 * (1 - mg) + 0.20 * mg
    return down(c), down(np.repeat(metal[..., None], 3, axis=2)), down(np.repeat(rough[..., None], 3, axis=2))


def ski_divine():
    """Divin (arc-en-ciel dore) : nacre creme, degrade pastel des 7 cles de l'aurore le long du ski, rayons d'or fins qui
    partent de la fixation, filets d'or, soleil de cristal sur la spatule. Metal = 1 sur l'or ; nacre 0,28, or 0,2."""
    X, Y = T.grid(DW, DH)
    c = T.canvas(DW, DH, "F3EBD8")
    u = X / DW
    keys = [T.hexf(h) for h in AURORA_KEYS]
    pos = np.linspace(0.0, 1.0, len(keys))
    grad = np.zeros((DH, DW, 3), np.float32)
    for ch in range(3):
        grad[..., ch] = np.interp(u, pos, [k[ch] for k in keys])
    lanes = lane_mask(Y)
    soft = np.clip(lanes * 0.85 + 0.25, 0, 1)
    c = c * (1 - soft[..., None] * 0.75) + grad * soft[..., None] * 0.75
    rng = np.random.default_rng(91)
    pearl = T.value_noise(DW, DH, 90, 8, rng, octaves=3)
    T.blend(c, np.clip(pearl - 0.55, 0, 1) * 1.2, "FFFFFF", 0.6)
    mg = np.zeros((DH, DW), np.float32)
    # rayons d'or : lignes fines inclinees qui partent de la fixation (u ~ 0,45) vers le talon et la spatule
    xb = 0.45 * DW
    for i, cy in enumerate(lane_centers()):
        for k in range(-7, 8):
            if k == 0:
                continue
            x1 = xb + k * 120
            pts = [(xb + k * 20, DH / 2 + (cy - DH / 2) * 0.55), (x1, cy + (cy - DH / 2) * 0.35)]
            mk = np.zeros((DH, DW, 3), np.float32)
            T.stroke(mk, X, Y, pts, 1.8, "FFFFFF")
            mg = np.maximum(mg, mk[..., 0])
        for x in range(160, TIP_X - 40, 192):
            mg = np.maximum(mg, star(np.zeros_like(c), X, Y, x, cy, 9, 3.5, 4, "FFFFFF"))
    for vy in (2.0, DH - 2.0):
        mg = np.maximum(mg, np.clip(1 - np.abs(Y - vy) / 1.8, 0, 1))
    cx, cy = TIP_X + 70, DH / 2
    sun = star(np.zeros_like(c), X, Y, cx, cy, 52, 18, 12, "FFFFFF")
    mg = np.maximum(mg, sun)
    gold = T.canvas(DW, DH, "E9BF52")
    T.blend(gold, np.clip(pearl - 0.5, 0, 1) * 1.5, "FFE6A0", 0.8)
    c = c * (1 - mg[..., None]) + gold * mg[..., None]
    # coeur de cristal du soleil : les 7 cles en anneaux concentriques
    for i, h in enumerate(AURORA_KEYS[:-1]):
        T.disc(c, X, Y, cx, cy, 15 - i * 2.0, h)
    T.disc(c, X, Y, cx, cy, 3.0, "FFFFFF")
    ends(c, X, "B58B3A", 0.4)
    metal = mg * (1 - (np.hypot(X - cx, Y - cy) < 15).astype(np.float32))
    rough = 0.28 * (1 - mg) + 0.20 * mg
    return down(c), down(np.repeat(metal[..., None], 3, axis=2)), down(np.repeat(rough[..., None], 3, axis=2))


SKINS = [
    ("Rare", ski_rare),
    ("Epic", ski_epic),
    ("Legendary", ski_legendary),
    ("Mythic", ski_mythic),
    ("Divine", ski_divine),
]


# =========================================================================================================
def powder_trail():
    """Ruban de poudreuse (Trail) : 256 x 64, blanc, alpha = bande douce et granuleuse (u = longueur de la trainee)."""
    w, h = 256, 64
    X, Y = T.grid(w, h)
    rng = np.random.default_rng(5)
    v = (Y / h - 0.5) * 2
    clump = T.value_noise(w, h, 16, 4, rng, octaves=3)
    grain = T.value_noise(w, h, 96, 24, rng, octaves=2)
    edge = np.exp(-(v / (0.55 + 0.25 * clump)) ** 2)
    a = edge * (0.55 + 0.45 * clump) * (0.75 + 0.25 * grain)
    flakes = (T.value_noise(w, h, 128, 32, rng) > 0.80).astype(np.float32) * edge
    a = np.clip(a + flakes * 0.35, 0, 1)
    c = np.ones((h, w, 4), np.float32)
    c[..., :3] = 1.0
    c[..., 3] = a
    return c


def crystal_shard():
    """Eclat de cristal : etoile a 4 branches fines + losange central + halo doux, blanc sur fond transparent."""
    w = h = 128
    X, Y = T.grid(w, h)
    cx = cy = 64
    r = np.hypot(X - cx, Y - cy)
    ax, ay = np.abs(X - cx), np.abs(Y - cy)
    spikes = np.maximum(np.exp(-ay / 1.6) * np.clip(1 - ax / 60, 0, 1), np.exp(-ax / 1.6) * np.clip(1 - ay / 60, 0, 1))
    diag = np.maximum(np.exp(-np.abs((X - cx) - (Y - cy)) / 1.4), np.exp(-np.abs((X - cx) + (Y - cy)) / 1.4))
    diag = diag * np.clip(1 - r / 30, 0, 1) * 0.6
    gem = np.clip(1 - (ax + ay) / 13, 0, 1) ** 0.6
    halo = np.exp(-(r / 18) ** 2) * 0.45
    a = np.clip(np.maximum.reduce([spikes, diag, gem, halo]), 0, 1)
    c = np.ones((h, w, 4), np.float32)
    c[..., 3] = a
    return c
