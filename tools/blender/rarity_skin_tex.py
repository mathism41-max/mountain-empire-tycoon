# rarity_skin_tex.py : textures de rarete (DEC-149, DEC-150, DEC-154, DEC-148 A5), dessinees en numpy pur.
# Proprietaire : art-blender-artist. Aucune image exterieure, aucune IA, rien de copie d'un autre jeu : tout est calcule
# ici (bruits, Voronoi, traits). Style : planches du createur docs/reports/raretes-reference-2026-12-11/ (references
# de style seulement).
#
# Lancement (Python 3 avec numpy, Blender inutile) :
#   python tools/blender/rarity_skin_tex.py [groupes...]      groupes : fx skis board luge snowmob (defaut : tous)
# Sorties :
#   assets/textures/fx/MET_FX_*.png            images d'effets (particules, Beam, Trail, Texture qui defile)
#   assets/textures/skis/MET_SkiTop_Wood*.png  dessus des skis en bois (UV de MET_Skis_Emile_SkiTop, 512 x 128)
#   assets/textures/glisse/MET_BoardTop_*.png  dessus du snowboard (UV de MET_Glisse_Snowboard_A_BoardTop, 1024 x 256)
#   assets/textures/glisse/MET_Luge_*.png      bois de la luge (MET_Glisse_Luge_A_Primary, UV boite : 1 tuile = 2 m)
#   assets/textures/vehicles/MET_Snowmob_*.png carrosserie de la motoneige (MET_Vehicle_Snowmobile_Red, 1 tuile = 2 m)
#   assets/textures/rarity_skins.json          liste des images et reglages (pour la fiche et le code)
import json
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rarity_tex_lib as L  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
TEX = os.path.join(ROOT, "assets", "textures")
OUTLINES = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "rarity_uv_outlines.json")))
F = np.float32
MANIFEST = {}


def out(rel, arr, group, use):
    path = os.path.join(TEX, rel)
    w, h = L.save_png(arr, path)
    MANIFEST.setdefault(group, []).append({"file": "assets/textures/" + rel.replace("\\", "/"), "size": [w, h], "use": use})
    print(f"TEX {rel} {w}x{h}", flush=True)


def rgba(rgb, a):
    return np.concatenate([rgb, np.asarray(a, F)[..., None]], -1)


# ================================================================================================= FX
def fx_lava():
    """Fissures de lave du Mythique : se raccorde dans les 2 sens (Beam/Trail en Wrap, Texture dont l'Offset defile)."""
    W, H = 1024, 512
    rng = np.random.default_rng(1401)
    U, V = L.grid(W, H)
    main = L.cracks(U, V, rng, 16, W, H, 7.0, warp=0.05, breakup=0.30, cells=4)
    fine = L.cracks(U, V, rng, 64, W, H, 2.6, warp=0.03, breakup=0.52, cells=8)
    c = np.maximum(main, fine * 0.75)
    glow = L.blur(c, 7.0)
    glow2 = L.blur(c, 18.0)
    heat = np.clip(c * 1.05 + glow * 0.35, 0, 1)
    flow = L.fbm(U, V, 4, 2, rng, 3)
    heat = np.clip(heat * (0.85 + 0.3 * flow), 0, 1)
    col = L.ramp(heat, [(0.0, "6E1006"), (0.22, "B82A14"), (0.45, "F2561A"), (0.7, "FFA436"), (0.9, "FFE08A"), (1.0, "FFF6D8")])
    a = np.clip(c * 1.2 + glow * 1.1 + glow2 * 0.55, 0, 1)
    out("fx/MET_FX_LavaCracks.png", rgba(col, a), "fx",
        "Mythique : fissures de lave qui defilent (Beam/Trail TextureMode Wrap, ou Texture sur une face dont OffsetStudsV "
        "avance). Pre-coloree : Color blanc.")


def disc_stroke(X, Y, pts, radii):
    a = np.zeros(X.shape, F)
    for (x, y), r in zip(pts, radii):
        a = np.maximum(a, np.exp(-((X - x) ** 2 + (Y - y) ** 2) / (r * r)))
    return a


def fx_wisp():
    """Volute violette de l'Epique (particule) : volute de fumee lumineuse qui s'enroule, blanche (teinte par Color)."""
    W = H = 512
    rng = np.random.default_rng(1402)
    U, V = L.grid(W, H)
    X, Y = U, V
    line = np.zeros(U.shape, F)
    # volutes des planches : fils de lumiere fins qui s'enroulent (du coeur vers l'exterieur, puis s'effacent), un
    # brin principal et un brin plus fin decale ; halo doux autour
    for (cx, cy, k0, turns, wmax, op_max, ph) in [(0.54, 0.52, 0.040, 2.9, 0.011, 1.0, 0.0),
                                                   (0.52, 0.49, 0.050, 2.2, 0.006, 0.7, 1.1)]:
        n = 420
        for i in range(n):
            t = i / (n - 1)
            th = 0.3 + t * turns * math.pi
            r = k0 * math.exp(0.21 * th)
            x = cx + r * math.cos(th + ph)
            y = cy + r * math.sin(th + ph) * 0.9
            w = 0.003 + wmax * math.sin(min(t, 0.999) * math.pi) ** 0.7
            op = op_max * L.smoothstep(0.0, 0.10, t) * (1.0 - L.smoothstep(0.72, 1.0, t))
            line = np.maximum(line, op * np.exp(-((X - x) ** 2 + (Y - y) ** 2) / (w * w)))
    glow = L.blur(line, 7.0, wrap=False)
    haze = L.blur(line, 22.0, wrap=False)
    smoke = L.fbm(U, V, 7, 7, rng, 4)
    a = np.clip(line + glow * 1.6 + haze * 1.4, 0, 1) * (0.75 + 0.35 * smoke)
    core = np.clip(line, 0, 1)
    r = np.hypot(U - 0.5, V - 0.5)
    a = np.clip(a, 0, 1) * L.smoothstep(0.5, 0.40, r)
    col = L.mix(L.fill(a.shape, "F4ECFF"), L.fill(a.shape, "FFFFFF"), np.clip(core, 0, 1))
    out("fx/MET_FX_VioletWisp.png", rgba(col, a), "fx",
        "Epique : volute de lumiere (ParticleEmitter, Rotation au hasard). Blanche : teinte violette par Color.")


def fx_wisp_ribbon():
    """Rubans de volutes de l'Epique (Beam enroule autour de l'objet, comme les rubans d'aurore du Divin)."""
    W, H = 1024, 256
    rng = np.random.default_rng(1403)
    U, V = L.grid(W, H)
    a = np.zeros(U.shape, F)
    strands = [(1, 0.16, 0.0, 3, 0.04, 0.055), (2, 0.12, 1.3, 5, 0.03, 0.035), (1, 0.20, 2.6, 4, 0.02, 0.025),
               (3, 0.08, 0.7, 7, 0.02, 0.02)]
    for f, A, ph, f2, B, w in strands:
        vc = 0.5 + A * np.sin(2 * math.pi * f * U + ph) + B * np.sin(2 * math.pi * f2 * U + ph * 2)
        th = w * (0.55 + 0.45 * np.sin(2 * math.pi * (f + 1) * U + ph * 3))
        s = np.exp(-((V - vc) / th) ** 2)
        s *= 0.55 + 0.45 * L.fbm(U, V, 8, 2, rng, 3)
        a = 1 - (1 - a) * (1 - s)
    glow = L.blur(a, 6.0)
    a = np.clip(a + glow * 0.6, 0, 1) * L.smoothstep(0.0, 0.12, V) * L.smoothstep(1.0, 0.88, V)
    col = L.fill(a.shape, "FFFFFF")
    out("fx/MET_FX_WispRibbon.png", rgba(col, a), "fx",
        "Epique : rubans de volutes (Beam entre 2 reperes, CurveSize en S, TextureMode Wrap, defile). Blanc : teinte par Color.")


def wrap_segs(segs, W):
    res = []
    for s in segs:
        for k in (-W, 0, W):
            res.append(((s[0][0] + k, s[0][1]), (s[1][0] + k, s[1][1]), s[2]))
    return res


def fx_frost_lace():
    """Filet de givre du Rare : fil de glace qui ondule, petites branches de givre et eclats (Beam ou Trail)."""
    W, H = 1024, 256
    rng = np.random.default_rng(1404)
    X = (np.arange(W, dtype=F) + 0.5)[None, :].repeat(H, 0)
    Y = (np.arange(H, dtype=F) + 0.5)[:, None].repeat(W, 1)
    U = X / W
    vc = (0.5 + 0.07 * np.sin(2 * math.pi * 2 * U + 0.6) + 0.025 * np.sin(2 * math.pi * 5 * U)) * H
    d0 = np.abs(Y - vc)
    core = np.exp(-(d0 / 1.8) ** 2)
    glow = np.exp(-(d0 / 9.0) ** 2) * 0.35 + np.exp(-(d0 / 26.0) ** 2) * 0.12

    def vc_at(x):
        u = x / W
        return (0.5 + 0.07 * math.sin(2 * math.pi * 2 * u + 0.6) + 0.025 * math.sin(2 * math.pi * 5 * u)) * H

    segs = []
    for i in range(46):
        x = rng.random() * W
        y = vc_at(x)
        side = 1 if rng.random() < 0.5 else -1
        ang = math.radians(rng.uniform(30, 62)) * (1 if rng.random() < 0.5 else -1)
        ln = rng.uniform(9, 30)
        dx, dy = math.cos(ang) * ln, math.sin(ang) * ln * side
        x1, y1 = x + dx, y + dy
        segs.append(((x, y), (x1, y1), 1.15))
        for k in range(1, 4):  # aiguilles de givre le long de la branche
            t = k / 4
            px, py = x + dx * t, y + dy * t
            ln2 = ln * 0.35 * (1 - t * 0.5)
            for sgn in (-1, 1):
                a2 = math.atan2(dy, dx) + sgn * math.radians(50)
                segs.append(((px, py), (px + math.cos(a2) * ln2, py + math.sin(a2) * ln2), 0.8))
    br = np.zeros(X.shape, F)
    for (x0, y0), (x1, y1), wdt in wrap_segs(segs, W):
        if max(x0, x1) < -40 or min(x0, x1) > W + 40:
            continue
        d = L.seg_dist(X, Y, x0, y0, x1, y1)
        br = np.maximum(br, np.exp(-(d / wdt) ** 2))
    sp = np.zeros(X.shape, F)
    for i in range(26):
        x = rng.random() * W
        y = vc_at(x) + rng.normal(0, 22)
        s = rng.uniform(3.5, 8.0)
        for k in (-W, 0, W):
            dx = X - (x + k)
            if abs(x + k - W / 2) > W / 2 + 20:
                continue
            sp = np.maximum(sp, L.star4(dx, Y - y, s) + np.exp(-(dx ** 2 + (Y - y) ** 2) / (s * 0.6) ** 2) * 0.6)
    a = np.clip(core + br * 0.9 + glow + sp, 0, 1)
    a = L.blur(a, 0.6) * L.smoothstep(0.0, 0.08, Y / H) * L.smoothstep(1.0, 0.92, Y / H)
    col = L.mix(L.fill(a.shape, "E8F6FF"), L.fill(a.shape, "FFFFFF"), np.clip(core + sp, 0, 1))
    out("fx/MET_FX_FrostLace.png", rgba(col, np.clip(a, 0, 1)), "fx",
        "Rare : filet de givre (Beam courbe entre la spatule et le talon, ou Trail). Presque blanc : teinte bleu glacier par Color.")


def fx_halo():
    """Halo doux des compagnons : lueur ronde, bord de bulle leger (planche du renard polaire)."""
    W = H = 512
    rng = np.random.default_rng(1405)
    U, V = L.grid(W, H)
    dx, dy = U - 0.5, V - 0.5
    r = np.hypot(dx, dy) / 0.5
    th = np.arctan2(dy, dx)
    wob = L.fbm((th / (2 * math.pi)) % 1.0, np.zeros_like(th) + 0.5, 12, 1, rng, 3)
    rim = np.exp(-((r - (0.80 + 0.03 * (wob - 0.5))) / 0.085) ** 2) * (0.25 + 0.15 * wob)
    a = 0.50 * np.exp(-(r / 0.62) ** 2) + rim
    a *= L.smoothstep(1.0, 0.86, r)
    col = L.fill(a.shape, "FFFFFF")
    out("fx/MET_FX_CompanionHalo.png", rgba(col, np.clip(a, 0, 1)), "fx",
        "Compagnons : halo doux derriere l'animal (ParticleEmitter LockedToPart, 1 particule, ou BillboardGui). Blanc : teinte par rarete.")


def fx_gold_trail():
    """A5 (VIP plus fourni) : traînee doree, ruban d'or a paillettes et etoiles (Trail)."""
    W, H = 1024, 256
    rng = np.random.default_rng(1406)
    U, V = L.grid(W, H)
    X, Y = U * W, V * H
    core = np.exp(-((V - 0.5) / 0.20) ** 2)
    streak = L.fbm(U, V, 4, 40, rng, 3)
    band = core * (0.45 + 0.7 * L.smoothstep(0.35, 0.75, streak))
    glit = (rng.random(U.shape) > 0.994).astype(F) * np.exp(-((V - 0.5) / 0.28) ** 2)
    glit = np.clip(L.blur(glit, 0.8) * 6.0, 0, 1)
    sp = np.zeros(U.shape, F)
    for i in range(30):
        x = rng.random() * W
        y = H * (0.5 + rng.normal(0, 0.17))
        s = rng.uniform(4, 11)
        for k in (-W, 0, W):
            if abs(x + k - W / 2) > W / 2 + 15:
                continue
            ddx = X - (x + k)
            sp = np.maximum(sp, L.star4(ddx, Y - y, s) + np.exp(-(ddx ** 2 + (Y - y) ** 2) / (s * 0.5) ** 2) * 0.7)
    inten = np.clip(band + glit * 0.8 + sp, 0, 1)
    col = L.ramp(inten, [(0.0, "B07A1C"), (0.35, "E4AE3A"), (0.65, "F6CF62"), (0.88, "FFEDB0"), (1.0, "FFFFFF")])
    a = np.clip(band * 1.1 + glit + sp, 0, 1) * L.smoothstep(0.0, 0.1, V) * L.smoothstep(1.0, 0.9, V)
    out("fx/MET_FX_GoldTrail.png", rgba(col, a), "fx",
        "A5 VIP : traînee doree (Trail entre 2 reperes des skis ou de la planche). Pre-coloree : Color blanc.")


# ================================================================================================= bois et matieres
def wood_u(U, V, rng, rings, warp_amp=0.6, cells=(3, 2)):
    """Veinage le long de u (lignes de v constant) : renvoie (cernes -1..1, fibres 0..1)."""
    warp = L.fbm(U, V, cells[0], cells[1], rng, 3) - 0.5
    g = np.sin((V * rings + warp * warp_amp * rings * 0.25) * 2 * math.pi)
    fib = L.fbm(U, V, 6, 48, rng, 3)
    return g, fib


def wood_color(U, V, rng, base, dark, light, rings=5.0, contrast=1.0):
    g, fib = wood_u(U, V, rng, rings)
    c = L.fill(U.shape, base)
    c = L.mix(c, L.fill(U.shape, dark), np.clip(g, 0, 1) ** 3 * 0.55 * contrast)
    c = L.mix(c, L.fill(U.shape, light), np.clip(-g, 0, 1) ** 4 * 0.30 * contrast)
    c = L.mix(c, L.fill(U.shape, dark), np.clip(fib - 0.5, 0, 1) * 0.9 * contrast)
    return c, g, fib


# ================================================================================================= skis en bois
SKI_W, SKI_H, SKI_K = 2048, 128, 4


def ski_fields():
    inside, dist = L.outline_fields(OUTLINES["SkiTop"], SKI_W, SKI_H)
    U, V = L.grid(SKI_W, SKI_H)
    return U, V, inside, dist


def ski_save(name, maps, desc, mode):
    files = {}
    for k, arr in maps.items():
        suffix = "" if k == "Color" else "_" + k
        img = L.down_cols(arr, SKI_K)
        rel = f"skis/MET_SkiTop_{name}{suffix}.png"
        out(rel, img, "skis", f"{desc} ({k})")
        files[k] = "assets/textures/" + rel
    return files


def ski_edge_glow(dist, inside, hexc, inset=2.5, width=4.0, glow=10.0):
    line = L.line_mask(dist - inset, width, 1.2) * inside
    halo = np.exp(-np.clip(dist - inset - width * 0.5, 0, None) / glow) * inside * 0.45
    return line, halo


def skis_family():
    U, V, inside, dist = ski_fields()
    rng = np.random.default_rng(1500)
    shape = U.shape
    tip = L.smoothstep(0.78, 0.90, U)
    res = {}

    # --- Rare : bois naturel, liseré bleu glacier, givre fin pres des chants
    c, g, fib = wood_color(U, V, rng, "8A5733", "4E2E18", "B58256", rings=4.0)
    line, halo = ski_edge_glow(dist, inside, "8FD3FF")
    rime = (L.fbm(U, V, 160, 12, rng, 2) > 0.62) * np.exp(-np.clip(dist - 6, 0, None) / 7.0) * 0.55 * inside
    c = L.mix(c, L.fill(shape, "A9DBFF"), halo * 0.55)
    c = L.mix(c, L.fill(shape, "E8F7FF"), rime)
    c = L.mix(c, L.fill(shape, "9EDCFF"), line)
    res["Rare"] = (ski_save("WoodRare", {"Color": c}, "Skis en bois Rare : bois naturel, liseré bleu glacier, givre", "TextureID"),
                   {"color": "6E4428", "material": "Wood"}, "TextureID")

    # --- Epique : bois a peine teinte de violet, néon violet, double filet, volute a la spatule
    c, g, fib = wood_color(U, V, rng, "84553A", "4A2A22", "B08A70", rings=4.0)
    c = L.mix(c, L.fill(shape, "8C5CB8"), 0.14)
    line, halo = ski_edge_glow(dist, inside, "C77DFF")
    filet = L.line_mask(dist - 11.0, 1.6, 0.9) * inside * (1 - tip)
    X, Y = U * SKI_W, V * SKI_H
    vol = []
    for side in (-1, 1):  # deux volutes gravees qui s'enroulent vers la spatule
        pts = []
        for i in range(120):
            t = i / 119
            th = t * 2.6 * math.pi
            r = 26 * math.exp(-0.28 * th)
            pts.append((0.865 * SKI_W - r * math.cos(th) * 2.2 - 40 * (1 - t), 64 + side * (18 + r * math.sin(th) * 0.9)))
        vol.append(L.line_mask(L.polyline_dist(X, Y, pts), 2.2, 0.9))
    vol = np.maximum(vol[0], vol[1]) * inside
    c = L.mix(c, L.fill(shape, "B98AE6"), halo * 0.6)
    c = L.mix(c, L.fill(shape, "D7A8FF"), np.maximum(filet, vol) * 0.85)
    c = L.mix(c, L.fill(shape, "E2B8FF"), line)
    res["Epic"] = (ski_save("WoodEpic", {"Color": c}, "Skis en bois Epique : bois teinte violette, néon violet, volutes", "TextureID"),
                   {"color": "7A4FA8", "material": "SmoothPlastic"}, "TextureID")

    # --- Legendaire : bois dore (feuille d'or sur le veinage), chants d'or poli, etoiles a 4 branches gravees
    c, g, fib = wood_color(U, V, rng, "C9963A", "8A5A1E", "F2D27A", rings=4.0, contrast=0.8)
    line, halo = ski_edge_glow(dist, inside, "FFD86B", inset=2.0, width=6.0)
    stars = np.zeros(shape, F)
    srng = np.random.default_rng(1510)
    for i in range(9):
        x = SKI_W * (0.08 + 0.82 * i / 8 + srng.uniform(-0.02, 0.02))
        y = SKI_H * (0.5 + srng.choice([-1, 1]) * srng.uniform(0.18, 0.26))
        stars = np.maximum(stars, L.star4(X - x, Y - y, srng.uniform(7, 11)))
    stars *= inside
    c = L.mix(c, L.fill(shape, "FFE7A0"), stars * 0.9)
    c = L.mix(c, L.fill(shape, "F3C451"), line)
    metal = np.clip(0.78 - np.clip(g, 0, 1) ** 3 * 0.35 + line * 0.3, 0, 1) * inside
    metal = np.maximum(metal, stars * 0.95)
    rough = np.clip(0.34 + (fib - 0.5) * 0.25 + np.clip(g, 0, 1) ** 3 * 0.15 - line * 0.2 - stars * 0.15, 0.08, 1)
    res["Legendary"] = (ski_save("WoodLegendary", {"Color": c, "Metal": metal, "Rough": rough},
                                 "Skis en bois Legendaire : bois dore, chants d'or, etoiles", "SurfaceAppearance"),
                        {"color": "E2B03C", "material": "Metal"}, "SurfaceAppearance")

    # --- Mythique : bois brule, fissures de lave le long du ski, chants de braise
    c, g, fib = wood_color(U, V, rng, "3A2216", "1A0F0A", "5A3424", rings=4.0)
    char = L.fbm(U, V, 40, 6, rng, 4)
    c = L.mix(c, L.fill(shape, "120B08"), L.smoothstep(0.45, 0.75, char) * 0.6)
    lava = L.cracks(U, V, np.random.default_rng(1520), 26, SKI_W * 0.45, SKI_H, 4.5, warp=0.03, breakup=0.25,
                    wrap=False, cells=5)
    lava *= inside * L.smoothstep(2.0, 6.0, dist)
    lglow = L.blur(lava, 3.0, wrap=False) * inside
    edge = L.line_mask(dist - 2.0, 3.0, 1.0) * inside
    heat = np.clip(lava + lglow * 0.5, 0, 1)
    c = L.mix(c, L.fill(shape, "8A1E0E"), np.clip(lglow * 1.4, 0, 1) * 0.7)
    c = L.mix(c, L.ramp(heat, [(0, "C2381A"), (0.5, "FF7A2A"), (0.85, "FFC060"), (1, "FFF0B0")]), np.clip(lava * 1.3, 0, 1))
    c = L.mix(c, L.fill(shape, "FF8A3C"), edge * 0.9)
    rough = np.clip(0.86 - (fib - 0.5) * 0.2 - lava * 0.45 - edge * 0.3, 0.2, 1)
    emis = np.clip(lava * 1.2 + lglow * 0.4 + edge * 0.8, 0, 1)
    res["Mythic"] = (ski_save("WoodMythic", {"Color": c, "Rough": rough, "Emissive": emis},
                              "Skis en bois Mythique : bois brule, fissures de lave, chants de braise", "SurfaceAppearance"),
                     {"color": "FF7A2A", "material": "Neon"}, "SurfaceAppearance")

    # --- Divin : ivoire nacre et or pale ; ZONE COULEUR = 2 filets inscrits + embleme de spatule (alpha < 1)
    c, g, fib = wood_color(U, V, rng, "F1E7D2", "D9C6A0", "FFFBF0", rings=4.0, contrast=0.45)
    nacre = L.fbm(U, V, 10, 3, rng, 3)
    c = L.mix(c, L.fill(shape, "F6E2EE"), L.smoothstep(0.55, 0.75, nacre) * 0.35)
    c = L.mix(c, L.fill(shape, "E2F3EC"), L.smoothstep(0.55, 0.75, 1 - nacre) * 0.35)
    gold = L.line_mask(dist - 2.0, 5.0, 1.0) * inside
    zone_line = L.line_mask(dist - 12.0, 5.0, 1.2) * inside * (1 - tip * 0.0)
    # embleme : goutte d'aurore sur la spatule
    ex, ey = 0.90 * SKI_W, 64.0
    dd = np.hypot((X - ex) / 2.4, (Y - ey))
    drop = L.smoothstep(26.0, 20.0, dd + np.clip(ex - X, 0, None) * 0.08) * inside
    zone = np.clip(zone_line + drop, 0, 1)
    ring = L.line_mask(np.abs(dd + np.clip(ex - X, 0, None) * 0.08 - 23.0), 3.0, 1.0) * inside
    gold = np.clip(gold + ring, 0, 1)
    c = L.mix(c, L.fill(shape, "F3DFA0"), gold)
    alpha = 1.0 - zone * 0.82
    color = rgba(L.mix(c, L.fill(shape, "FFFFFF"), zone * 0.5), alpha)
    metal = np.clip(gold * 1.0 + 0.05, 0, 1)
    rough = np.clip(0.30 - gold * 0.12 + (fib - 0.5) * 0.08, 0.1, 1)
    emis = np.clip(zone * 0.9 + gold * 0.35, 0, 1)
    res["Divine"] = (ski_save("WoodDivine", {"Color": color, "Metal": metal, "Rough": rough, "Emissive": emis},
                              "Skis en bois Divin : ivoire nacre, or pale, zone couleur (alpha)", "SurfaceAppearance"),
                     {"color": "FFF6E6", "material": "Neon", "cycle": "AuroraColors"}, "SurfaceAppearance")
    return res


# ================================================================================================= snowboard
B_W, B_H = 1024, 256


def board_family():
    inside, dist = L.outline_fields(OUTLINES["BoardTop"], B_W, B_H)
    U, V = L.grid(B_W, B_H)
    X, Y = U * B_W, V * B_H
    rng = np.random.default_rng(1600)
    shape = U.shape
    planks = [0.25, 0.5, 0.75]

    def seams():
        s = np.zeros(shape, F)
        for p in planks:
            vv = p + 0.004 * np.sin(U * 9.0)
            s = np.maximum(s, np.exp(-((V - vv) * B_H / 1.1) ** 2))
        return s * inside

    def pine(base, dark, light, contrast=1.0):
        c = L.fill(shape, base)
        for i, (v0, v1) in enumerate(zip([0.0] + planks, planks + [1.0])):
            m = ((V >= v0) & (V < v1)).astype(F)
            prng = np.random.default_rng(1610 + i)
            ci, g, fib = wood_color(U, V, prng, base, dark, light, rings=3.0 + i * 0.7, contrast=contrast)
            tone = 0.92 + 0.16 * prng.random()
            c = np.where(m[..., None] > 0, ci * tone, c)
        return c

    def inset(off, w):
        return L.line_mask(dist - off, w, 1.0) * inside

    res = {}

    def save(name, maps, desc):
        files = {}
        for k, arr in maps.items():
            suffix = "" if k == "Color" else "_" + k
            rel = f"glisse/MET_BoardTop_{name}{suffix}.png"
            out(rel, arr, "board", f"{desc} ({k})")
            files[k] = "assets/textures/" + rel
        return files

    sm = seams()
    # --- Epique : pin, néon violet en filet inscrit (planche), lueur violette
    c = pine("8E5E38", "4E301C", "B8875A")
    c = L.mix(c, L.fill(shape, "8A5AB8"), 0.10)
    c = L.mix(c, L.fill(shape, "2E1A12"), sm * 0.7)
    ln = inset(9.0, 3.2)
    halo = L.blur(ln, 4.0, wrap=False) * inside
    c = L.mix(c, L.fill(shape, "B98AE6"), np.clip(halo * 1.6, 0, 1) * 0.5)
    c = L.mix(c, L.fill(shape, "E4BCFF"), ln)
    res["Epic"] = (save("Epic", {"Color": c}, "Snowboard Epique : pin, néon violet"), {"Light": ("C77DFF", "Neon")}, "TextureID")

    # --- Legendaire : pin dore, filet d'or poli, etoiles
    c = pine("C4913A", "86581E", "F0CF78", contrast=0.8)
    c = L.mix(c, L.fill(shape, "6A4416"), sm * 0.5)
    ln = inset(9.0, 4.0)
    stars = np.zeros(shape, F)
    for (x, y, s) in [(0.16, 0.5, 13), (0.84, 0.5, 13), (0.5, 0.5, 16), (0.08, 0.30, 7), (0.92, 0.70, 7)]:
        stars = np.maximum(stars, L.star4(X - x * B_W, Y - y * B_H, s * 1.6))
    stars *= inside
    c = L.mix(c, L.fill(shape, "FFE7A0"), stars * 0.9)
    c = L.mix(c, L.fill(shape, "F6CB58"), ln)
    metal = np.clip(0.55 + ln * 0.45 + stars * 0.45, 0, 1) * inside
    rough = np.clip(0.36 - ln * 0.2 - stars * 0.15 + sm * 0.3, 0.08, 1)
    res["Legendary"] = (save("Legendary", {"Color": c, "Metal": metal, "Rough": rough}, "Snowboard Legendaire : pin dore, filet d'or"),
                        {"Light": ("FFD86B", "Neon")}, "SurfaceAppearance")

    # --- Mythique : pin brule, fissures de lave le long des planches, filet de braise
    c = pine("3A2216", "180D08", "5A3424")
    char = L.fbm(U, V, 24, 6, rng, 4)
    c = L.mix(c, L.fill(shape, "100A07"), L.smoothstep(0.45, 0.75, char) * 0.6)
    lava = L.cracks(U, V, np.random.default_rng(1620), 34, B_W * 0.55, B_H, 4.0, warp=0.035, breakup=0.28,
                    wrap=False, cells=5)
    lava = np.maximum(lava, sm * 0.85 * L.smoothstep(0.35, 0.6, L.fbm(U, V, 7, 2, rng, 3)))
    lava *= inside * L.smoothstep(3.0, 8.0, dist)
    lglow = L.blur(lava, 3.5, wrap=False) * inside
    ln = inset(9.0, 3.0)
    heat = np.clip(lava + lglow * 0.5, 0, 1)
    c = L.mix(c, L.fill(shape, "8A1E0E"), np.clip(lglow * 1.4, 0, 1) * 0.7)
    c = L.mix(c, L.ramp(heat, [(0, "C2381A"), (0.5, "FF7A2A"), (0.85, "FFC060"), (1, "FFF0B0")]), np.clip(lava * 1.3, 0, 1))
    c = L.mix(c, L.fill(shape, "FF8A3C"), ln)
    rough = np.clip(0.86 - lava * 0.45 - ln * 0.3, 0.2, 1)
    emis = np.clip(lava * 1.2 + lglow * 0.4 + ln * 0.9, 0, 1)
    res["Mythic"] = (save("Mythic", {"Color": c, "Rough": rough, "Emissive": emis}, "Snowboard Mythique : pin brule, lave"),
                     {"Light": ("FF7A2A", "Neon")}, "SurfaceAppearance")

    # --- Divin : ivoire nacre, filet d'or pale ; ZONE COULEUR = canal inscrit + 2 rubans d'aurore (nez et talon)
    c = pine("F1E7D2", "D9C6A0", "FFFBF0", contrast=0.45)
    nacre = L.fbm(U, V, 8, 3, rng, 3)
    c = L.mix(c, L.fill(shape, "F6E2EE"), L.smoothstep(0.55, 0.75, nacre) * 0.35)
    c = L.mix(c, L.fill(shape, "E2F3EC"), L.smoothstep(0.55, 0.75, 1 - nacre) * 0.35)
    c = L.mix(c, L.fill(shape, "CDBB92"), sm * 0.5)
    gold = inset(5.0, 3.5)
    chan = inset(13.0, 6.0)
    rib = np.zeros(shape, F)
    # deux rubans d'aurore qui ondulent d'un bout a l'autre (decales d'un quart de periode), plus larges au milieu de
    # chaque ondulation, effaces pres du nez et du talon
    ends = L.smoothstep(0.06, 0.16, U) * L.smoothstep(0.94, 0.84, U)
    for ph, A, w0 in [(0.0, 0.26, 0.05), (math.pi * 0.5, 0.20, 0.035)]:
        vc = 0.5 + A * np.sin(U * 2 * math.pi * 1.5 + ph)
        wv = w0 * (0.55 + 0.45 * np.abs(np.cos(U * 2 * math.pi * 1.5 + ph)))
        rib = np.maximum(rib, np.exp(-((V - vc) / wv) ** 2) * ends)
    zone = np.clip(chan + rib, 0, 1) * inside
    c = L.mix(c, L.fill(shape, "F3DFA0"), gold)
    color = rgba(L.mix(c, L.fill(shape, "FFFFFF"), zone * 0.5), 1.0 - zone * 0.82)
    metal = np.clip(gold + 0.05, 0, 1)
    rough = np.clip(0.30 - gold * 0.12 + sm * 0.2, 0.1, 1)
    emis = np.clip(zone * 0.9 + gold * 0.35, 0, 1)
    res["Divine"] = (save("Divine", {"Color": color, "Metal": metal, "Rough": rough, "Emissive": emis},
                          "Snowboard Divin : ivoire nacre, or pale, zone couleur (alpha)"),
                     {"Light": ("FFF6E6", "Neon", "cycle AuroraColors")}, "SurfaceAppearance")
    return res


# ================================================================================================= luge (tuile 2 m)
T_W = 1024


def tile_grid():
    return L.grid(T_W, T_W)


def wood_v_tile(U, V, rng, rings=18):
    """Veinage periodique le long de v (lattes de la luge, vues de dessus) ; rings entier (raccord)."""
    warp = L.fbm(U, V, 4, 2, rng, 3) - 0.5
    g = np.sin((U * rings + warp * 2.2) * 2 * math.pi)
    fib = L.fbm(U, V, 96, 6, rng, 3)
    return g, fib


def luge_family():
    U, V = tile_grid()
    rng = np.random.default_rng(1700)
    shape = U.shape
    res = {}

    def save(name, maps, desc):
        files = {}
        for k, arr in maps.items():
            rel = f"glisse/MET_Luge_{name}_{k}.png"
            out(rel, arr, "luge", f"{desc} ({k})")
            files[k] = "assets/textures/" + rel
        return files

    g, fib = wood_v_tile(U, V, rng)
    pores = (L.fbm(U, V, 256, 16, rng, 2) > 0.66).astype(F)
    h_wood = 0.5 + np.clip(g, 0, 1) ** 3 * 0.25 - pores * 0.35 - (fib - 0.5) * 0.3
    n_wood = L.normal_from_height(L.blur(h_wood, 0.7), 3.0)
    shared = save("Wood", {"Normal": n_wood}, "Luge : normales du bois (communes a Rare, Legendaire et Divin)")

    # --- Rare : frene verni, givre dans les pores (touche bleu glacier)
    c = L.fill(shape, "C9A574")
    c = L.mix(c, L.fill(shape, "9C7444"), np.clip(g, 0, 1) ** 3 * 0.5)
    c = L.mix(c, L.fill(shape, "DCC08E"), np.clip(-g, 0, 1) ** 4 * 0.3)
    c = L.mix(c, L.fill(shape, "8A643A"), np.clip(fib - 0.5, 0, 1) * 0.8)
    frost = pores * L.smoothstep(0.60, 0.72, L.fbm(U, V, 8, 8, rng, 3))
    c = L.mix(c, L.fill(shape, "DDF1FF"), frost * 0.45)
    rough = np.clip(0.42 + (fib - 0.5) * 0.2 + frost * 0.3, 0.1, 1)
    res["Rare"] = ({**save("Rare", {"Color": c, "Rough": rough}, "Luge Rare : frene verni, givre dans les pores"),
                    "Normal": shared["Normal"]}, {"Secondary": ("3F6FA8", "Fabric"), "Iron": ("2A2D33", "Metal")})

    # --- Legendaire : bois dore a la feuille (carres de feuille d'or, assiette rouge visible aux craquelures), etoiles
    N = 32
    off = (np.floor(V * N) % 2) * 0.5 / N + (np.random.default_rng(1710).random(N)[(np.floor(V * N).astype(int)) % N] * 0.3 / N)
    cu = ((U + off) % 1.0) * N
    cv = V * N
    fu, fv = cu - np.floor(cu), cv - np.floor(cv)
    leaf_id = (np.floor(cu).astype(int) % N) * 131 + (np.floor(cv).astype(int) % N) * 17
    tone = (np.sin(leaf_id * 12.9898) * 43758.5453) % 1.0
    seam = np.maximum(L.smoothstep(0.06, 0.0, np.minimum(fu, 1 - fu)), L.smoothstep(0.06, 0.0, np.minimum(fv, 1 - fv)))
    crk = L.cracks(U, V, np.random.default_rng(1711), 220, T_W, T_W, 1.6, warp=0.01, breakup=0.62, cells=16)
    stars = np.zeros(shape, F)
    srng = np.random.default_rng(1712)
    G = 6
    for i in range(G):
        for j in range(G):
            if srng.random() < 0.55:
                px, py = (i + 0.25 + 0.5 * srng.random()) / G, (j + 0.25 + 0.5 * srng.random()) / G
                dx = (U - px) - np.round(U - px)
                dy = (V - py) - np.round(V - py)
                stars = np.maximum(stars, L.star4(dx * T_W, dy * T_W, srng.uniform(14, 24)))
    c = L.fill(shape, "E2B455")
    c = c * (0.94 + 0.08 * tone[..., None])
    c = L.mix(c, L.fill(shape, "B8862E"), np.clip(g, 0, 1) ** 3 * 0.35)
    c = L.mix(c, L.fill(shape, "C9962E"), seam * 0.25)
    c = L.mix(c, L.fill(shape, "FFE8A6"), stars * 0.85)
    c = L.mix(c, L.fill(shape, "8A3A22"), crk * 0.85)
    metal = np.clip(1.0 - crk * 0.95, 0, 1)
    rough = np.clip(0.26 + tone * 0.10 + seam * 0.15 + crk * 0.5 - stars * 0.12 + np.clip(g, 0, 1) ** 3 * 0.12, 0.06, 1)
    res["Legendary"] = ({**save("Legendary", {"Color": c, "Metal": metal, "Rough": rough},
                                "Luge Legendaire : bois dore a la feuille, etoiles"), "Normal": shared["Normal"]},
                        {"Secondary": ("F1E4C2", "Fabric"), "Iron": ("E2B03C", "Metal")})

    # --- Mythique : bois carbonise en ecailles (« peau de crocodile »), lave dans les fentes
    big = L.cracks(U, V, np.random.default_rng(1720), 90, T_W, T_W, 6.0, warp=0.025, breakup=0.0, cells=8)
    small = L.cracks(U, V, np.random.default_rng(1721), 360, T_W, T_W, 2.2, warp=0.015, breakup=0.5, cells=16)
    gap = np.clip(big + small * 0.6, 0, 1)
    scale = L.fbm(U, V, 20, 20, rng, 4)
    ash = L.smoothstep(0.55, 0.8, scale) * (1 - gap)
    lava_on = L.smoothstep(0.42, 0.6, L.fbm(U, V, 5, 5, np.random.default_rng(1722), 3))
    lava = big * lava_on
    lglow = L.blur(lava, 4.0)
    c = L.fill(shape, "1E130E")
    c = L.mix(c, L.fill(shape, "3B2A22"), ash * 0.8)
    c = L.mix(c, L.fill(shape, "070504"), gap * 0.8)
    heat = np.clip(lava + lglow * 0.6, 0, 1)
    c = L.mix(c, L.fill(shape, "7A1A0C"), np.clip(lglow * 1.5, 0, 1) * 0.65)
    c = L.mix(c, L.ramp(heat, [(0, "C2381A"), (0.5, "FF7A2A"), (0.85, "FFC060"), (1, "FFF0B0")]), np.clip(lava * 1.3, 0, 1))
    h = 0.6 - gap * 0.5 + ash * 0.1 + (scale - 0.5) * 0.2
    n_burn = L.normal_from_height(L.blur(h, 1.2), 5.0)
    rough = np.clip(0.9 - lava * 0.5 - ash * 0.1, 0.2, 1)
    emis = np.clip(lava * 1.2 + lglow * 0.5, 0, 1)
    res["Mythic"] = (save("Mythic", {"Color": c, "Normal": n_burn, "Rough": rough, "Emissive": emis},
                          "Luge Mythique : bois carbonise, lave dans les fentes"),
                     {"Secondary": ("2A1A14", "Fabric"), "Iron": ("1A1A1C", "Metal")})

    # --- Divin : laque ivoire nacree, veines d'or pale ; ZONE COULEUR = voiles d'aurore (alpha)
    nac = L.fbm(U, V, 4, 4, rng, 4)
    c = L.fill(shape, "F2EADA")
    c = L.mix(c, L.fill(shape, "F6E1EC"), L.smoothstep(0.5, 0.72, nac) * 0.45)
    c = L.mix(c, L.fill(shape, "E1F2EA"), L.smoothstep(0.5, 0.72, 1 - nac) * 0.45)
    c = L.mix(c, L.fill(shape, "DCC9A2"), np.clip(g, 0, 1) ** 3 * 0.18)
    veins = L.cracks(U, V, np.random.default_rng(1730), 14, T_W, T_W, 3.0, warp=0.09, breakup=0.35, cells=4)
    # voiles d'aurore : bandes fines et irregulieres qui ondulent, coupees par endroits (2 par tuile de 2 m)
    # rideaux d'aurore : 2 bandes ondulantes par tuile de 2 m, striees de rayons comme une vraie aurore
    wv = V + 0.08 * np.sin(2 * math.pi * (U * 2) + 1.0) + 0.08 * (L.fbm(U, V, 3, 3, rng, 3) - 0.5)
    d = (wv * 2.0) % 1.0 - 0.5
    band = np.exp(-(d / 0.16) ** 2)
    rays = 0.35 + 0.65 * L.smoothstep(0.35, 0.75, L.fbm(U, V, 40, 2, rng, 3))
    zone = band * rays * (0.45 + 0.55 * L.smoothstep(0.30, 0.60, L.fbm(U, V, 3, 2, rng, 3)))
    zone = np.clip(L.blur(zone, 2.0) * 1.25, 0, 1) * (1 - veins)
    c = L.mix(c, L.fill(shape, "F0D88E"), veins)
    color = rgba(L.mix(c, L.fill(shape, "FFFFFF"), zone * 0.4), 1.0 - zone * 0.78)
    metal = np.clip(veins + 0.04, 0, 1)
    rough = np.clip(0.24 + (fib - 0.5) * 0.06 - veins * 0.08, 0.08, 1)
    emis = np.clip(zone * 0.85 + veins * 0.3, 0, 1)
    res["Divine"] = ({**save("Divine", {"Color": color, "Metal": metal, "Rough": rough, "Emissive": emis},
                             "Luge Divine : ivoire nacre, veines d'or, zone couleur (alpha)"), "Normal": shared["Normal"]},
                     {"Secondary": ("FFF6E6", "Fabric"), "Iron": ("F3E2B0", "Metal")})

    # --- Epique (DEC-156, ajout) : frene teinte violet (teinture qui charge le veinage), pores qui luisent
    # graine propre : les images deja generees ci-dessus ne changent pas
    erng = np.random.default_rng(1740)
    c = L.fill(shape, "B596B8")
    c = L.mix(c, L.fill(shape, "6A3E8C"), np.clip(g, 0, 1) ** 3 * 0.6)
    c = L.mix(c, L.fill(shape, "D4BEDC"), np.clip(-g, 0, 1) ** 4 * 0.3)
    c = L.mix(c, L.fill(shape, "5A3478"), np.clip(fib - 0.5, 0, 1) * 0.9)
    glowp = pores * L.smoothstep(0.55, 0.7, L.fbm(U, V, 7, 7, erng, 3))
    vein = np.clip(g, 0, 1) ** 6 * L.smoothstep(0.5, 0.7, L.fbm(U, V, 3, 5, erng, 3))
    c = L.mix(c, L.fill(shape, "E2B8FF"), np.clip(glowp * 0.7 + vein * 0.5, 0, 1))
    rough = np.clip(0.34 + (fib - 0.5) * 0.2 - glowp * 0.1, 0.1, 1)
    emis = np.clip(glowp * 0.9 + vein * 0.6, 0, 1)
    res["Epic"] = ({**save("Epic", {"Color": c, "Rough": rough, "Emissive": emis},
                           "Luge Epique : frene teinte violet, pores et veines qui luisent"), "Normal": shared["Normal"]},
                   {"Secondary": ("6A3FA0", "Fabric"), "Iron": ("2A2D33", "Metal")})
    return res


# ================================================================================================= motoneige (tuile 2 m)
def snowmob_family():
    U, V = tile_grid()
    rng = np.random.default_rng(1800)
    shape = U.shape
    res = {}

    def save(name, maps, desc):
        files = {}
        for k, arr in maps.items():
            rel = f"vehicles/MET_Snowmob_{name}_{k}.png"
            out(rel, arr, "snowmob", f"{desc} ({k})")
            files[k] = "assets/textures/" + rel
        return files

    # paillettes communes (meme graine : les cartes de couleur, metal et normales se superposent)
    fr = np.random.default_rng(1801)
    flake = fr.random(shape).astype(F)
    flake = np.maximum(flake, np.roll(flake, 1, 1) * 0.985)
    fl = L.smoothstep(0.90, 0.97, flake)
    tilt_x = (fr.random(shape).astype(F) - 0.5) * fl
    tilt_y = (fr.random(shape).astype(F) - 0.5) * fl
    peel = L.fbm(U, V, 64, 64, rng, 2) - 0.5
    n = np.stack([tilt_x * 0.9 - (np.roll(peel, -1, 1) - np.roll(peel, 1, 1)) * 2.0,
                  tilt_y * 0.9 - (np.roll(peel, -1, 0) - np.roll(peel, 1, 0)) * 2.0, np.ones(shape, F)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    shared_flake = save("Flake", {"Normal": n * 0.5 + 0.5}, "Motoneige : normales a paillettes (Epique, Divin, Nuit d'or)")

    # --- Epique (« flammes ») : laque violette nuit a paillettes violettes
    big = L.fbm(U, V, 3, 3, rng, 3)
    c = L.mix(L.fill(shape, "2C1848"), L.fill(shape, "4A2878"), L.smoothstep(0.3, 0.8, big) * 0.6)
    c = L.mix(c, L.fill(shape, "C9A2FF"), fl * 0.8)
    metal = np.clip(0.35 + fl * 0.65, 0, 1)
    rough = np.clip(0.20 + (big - 0.5) * 0.06 + fl * 0.05, 0.05, 1)
    res["Epic"] = ({**save("Epic", {"Color": c, "Metal": metal, "Rough": rough}, "Motoneige Epique : laque violette a paillettes"),
                    "Normal": shared_flake["Normal"]},
                   {"Steel": ("1E1A24", "Metal"), "Iron": ("2A2D33", "Metal"), "Light": ("C77DFF", "Neon")})

    # --- Legendaire (« chromee ») : chrome dore champagne, brossage fin le long de la machine
    br = L.fbm(U, V, 2, 220, rng, 3)
    swirl = L.fbm(U, V, 6, 6, rng, 3)
    c = L.mix(L.fill(shape, "E7CF92"), L.fill(shape, "F6E6B8"), L.smoothstep(0.3, 0.8, br) * 0.7)
    c = L.mix(c, L.fill(shape, "D9B86A"), L.smoothstep(0.55, 0.8, swirl) * 0.25)
    metal = np.ones(shape, F)
    rough = np.clip(0.10 + (br - 0.5) * 0.10 + L.smoothstep(0.6, 0.85, swirl) * 0.06, 0.03, 1)
    n_br = L.normal_from_height(br, 2.0)
    res["Legendary"] = (save("Legendary", {"Color": c, "Normal": n_br, "Metal": metal, "Rough": rough},
                             "Motoneige Legendaire : chrome dore brosse"),
                        {"Steel": ("D5D9DE", "Metal"), "Iron": ("B08D57", "Metal"), "Light": ("FFD86B", "Neon")})

    # --- Divin (« Feu bleu ») : nacre ivoire a paillettes d'or pale ; ZONE COULEUR = langues de flamme (alpha)
    nac = L.fbm(U, V, 4, 4, rng, 4)
    c = L.fill(shape, "F1EADC")
    c = L.mix(c, L.fill(shape, "F4E0EA"), L.smoothstep(0.5, 0.72, nac) * 0.4)
    c = L.mix(c, L.fill(shape, "E0F0EA"), L.smoothstep(0.5, 0.72, 1 - nac) * 0.4)
    c = L.mix(c, L.fill(shape, "F3DCA0"), fl * 0.8)
    rows = 2
    vv = (V * rows) % 1.0
    flm = L.fbm(U, V, 10, 4, np.random.default_rng(1810), 4)
    tongue = (1.0 - vv) * 1.45 + (flm - 0.5) * 1.5 + 0.38 * np.sin(2 * math.pi * U * 11 + flm * 5)
    zone = L.smoothstep(0.98, 1.10, tongue)
    zone *= L.smoothstep(0.0, 0.05, vv)
    outline = np.clip(L.smoothstep(0.88, 0.98, tongue) - zone, 0, 1) * L.smoothstep(0.0, 0.05, vv)
    c = L.mix(c, L.fill(shape, "EBC973"), outline)
    color = rgba(L.mix(c, L.fill(shape, "FFFFFF"), zone * 0.45), 1.0 - zone * 0.8)
    metal = np.clip(0.15 + fl * 0.75 + outline * 0.85, 0, 1)
    rough = np.clip(0.18 + (nac - 0.5) * 0.05 - outline * 0.05, 0.05, 1)
    emis = np.clip(zone * 0.9 + outline * 0.4, 0, 1)
    res["Divine"] = ({**save("Divine", {"Color": color, "Metal": metal, "Rough": rough, "Emissive": emis},
                             "Motoneige Divine Feu bleu : nacre ivoire, or pale, flammes = zone couleur (alpha)"),
                      "Normal": shared_flake["Normal"]},
                     {"Steel": ("F3E2B0", "Metal"), "Iron": ("EFE6D2", "Metal"), "Light": ("8FD3FF", "Neon")})

    # --- A5 « Nuit d'or » : laque bleu nuit, poussiere d'or, etoiles d'or a 4 branches
    c = L.mix(L.fill(shape, "0D1120"), L.fill(shape, "18203A"), L.smoothstep(0.3, 0.8, big) * 0.6)
    gdust = L.smoothstep(0.955, 0.985, flake)
    c = L.mix(c, L.fill(shape, "E8C46A"), gdust * 0.9)
    stars = np.zeros(shape, F)
    srng = np.random.default_rng(1820)
    G = 7
    for i in range(G):
        for j in range(G):
            if srng.random() < 0.6:
                px, py = (i + 0.2 + 0.6 * srng.random()) / G, (j + 0.2 + 0.6 * srng.random()) / G
                dx = (U - px) - np.round(U - px)
                dy = (V - py) - np.round(V - py)
                s = srng.choice([9.0, 14.0, 22.0])
                stars = np.maximum(stars, L.star4(dx * T_W, dy * T_W, s))
    c = L.mix(c, L.fill(shape, "F2CE6A"), stars)
    metal = np.clip(0.25 + gdust * 0.75 + stars, 0, 1)
    rough = np.clip(0.16 + (big - 0.5) * 0.05 + stars * 0.06, 0.04, 1)
    res["NuitOr"] = ({**save("NuitOr", {"Color": c, "Metal": metal, "Rough": rough},
                             "Motoneige A5 Nuit d'or : laque bleu nuit, poussiere et etoiles d'or"),
                      "Normal": shared_flake["Normal"]},
                     {"Steel": ("C9A24A", "Metal"), "Iron": ("12151F", "Metal"), "Light": ("FFD27A", "Neon")})

    # --- Mythique « de braise » SnowmobEmber (DEC-156, ajout) : signature propre (COLLECTION_LANCEMENT §137), pas un
    # repeint des skis et de la planche Mythiques (bois brule a fissures serrees) : carrosserie NOIR CHARBON satinee,
    # quelques veines de lave fines et espacees (meme degrade que MET_FX_LavaCracks), BRAISES qui derivent dans la
    # laque (points incandescents etires, comme emportes par le vent de la course), cendre grise en voile.
    erng = np.random.default_rng(1830)
    base = L.fbm(U, V, 5, 5, erng, 4)
    c = L.mix(L.fill(shape, "141313"), L.fill(shape, "2A2725"), L.smoothstep(0.35, 0.8, base) * 0.8)
    ash = L.smoothstep(0.6, 0.85, L.fbm(U, V, 12, 12, erng, 4))
    c = L.mix(c, L.fill(shape, "4A4642"), ash * 0.45)
    veins = L.cracks(U, V, np.random.default_rng(1831), 9, T_W, T_W, 3.2, warp=0.07, breakup=0.42, cells=4)
    vglow = L.blur(veins, 5.0)
    # braises : petites taches incandescentes etirees le long de la machine (u), denses par bouffees
    er = np.random.default_rng(1832)
    seeds = (er.random(shape) > 0.9975).astype(F)
    seeds *= L.smoothstep(0.45, 0.65, L.fbm(U, V, 6, 6, erng, 3))
    embers = np.clip(L.blur(seeds, 6.0, 1.2) * 60.0, 0, 1)
    ehalo = L.blur(embers, 5.0)
    heat = np.clip(np.maximum(veins, embers) + (vglow + ehalo) * 0.5, 0, 1)
    c = L.mix(c, L.fill(shape, "5A140A"), np.clip((vglow + ehalo) * 1.6, 0, 1) * 0.6)
    c = L.mix(c, L.ramp(heat, [(0.0, "6E1006"), (0.22, "B82A14"), (0.45, "F2561A"), (0.7, "FFA436"), (0.9, "FFE08A"),
                               (1.0, "FFF6D8")]), np.clip(np.maximum(veins, embers) * 1.3, 0, 1))
    hgt = 0.6 - veins * 0.45 + (base - 0.5) * 0.1 - ash * 0.05
    n_em = L.normal_from_height(L.blur(hgt, 1.0), 4.0)
    rough = np.clip(0.38 + ash * 0.35 - veins * 0.15 - embers * 0.1, 0.1, 1)
    emis = np.clip(np.maximum(veins, embers) * 1.2 + (vglow + ehalo) * 0.5, 0, 1)
    res["Mythic"] = (save("Mythic", {"Color": c, "Normal": n_em, "Rough": rough, "Emissive": emis},
                          "Motoneige Mythique de braise SnowmobEmber : noir charbon, veines de lave, braises qui derivent"),
                     {"Steel": ("1C1A19", "Metal"), "Iron": ("2A1A14", "Metal"), "Light": ("FF7A2A", "Neon")})
    return res


# ================================================================================================= lancement
if __name__ == "__main__":
    groups = [a for a in sys.argv[1:] if not a.startswith("-")] or ["fx", "skis", "board", "luge", "snowmob"]
    skins = {}
    if "fx" in groups:
        fx_lava()
        fx_wisp()
        fx_wisp_ribbon()
        fx_frost_lace()
        fx_halo()
        fx_gold_trail()
    if "skis" in groups:
        skins["skis"] = skis_family()
    if "board" in groups:
        skins["board"] = board_family()
    if "luge" in groups:
        skins["luge"] = luge_family()
    if "snowmob" in groups:
        skins["snowmob"] = snowmob_family()
    if set(groups) >= {"fx", "skis", "board", "luge", "snowmob"}:
        man = {"_note": "Genere par tools/blender/rarity_skin_tex.py (2026-12-11). Fiche : docs/reports/import-textures-rarete-2026-12-11.md",
               "images": MANIFEST, "skins": skins}
        with open(os.path.join(TEX, "rarity_skins.json"), "w", encoding="utf-8") as f:
            json.dump(man, f, ensure_ascii=False, indent=1)
        n = sum(len(v) for v in MANIFEST.values())
        print(f"TOTAL {n} images", flush=True)
