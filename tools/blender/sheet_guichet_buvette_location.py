# sheet_guichet_buvette_location.py : assemble les rendus de model_guichet_buvette_location.py (--tiles --v1)
# en une image : ancien modele, version 1, version 2 (les 2 planches de la version 1 : commit bfe50ea7).
# Usage : python tools/blender/sheet_guichet_buvette_location.py <dossier des rendus> <racine>   (Python + Pillow)
import os, sys
from PIL import Image, ImageDraw, ImageFont

src, root = sys.argv[1], sys.argv[2]
OUT = os.path.join(root, "docs", "reports")
INK, PAPER = (27, 42, 78), (244, 240, 230)
font = lambda s: ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", s)


def tile(name, w, h, text, box=None):
    im = Image.open(os.path.join(src, name + ".png")).convert("RGB")
    if box:                                              # meme recadrage pour les 3 versions : meme echelle
        im = im.crop(box)
    k = max(w / im.width, h / im.height)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    x, y = (im.width - w) // 2, (im.height - h) // 2
    im = im.crop((x, y, x + w, y + h))
    d = ImageDraw.Draw(im)
    tw = d.textlength(text, font=font(26))
    d.rectangle((0, h - 46, tw + 32, h), fill=PAPER)
    d.text((16, h - 42), text, font=font(26), fill=INK)
    return im


def sheet(rows, title, out, W=2400, gap=10, head=76):
    H = head + sum(r[0] + gap for r in rows)
    im = Image.new("RGB", (W, H), PAPER)
    ImageDraw.Draw(im).text((20, 14), title, font=font(36), fill=INK)
    y = head
    for h, cells in rows:
        w = (W - gap * (len(cells) - 1)) // len(cells)
        for i, (n, t, *b) in enumerate(cells):
            im.paste(tile(n, w, h, t, *b), (i * (w + gap), y))
        y += h + gap
    im.save(os.path.join(OUT, out), quality=90)
    print(out, im.size)


CB, BB = (160, 80, 860, 720), (170, 100, 850, 722)
sheet([(728, [("old_counter", "Guichet : ancien modèle", CB), ("v1_counter", "Guichet : version 1", CB), ("q_counter", "Guichet : VERSION 2", CB)]),
       (728, [("old_buvette", "Buvette : ancien modèle", BB), ("v1_buvette", "Buvette : version 1", BB), ("q_buvette", "Buvette : VERSION 2", BB)]),
       (796, [("z_counter", "Version 2, comptoir du guichet"), ("z_buvette", "Version 2, comptoir de la buvette")])],
      "Guichet et buvette, version 2 : même lumière, même échelle. Rendus Blender, rien n'est dans le jeu",
      "guichet-buvette-texture-v2-2026-12-19.jpg")
