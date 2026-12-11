"""Planche visuelle du storyboard d'ouverture de coffre (croquis simples, pas un rendu du jeu).

Sortie : docs/design/storyboard-coffre.png
Lancer : python tools/blender/make_storyboard_coffre.py   (demande Pillow : pip install --user pillow)
Les temps de la frise sont ceux de docs/design/STORYBOARD_OUVERTURE_COFFRE.md : les changer aux deux endroits.
Propriétaire : art-blender-artist. Aucun Blender, aucun envoi.
"""

import math
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "docs", "design", "storyboard-coffre.png")

W, H = 2000, 2250
BG = (24, 32, 48)
PANEL = (36, 48, 70)
INK = (235, 242, 250)
DIM = (150, 165, 185)
ICE = (221, 244, 255)

RAR = {
    "Commun": (90, 190, 90),
    "Rare": (70, 140, 235),
    "Épique": (150, 80, 200),
    "Légendaire": (240, 190, 70),
    "Mythique": (220, 60, 60),
    "Divin": (245, 215, 140),
    "Limited": (155, 92, 255),
}


def font(size, bold=False):
    names = ["arialbd.ttf", "calibrib.ttf"] if bold else ["arial.ttf", "calibri.ttf"]
    for name in names:
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default()


F_TITLE = font(46, True)
F_H = font(30, True)
F_T = font(22)
F_S = font(18)
F_B = font(22, True)

img = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(img)


def text(x, y, s, f=F_T, fill=INK, anchor="la"):
    d.text((x, y), s, font=f, fill=fill, anchor=anchor)


def case(x, y, w, h, kind, color=ICE, label="", sub=""):
    """Une case de storyboard : scène dessinée à la main avec des formes simples."""
    d.rectangle([x, y, x + w, y + h], fill=(18, 26, 42), outline=DIM, width=2)
    cx, cy = x + w // 2, y + h // 2
    floor = y + int(h * 0.72)
    if kind not in ("black", "line", "anime", "title"):
        d.ellipse([cx - w * 0.42, floor - 14, cx + w * 0.42, floor + 22], fill=(60, 90, 120))
        d.ellipse([cx - 28, floor - 10, cx + 28, floor + 10], fill=(110, 140, 175))

    def chest(px, py, lid_open=False, glow=None):
        d.rectangle([px - 34, py - 22, px + 34, py + 14], fill=(140, 95, 55), outline=(70, 45, 25), width=2)
        if lid_open:
            d.polygon([(px - 34, py - 22), (px + 34, py - 22), (px + 44, py - 50), (px - 24, py - 50)], fill=(160, 110, 62))
        else:
            d.rectangle([px - 36, py - 38, px + 36, py - 20], fill=(160, 110, 62), outline=(70, 45, 25), width=2)
        if glow:
            d.rectangle([px - 28, py - 24, px + 28, py - 14], fill=glow)

    if kind == "black":
        d.rectangle([x + 3, y + 3, x + w - 3, y + h - 3], fill=(4, 6, 10))
        d.ellipse([cx - 60, cy - 36, cx + 60, cy + 36], outline=(40, 50, 70), width=2)
    elif kind == "line":
        d.rectangle([x + 3, y + 3, x + w - 3, y + h - 3], fill=(4, 6, 10))
        d.rectangle([x + 10, cy - 3, x + w - 10, cy + 3], fill=(150, 215, 255))
        for k in range(6):
            d.line([cx - 90 + k * 36, cy - 6, cx - 100 + k * 40, cy - 22 - (k % 2) * 8], fill=ICE, width=2)
    elif kind == "drop":
        chest(cx, y + int(h * 0.30))
        d.line([cx, y + 6, cx, y + 40], fill=(120, 150, 190), width=2)
    elif kind == "impact":
        chest(cx, floor - 10)
        for k in range(8):
            a = math.pi * (0.1 + k * 0.115)
            d.line([cx + 30 * math.cos(a), floor + 6 - 8 * math.sin(a), cx + 62 * math.cos(a), floor + 6 - 26 * math.sin(a)], fill=ICE, width=3)
    elif kind == "shake":
        chest(cx, floor - 10, glow=ICE)
        for k in (-1, 1):
            d.arc([cx + k * 52 - 14, floor - 52, cx + k * 52 + 14, floor - 20], 200, 340, fill=DIM, width=3)
    elif kind == "lid":
        chest(cx, floor - 10, lid_open=True)
        d.rectangle([cx - 18, y + 6, cx + 18, floor - 40], fill=(200, 232, 255))
    elif kind == "wheel":
        chest(cx, floor - 6, lid_open=True)
        for k in range(8):
            a = 2 * math.pi * k / 8
            px, py = cx + 118 * math.cos(a), y + int(h * 0.45) + 38 * math.sin(a)
            d.ellipse([px - 10, py - 10, px + 10, py + 10], fill=color)
        d.arc([cx - 130, y + int(h * 0.45) - 46, cx + 130, y + int(h * 0.45) + 46], 20, 120, fill=DIM, width=2)
    elif kind == "steps":
        cols = [RAR["Commun"], RAR["Rare"], RAR["Épique"], RAR["Légendaire"]]
        for k, c in enumerate(cols):
            d.rectangle([x + 20 + k * 60, floor - 20 - k * 22, x + 70 + k * 60, floor + 20], fill=c)
        d.text((cx, y + 18), "escalier des couleurs", font=F_S, fill=INK, anchor="mt")
    elif kind == "dive":
        d.ellipse([cx - 44, cy - 54, cx + 44, cy + 34], fill=color, outline=INK, width=3)
        d.rectangle([x + 6, y + 6, x + w - 6, y + 20], fill=(0, 0, 0))
        d.rectangle([x + 6, y + h - 20, x + w - 6, y + h - 6], fill=(0, 0, 0))
    elif kind == "burst":
        for k in range(12):
            a = 2 * math.pi * k / 12
            d.line([cx + 40 * math.cos(a), cy + 40 * math.sin(a), cx + 110 * math.cos(a), cy + 110 * math.sin(a)], fill=color, width=4)
        d.ellipse([cx - 36, cy - 36, cx + 36, cy + 36], fill=color, outline=INK, width=2)
    elif kind == "reveal":
        d.text((cx, y + 26), label.upper(), font=F_B, fill=color, anchor="mt")
        d.ellipse([cx - 46, cy - 40, cx + 46, cy + 52], fill=color, outline=INK, width=3)
        d.rounded_rectangle([x + 20, y + h - 52, x + w - 20, y + h - 14], radius=8, fill=PANEL, outline=color, width=2)
        d.text((cx, y + h - 33), "nom de l'objet", font=F_S, fill=INK, anchor="mm")
    elif kind == "shatter":
        d.ellipse([cx - 40, cy - 46, cx + 40, cy + 34], fill=color, outline=INK, width=3)
        for k in range(10):
            px, py = x + 18 + (k * 53) % (w - 36), y + 24 + (k * 37) % (h - 80)
            if abs(px - cx) > 60:
                d.polygon([(px, py), (px + 14, py + 6), (px + 4, py + 18)], fill=ICE)
    elif kind == "anime":
        d.rectangle([x + 3, y + 3, x + w - 3, y + h - 3], fill=(2, 3, 6))
        for k in range(9):
            px = x + 24 + k * ((w - 48) // 8)
            d.line([px, y + 8, px - 10, y + h - 10], fill=color, width=3)
        d.ellipse([cx - 26, cy - 32, cx + 26, cy + 20], fill=color, outline=INK, width=2)
    elif kind == "title":
        d.rectangle([x + 3, y + 3, x + w - 3, y + h - 3], fill=color)
        d.polygon([(x + 10, y + h - 20), (x + w - 10, y + 24), (x + w - 10, y + 60), (x + 10, y + h + 10)], fill=(255, 255, 255))
        d.text((cx, cy), label, font=F_B, fill=(20, 20, 30), anchor="mm")
    if label and kind not in ("reveal", "title"):
        pass
    text(x, y + h + 6, sub, F_S, DIM)


# --- En-tête ---
text(40, 24, "Ouverture du coffre : storyboard (croquis)", F_TITLE)
text(40, 84, "Versions courte (3 s) et longue (6 à 8 s). Croquis simples : ce n'est pas un rendu du jeu. Détail dans STORYBOARD_OUVERTURE_COFFRE.md", F_T, DIM)

# --- Ligne 1 : tronc commun ---
y0 = 130
text(40, y0, "1. Le début, identique pour les 7 raretés (0 à 1,5 s)", F_H)
cw, ch, gap = 300, 190, 24
steps1 = [
    ("black", "0,00 s", "Clic, l'image se resserre"),
    ("line", "0,15 s", "Ligne de glace + craquement"),
    ("drop", "0,55 s", "Le coffre tombe"),
    ("impact", "0,80 s", "Impact + neige"),
    ("shake", "0,90 s", "2 tremblements vifs"),
    ("lid", "1,05 s", "Le couvercle saute"),
]
for i, (k, t, s) in enumerate(steps1):
    case(40 + i * (cw + gap) - (i * 4), y0 + 50, cw, ch, k, sub=f"{t} : {s}")

# --- Ligne 2 : version courte ---
y1 = 440
text(40, y1, "2. Version COURTE : Commun, Rare, Épique (2,6 / 3,0 / 3,4 s)", F_H)
short = [
    ("wheel", RAR["Rare"], "1,20 s", "Objets en cercle, la roue tourne (tic)"),
    ("wheel", RAR["Rare"], "1,8 s", "Un seul fondu vers la couleur gagnée"),
    ("dive", RAR["Rare"], "2,3 s", "La roue s'arrête (clac), plongée"),
    ("burst", RAR["Rare"], "2,5 s", "Explosion de la couleur"),
    ("reveal", RAR["Rare"], "3,0 s", "Nom et rareté lisibles, reste affiché"),
]
for i, (k, c, t, s) in enumerate(short):
    case(40 + i * (cw + gap + 52), y1 + 50, cw + 40, ch, k, color=c, label="Rare", sub=f"{t} : {s}")

# --- Ligne 3 : version longue ---
y2 = 740
text(40, y2, "3. Version LONGUE : Légendaire, Mythique, Divin (6 / 7 / 8 s), Limited (8,5 s)", F_H)
longv = [
    ("wheel", ICE, "1,5 s", "La roue à pleine vitesse"),
    ("steps", ICE, "1,5 à 3,5 s", "Escalier des couleurs"),
    ("dive", RAR["Mythique"], "4,85 s", "Ralentit, clac, plongée"),
    ("burst", RAR["Mythique"], "5,3 s", "Explosion + 1 flash blanc doux"),
    ("reveal", RAR["Mythique"], "7,0 s", "Nom et rareté lisibles (Mythique)"),
]
for i, (k, c, t, s) in enumerate(longv):
    case(40 + i * (cw + gap + 52), y2 + 50, cw + 40, ch, k, color=c, label="Mythique", sub=f"{t} : {s}")

# --- Ligne 4 : variantes de révélation ---
y3 = 1040
text(40, y3, "4. Trois variantes pour le moment de la révélation (à choisir)", F_H)
vx = 40
vw = 600
vh = 250
cols = [
    ("V1 La plongée", "dive", RAR["Épique"], "L'objet gagné est déjà au cadrage : on plonge dessus,", "puis explosion. C'est l'actuel, resserré. Coût : 0."),
    ("V2 Les autres se brisent", "shatter", RAR["Légendaire"], "Les 7 autres objets éclatent en glace d'un coup,", "le gagnant reste seul dans la lumière. Coût : +1 jour."),
    ("V3 Type animé", "anime", RAR["Mythique"], "Fond noir, pluie de traits, gros plan, coup en croissant", "qui tranche le mot de la rareté. Coût : +2,5 jours."),
]
for i, (name, k, c, l1, l2) in enumerate(cols):
    x = vx + i * (vw + 30)
    text(x, y3 + 50, name, F_B)
    case(x, y3 + 86, vw, vh, k, color=c, label="")
    text(x, y3 + 86 + vh + 6, l1, F_S, DIM)
    text(x, y3 + 86 + vh + 30, l2, F_S, DIM)

# --- Frise des durées ---
y4 = 1480
text(40, y4, "5. Frise des durées (secondes depuis l'appui)", F_H)
x0, scale = 220, 190  # pixels par seconde
rows = [
    # nom, total, burst, steps(start,end) ou colorfade, stop
    ("Commun", 2.6, 2.25, (1.6, 1.8), 2.05, 0),
    ("Rare", 3.0, 2.50, (1.85, 2.05), 2.30, 0),
    ("Épique", 3.4, 2.85, (2.15, 2.35), 2.60, 0),
    ("Légendaire", 6.0, 4.75, (1.5, 3.45), 4.20, 0),
    ("Mythique", 7.0, 5.30, (1.5, 4.20), 4.85, 1.2),
    ("Divin", 8.0, 5.90, (1.5, 4.95), 5.50, 1.3),
    ("Limited", 8.5, 6.70, (1.5, 6.00), 6.30, 1.2),
]
ry = y4 + 84
for sec in range(0, 10):
    xx = x0 + sec * scale
    d.line([xx, ry - 8, xx, ry + len(rows) * 46], fill=(70, 85, 110), width=1)
    text(xx, ry - 30, f"{sec} s", F_S, DIM, "ma")
for i, (name, total, burst, climb, stop, special) in enumerate(rows):
    yy = ry + i * 46
    col = RAR[name]
    text(40, yy + 6, name, F_B, col)
    # tronc commun
    d.rectangle([x0, yy, x0 + 1.5 * scale, yy + 30], fill=(100, 115, 135))
    # roue / escalier
    d.rectangle([x0 + 1.5 * scale, yy, x0 + climb[0] * scale + 1, yy + 30], fill=(70, 100, 150)) if climb[0] > 1.5 else None
    d.rectangle([x0 + climb[0] * scale, yy, x0 + climb[1] * scale, yy + 30], fill=col if i < 3 else (90, 120, 170))
    # ralentit + plongée
    d.rectangle([x0 + climb[1] * scale, yy, x0 + burst * scale, yy + 30], fill=(95, 130, 180))
    # explosion et suite
    boom = min(burst + 0.4, total)
    d.rectangle([x0 + burst * scale, yy, x0 + boom * scale, yy + 30], fill=(255, 245, 230))
    if special:
        sp_end = min(boom + special - 0.4, total)
        d.rectangle([x0 + boom * scale, yy, x0 + sp_end * scale, yy + 30], fill=(200, 120, 120))
        boom = sp_end
    d.rectangle([x0 + boom * scale, yy, x0 + total * scale, yy + 30], fill=col)
    d.line([x0 + stop * scale, yy - 2, x0 + stop * scale, yy + 32], fill=(255, 255, 255), width=3)
    text(x0 + total * scale + 10, yy + 4, f"{total:.1f} s".replace(".", ","), F_S, INK)

ly = ry + len(rows) * 46 + 16
legend = [
    ((100, 115, 135), "début commun"),
    ((70, 100, 150), "roue + couleur (escalier en version longue)"),
    ((95, 130, 180), "ralentit, plongée"),
    ((255, 245, 230), "explosion"),
    ((200, 120, 120), "séquence spéciale (long)"),
    ((240, 190, 70), "objet lisible, reste affiché (couleur de la rareté)"),
]
lx = 40
for c, s in legend:
    d.rectangle([lx, ly, lx + 24, ly + 18], fill=c)
    text(lx + 32, ly - 2, s, F_S, DIM)
    lx += 32 + int(d.textlength(s, font=F_S)) + 34
text(40, ly + 34, "Trait blanc = la roue s'arrête (clac). Le résultat est tiré par le serveur avant l'animation : elle ne le change jamais.", F_S, DIM)

os.makedirs(os.path.dirname(OUT), exist_ok=True)
img = img.crop((0, 0, W, ly + 80))
img.save(OUT)
print("OK", OUT, img.size)
