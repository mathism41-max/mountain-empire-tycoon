# sheet_guichet_buvette_location.py : assemble les rendus de model_guichet_buvette_location.py (--tiles) en 2 images JPG.
# Usage : python tools/blender/sheet_guichet_buvette_location.py <dossier des rendus> <racine>   (Python + Pillow)
import os, sys
from PIL import Image, ImageDraw, ImageFont

src, root = sys.argv[1], sys.argv[2]
OUT = os.path.join(root, "docs", "reports")
INK, PAPER = (27, 42, 78), (244, 240, 230)
font = lambda s: ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", s)


def tile(name, w, h, text):
    im = Image.open(os.path.join(src, name + ".png")).convert("RGB")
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
        for i, (n, t) in enumerate(cells):
            im.paste(tile(n, w, h, t), (i * (w + gap), y))
        y += h + gap
    im.save(os.path.join(OUT, out), quality=90)
    print(out, im.size)


sheet([(780, [("trio", "Même lumière, même échelle. Personnage rouge = joueur de 5 studs")]),
       (620, [("q_rental", "Location (actuelle, inchangée)"), ("q_counter", "Guichet (nouveau)"), ("q_buvette", "Buvette (nouvelle)")]),
       (620, [("f_rental", "Location, de face"), ("f_counter", "Guichet, de face : Léa visible"), ("f_buvette", "Buvette, de face")])],
      "Guichet et buvette dans le style de la location : rendus Blender, rien n'est encore dans le jeu",
      "guichet-buvette-style-location-2026-12-19.jpg")
sheet([(800, [("old_counter", "Guichet AVANT (modèle actuel)"), ("q_counter", "Guichet APRÈS (proposé)")]),
       (800, [("old_buvette", "Buvette AVANT (modèle actuel)"), ("q_buvette", "Buvette APRÈS (proposée)")]),
       (640, [("c_back", "Guichet, côté joueur : ouvert derrière"), ("b_shed", "Buvette, côté remise"), ("b_back", "Buvette, dos")])],
      "Avant / après : mêmes places, mêmes comptoirs", "guichet-buvette-avant-apres-2026-12-19.jpg")
