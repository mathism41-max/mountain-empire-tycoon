"""Icônes des achats du PC (nouveau début) : composées à partir des badges validés assets/ui/icons/debut-24.
Usage : py -3 tools/ui/compose_icons_debut_pc.py   -> assets/ui/icons/debut-pc/*.png (512 px) + planche de contrôle.
Aucune image externe : skis, cadre et fond viennent du badge SkiRack ; râtelier, sangle et éclats dessinés ici."""
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "assets/ui/icons/debut-24")
OUT = os.path.join(ROOT, "assets/ui/icons/debut-pc")
SHEET = os.path.join(ROOT, "docs/reports/icones-debut-pc-planche-2026-12-18.png")
K = 2  # dessin à 1024 px, sortie à 512
INK = (74, 44, 26, 255)
WOOD, WOOD_L, WOOD_D = (190, 122, 66, 255), (218, 155, 94, 255), (150, 92, 48, 255)

base = Image.open(os.path.join(SRC, "MET_Icon24_SkiRack.png")).convert("RGBA")
A = np.array(base).astype(int)
cream = np.array([int(np.median(A[60:80, 240:270, c])) for c in range(3)])
diff = np.abs(A[..., :3] - cream).sum(2)


def ski(x0, x1, y0=78, y1=438):
    """Découpe un ski : le fond crème relié au bord de la boîte devient transparent."""
    box = (diff[y0:y1, x0:x1] > 60).astype(np.uint8) * 255
    im = Image.fromarray(box).convert("L")
    w, h = im.size
    pad = Image.new("L", (w + 2, h + 2), 0)
    pad.paste(im, (1, 1))
    ImageDraw.floodfill(pad, (0, 0), 128)
    inside = np.array(pad)[1:-1, 1:-1] != 128
    mark = Image.fromarray(inside.astype(np.uint8) * 255).copy()
    ImageDraw.floodfill(mark, (w // 2, h // 2), 200)  # garde le seul morceau central
    mask = Image.fromarray((np.array(mark) == 200).astype(np.uint8) * 255)
    out = base.crop((x0, y0, x1, y1)).copy()
    out.putalpha(mask.filter(ImageFilter.GaussianBlur(0.7)))
    return out.resize((w * K, h * K), Image.LANCZOS)


def recolor(im, hue, sat=1.0, val=1.0):
    """Change la teinte des zones colorées seulement (fixation grise et trait brun gardés)."""
    a = im.getchannel("A")
    hsv = np.array(im.convert("RGB").convert("HSV")).astype(float)
    hot = (hsv[..., 1] > 95) & (hsv[..., 2] > 110)
    hsv[..., 0][hot] = hue
    hsv[..., 1][hot] = np.clip(hsv[..., 1][hot] * sat, 0, 255)
    hsv[..., 2][hot] = np.clip(hsv[..., 2][hot] * val, 0, 255)
    out = Image.fromarray(hsv.astype(np.uint8), "HSV").convert("RGBA")
    out.putalpha(a)
    return out


RED = ski(168, 252)
BLUE = ski(258, 342)
GREEN = recolor(BLUE, 85, 0.9, 0.9)
YELLOW = recolor(RED, 30, 1.05, 1.08)


def blank():
    """Cadre de bois vide : tout ce qui est dessiné dans le disque redevient crème."""
    im = base.copy()
    px = np.array(im)
    yy, xx = np.mgrid[0:512, 0:512]
    disc = (xx - 255) ** 2 + (yy - 256) ** 2 < 196 ** 2
    px[disc, :3] = cream
    return Image.fromarray(px).resize((1024, 1024), Image.LANCZOS)


def put(im, part, cx, cy, angle=0.0, scale=1.0):
    p = part.resize((round(part.width * scale), round(part.height * scale)), Image.LANCZOS)
    p = p.rotate(angle, Image.BICUBIC, expand=True)
    im.alpha_composite(p, (round(cx - p.width / 2), round(cy - p.height / 2)))


def star(im, cx, cy, r):
    d = ImageDraw.Draw(im)
    def pts(size):
        return [(cx + math.cos(math.pi / 4 * i) * (size if i % 2 == 0 else size * 0.3),
                 cy + math.sin(math.pi / 4 * i) * (size if i % 2 == 0 else size * 0.3)) for i in range(8)]
    d.polygon(pts(r * 1.28), fill=(196, 128, 30, 255))
    d.polygon(pts(r), fill=(255, 208, 74, 255))
    d.polygon(pts(r * 0.55), fill=(255, 248, 214, 255))


def plank(im, x0, y0, x1, y1):
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((x0, y0, x1, y1), 12, fill=WOOD, outline=INK, width=8)
    if x1 - x0 > y1 - y0:
        d.rectangle((x0 + 12, y0 + 9, x1 - 12, y0 + 18), fill=WOOD_L)
        d.line((x0 + 40, (y0 + y1) // 2 + 4, x1 - 60, (y0 + y1) // 2 + 4), fill=WOOD_D, width=4)
    else:
        d.rectangle((x0 + 9, y0 + 12, x0 + 18, y1 - 12), fill=WOOD_L)


def carry4():
    im = blank()
    for part, dx, angle in ((GREEN, -186, 15), (RED, -62, 5), (BLUE, 62, -5), (YELLOW, 186, -15)):
        put(im, part, 511 + dx, 512 + abs(dx) * 0.12, angle, 0.84)
    return im


def new_skis():
    im = blank()
    put(im, BLUE, 512, 520, 24, 0.95)
    put(im, RED, 512, 520, -24, 0.95)
    star(im, 268, 400, 84)
    star(im, 762, 560, 84)
    star(im, 740, 330, 46)
    star(im, 290, 650, 46)
    return im


def rack2():
    im = blank()
    d = ImageDraw.Draw(im)
    d.ellipse((256, 748, 768, 838), fill=(214, 229, 241, 255), outline=(120, 150, 178, 255), width=7)
    for x in (270, 714):
        plank(im, x, 300, x + 40, 800)
    plank(im, 236, 636, 788, 690)
    for part, x in ((RED, 384), (BLUE, 512), (YELLOW, 640)):
        put(im, part, x, 500, 0, 0.78)
    plank(im, 236, 350, 788, 404)
    d.rounded_rectangle((228, 326, 796, 360), 17, fill=(246, 251, 255, 255), outline=(120, 150, 178, 255), width=6)
    return im


icons = {"Carry4": carry4(), "NewSkis": new_skis(), "Rack2": rack2()}
os.makedirs(OUT, exist_ok=True)
for name, im in icons.items():
    icons[name] = im.resize((512, 512), Image.LANCZOS)
    icons[name].save(os.path.join(OUT, f"MET_IconPc_{name}.png"))
icons = {"Slope": Image.open(os.path.join(SRC, "MET_Icon24_Slope.png")).convert("RGBA"), **icons}
sheet = Image.new("RGB", (1280, 520), (217, 229, 237))
d = ImageDraw.Draw(sheet)
font = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 24)
names = {"Slope": "Pistes vertes (déjà là)", "Carry4": "Porter 4 paires", "NewSkis": "Skis neufs", "Rack2": "2e râtelier"}
for i, (key, im) in enumerate(icons.items()):
    x = 20 + i * 315
    b = im.resize((290, 290), Image.LANCZOS)
    sheet.paste(b, (x, 20), b)
    d.text((x + 145, 335), names[key], font=font, fill=(60, 36, 22), anchor="ma")
    for j, size in enumerate((96, 48)):
        s = im.resize((size, size), Image.LANCZOS)
        sheet.paste(s, (x + 50 + j * 120, 440 - size // 2), s)
sheet.save(SHEET)
