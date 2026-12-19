# Icônes cartoon du début (DEC-197). Propriétaire : ui-ux. Dessins maison (SVG) -> PNG 512 px transparents + planche.
# Rien n'est envoyé sur Roblox. Usage : py -3 tools/ui/cartoon_icons.py   (Chrome installé, Pillow)
import base64, io, os, subprocess, tempfile
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "ui", "icons", "cartoon")
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
INK = "#2B1A12"

def grad(name, top, bottom):
    return f'<linearGradient id="{name}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/></linearGradient>'

DEFS = "<defs>" + "".join(grad(*g) for g in [
    ("green", "#9BF568", "#3DB832"), ("greenD", "#3DB832", "#1B6E22"), ("blue", "#8BDCFF", "#2A93E8"),
    ("blueD", "#2A93E8", "#15569B"), ("red", "#FF8A72", "#E23B2E"), ("redD", "#C22C22", "#8C1B17"),
    ("gold", "#FFE56B", "#FFB01F"), ("goldD", "#F29A12", "#B9650A"), ("wood", "#EBAA5E", "#C47A32"),
    ("cream", "#FFFBEC", "#FFE6B0"), ("hair", "#A9663A", "#7A4022"), ("skin", "#FFD9B8", "#F5B98C"),
    ("steel", "#F4F7FB", "#B9C6D6"), ("screen", "#BDEBFF", "#5DB9F5"), ("purple", "#C9A0FF", "#8447E0"),
]) + "</defs>"

def p(d, fill, w=11, extra=""):
    return f'<path d="{d}" fill="{fill}" stroke="{INK}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round" {extra}/>'
def shade(d, fill, op=1):  # aplat sans contour
    return f'<path d="{d}" fill="{fill}" opacity="{op}"/>'
def line(d, color, w, op=1):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" opacity="{op}"/>'
def dot(x, y, r, fill, w=0):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}" stroke="{INK}" stroke-width="{w}"/>'
def rot(a, body, cx=128, cy=128):
    return f'<g transform="rotate({a} {cx} {cy})">{body}</g>'
def rrect(x, y, w, h, r, fill, sw=11):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" stroke="{INK}" stroke-width="{sw}"/>'
def bare(x, y, w, h, r, fill, op=1):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" opacity="{op}"/>'

STAR = "M128 30 L156 91 L222 99 L173 145 L186 211 L128 178 L70 211 L83 145 L34 99 L100 91 Z"
PEAK = "M-30 18 L-9 -14 L1 -2 L10 -18 L31 18 Z"

def bill(a, x, y):
    return f'<g transform="translate({x} {y}) rotate({a})">' + rrect(-82, -44, 164, 100, 15, "url(#greenD)") + \
        rrect(-82, -50, 164, 86, 15, "url(#green)") + \
        '<rect x="-68" y="-37" width="136" height="60" rx="8" fill="none" stroke="#1B6E22" stroke-width="5"/>' + \
        dot(0, -7, 27, "#FFF8DF", 7) + f'<g transform="translate(0 -4) scale(.62)"><path d="{PEAK}" fill="#2A8C2E"/></g>' + \
        dot(-52, -7, 7, "#1B6E22") + dot(52, -7, 7, "#1B6E22") + line("M-66 -42 H-18", "#fff", 7, .75) + "</g>"

ICONS = {}
ICONS["Argent"] = bill(-17, 122, 92) + bill(9, 134, 122) + bill(-5, 126, 162)

ICONS["Niveau"] = (
    p("M62 138 L44 232 L86 212 L108 240 L128 160 Z", "url(#redD)") + p("M194 138 L212 232 L170 212 L148 240 L128 160 Z", "url(#redD)")
    + p("M128 32 L202 58 V126 C202 174 170 200 128 218 C86 200 54 174 54 126 V58 Z", "url(#blueD)")
    + p("M128 16 L202 42 V108 C202 154 170 178 128 196 C86 178 54 154 54 108 V42 Z", "url(#blue)")
    + line("M70 58 L112 43", "#fff", 10, .85) + dot(73, 78, 5, "#fff")
    + f'<g transform="translate(128 111) scale(.60) translate(-128 -124)">{p("M128 40 L156 101 L222 109 L173 155 L186 221 L128 188 L70 221 L83 155 L34 109 L100 101 Z", "url(#goldD)", 17)}{p(STAR, "url(#gold)", 17)}</g>')

ICONS["Objectif"] = (
    dot(116, 153, 88, "url(#redD)", 11) + dot(116, 136, 88, "url(#red)", 11) + dot(116, 136, 62, "#FFF8E6", 8)
    + dot(116, 136, 38, "url(#red)", 8) + dot(116, 136, 14, "#FFF8E6", 6)
    + line("M56 102 A70 70 0 0 1 84 72", "#fff", 10, .8)
    + line("M118 134 L196 56", INK, 23) + line("M118 134 L196 56", "#F0B05F", 9)
    + p("M180 72 L178 38 L212 12 L216 40 L244 45 L218 78 Z", "url(#gold)") + line("M184 68 L214 40", INK, 7))

ICONS["PC"] = (
    p("M98 180 H158 L166 220 H90 Z", "url(#steel)") + rrect(62, 214, 132, 26, 13, "url(#steel)")
    + rrect(22, 40, 212, 156, 24, "#9A5A22") + rrect(22, 28, 212, 150, 24, "url(#wood)")
    + rrect(44, 50, 168, 106, 12, "url(#screen)", 9)
    + '<clipPath id="scr"><rect x="48" y="54" width="160" height="98" rx="9"/></clipPath><g clip-path="url(#scr)">'
    + p("M30 160 L94 74 L120 106 L152 66 L226 160 Z", "#7C97B8", 8) + shade("M94 79 L77 101 L90 96 L98 105 L110 98 Z", "#fff") + shade("M152 72 L133 95 L147 91 L156 102 L170 93 Z", "#fff")
    + shade("M40 160 C80 124 150 128 216 160 Z", "#fff") + line("M150 106 C124 124 164 134 138 160", INK, 19) + line("M150 106 C124 124 164 134 138 160", "#62D93F", 10)
    + line("M62 68 L80 68", "#fff", 9, .9) + "</g>" + line("M42 40 H108", "#fff", 7, .6))

def person(x, y, s, body, bodyD, hat, hatD, eyes=True):
    return f'<g transform="translate({x} {y}) scale({s})">' + p("M-62 121 C-62 58 -36 44 0 44 C36 44 62 58 62 121 Z", f"url(#{bodyD})") + \
        p("M-62 102 C-62 52 -36 40 0 40 C36 40 62 52 62 102 Z", f"url(#{body})") + p("M-20 42 C-12 56 12 56 20 42 L18 34 H-18 Z", "url(#cream)", 8) + \
        dot(0, 0, 42, "url(#skin)", 11) + p("M-46 -8 C-46 -52 -24 -62 0 -62 C24 -62 46 -52 46 -8 Z", f"url(#{hat})") + \
        rrect(-52, -18, 104, 22, 11, f"url(#{hatD})", 9) + dot(0, -64, 13, "#FFF8E6", 9) + line("M-26 -44 C-18 -51 -10 -52 -4 -52", "#fff", 8, .8) + \
        (f'<ellipse cx="-14" cy="15" rx="5" ry="7" fill="{INK}"/><ellipse cx="14" cy="15" rx="5" ry="7" fill="{INK}"/>' + line("M-9 27 C-4 33 4 33 9 27", INK, 5) if eyes else "") + "</g>"
ICONS["Equipe"] = person(66, 112, .84, "green", "greenD", "gold", "goldD") + person(190, 112, .84, "purple", "purple", "blue", "blueD") + person(128, 122, 1.06, "red", "redD", "blue", "blueD")

ICONS["Lea"] = (
    p("M168 74 C214 44 246 88 230 130 C224 152 232 166 214 182 C196 178 184 150 178 124 Z", "url(#hair)")
    + line("M204 82 C216 102 212 132 212 152", "#C98450", 8) + dot(179, 78, 13, "url(#gold)", 8)
    + p("M36 252 C36 196 72 184 116 184 C160 184 198 196 198 252 Z", "url(#blueD)") + p("M36 238 C36 196 72 184 116 184 C160 184 198 196 198 238 Z", "url(#blue)")
    + p("M86 186 C94 210 138 210 146 186 L140 168 H92 Z", "url(#cream)", 9)
    + dot(166, 214, 11, "url(#gold)", 7)
    + dot(50, 130, 14, "url(#skin)", 10) + dot(182, 130, 14, "url(#skin)", 10)
    + p("M54 112 C54 66 78 48 116 48 C154 48 178 66 178 112 C178 162 150 184 116 184 C82 184 54 162 54 112 Z", "url(#skin)")
    + p("M48 122 C38 58 70 24 118 24 C168 24 194 62 184 122 C174 112 166 96 162 82 C136 92 100 90 82 74 C74 92 62 110 48 122 Z", "url(#hair)")
    + line("M76 54 C90 42 108 38 124 40", "#E2A069", 10)
    + f'<ellipse cx="92" cy="122" rx="9" ry="13" fill="{INK}"/><ellipse cx="142" cy="122" rx="9" ry="13" fill="{INK}"/>' + dot(95, 117, 4, "#fff") + dot(145, 117, 4, "#fff")
    + dot(76, 144, 10, "#FF9A82") + dot(158, 144, 10, "#FF9A82") + p("M98 146 C106 166 128 166 136 146 Z", "#fff", 7))

def ski(body, dark):
    return p("M-24 -78 C-24 -118 24 -118 24 -78 V92 C24 108 -24 108 -24 92 Z", f"url(#{dark})", 11, 'transform="translate(7 8)"') + \
        p("M-24 -78 C-24 -118 24 -118 24 -78 V92 C24 108 -24 108 -24 92 Z", f"url(#{body})") + \
        shade("M-18 -50 L18 -70 V-48 L-18 -28 Z", "#fff") + shade("M-18 66 L18 46 V68 L-18 88 Z", "#fff") + rrect(-31, -18, 62, 46, 12, "#5B4A44", 10) + bare(-18, -9, 36, 9, 4, "#fff", .7) + line("M-13 -80 C-12 -92 -6 -97 2 -98", "#fff", 7, .9)
ICONS["Skis"] = (f'<g transform="translate(128 130) rotate(27) scale(1.16 1.08)">{ski("blue", "blueD")}</g><g transform="translate(128 130) rotate(-27) scale(1.16 1.08)">{ski("red", "redD")}</g>')

ICONS["Forfait"] = (
    line("M108 60 C88 4 176 -6 154 58", INK, 23) + line("M108 60 C88 4 176 -6 154 58", "#FF6A55", 9)
    + rot(-9, rrect(54, 60, 148, 189, 22, "#D9A24A") + rrect(54, 52, 148, 180, 22, "url(#cream)")
        + '<clipPath id="tk"><rect x="60" y="58" width="136" height="168" rx="17"/></clipPath><g clip-path="url(#tk)">' + bare(54, 52, 148, 92, 0, "url(#blue)")
        + shade("M52 146 L100 92 L120 114 L144 84 L206 146 Z", "#fff") + line("M52 146 H206", INK, 8) + line("M74 72 H104", "#fff", 8, .85) + "</g>"
        + rrect(108, 60, 40, 18, 9, INK, 0) + line("M78 170 H136", "#B98A4A", 11) + line("M78 194 H114", "#B98A4A", 11))
    + rot(14, dot(170, 193, 37, "#B5261C", 10) + dot(170, 180, 37, "url(#red)", 10) + line("M154 181 L166 193 L188 168", INK, 22) + line("M154 181 L166 193 L188 168", "#fff", 11), 170, 182))

ICONS["Coffre"] = (
    rrect(30, 120, 196, 112, 18, "#8A4B1C") + rrect(30, 108, 196, 104, 18, "url(#wood)")
    + line("M44 158 H212 M44 186 H212", "#9A5A22", 6)
    + p("M30 116 V88 C30 46 60 30 96 30 H160 C196 30 226 46 226 88 V116 Z", "url(#wood)") + line("M64 62 C74 50 88 46 104 46", "#fff", 10, .7) + line("M44 90 H212", "#9A5A22", 6)
    + p("M56 40 C64 34 74 31 84 30 V212 H56 Z", "url(#gold)", 9) + p("M200 40 C192 34 182 31 172 30 V212 H200 Z", "url(#gold)", 9)
    + rrect(26, 102, 204, 26, 10, "url(#gold)", 10) + line("M42 110 H72", "#fff", 6, .85)
    + p("M100 96 H156 V142 C156 164 140 172 128 176 C116 172 100 164 100 142 Z", "url(#goldD)") + p("M100 90 H156 V134 C156 156 140 164 128 168 C116 164 100 156 100 134 Z", "url(#gold)")
    + dot(128, 122, 10, INK) + line("M128 124 V142", INK, 9) + line("M110 100 H124", "#fff", 6, .85))

ICONS["Carte"] = (
    p("M20 82 L92 56 L164 82 L236 56 V212 L164 238 L92 212 L20 238 Z", "#D9A24A")
    + p("M20 66 L92 40 V196 L20 222 Z", "url(#cream)") + p("M92 40 L164 66 V222 L92 196 Z", "#FFDF9E") + p("M164 66 L236 40 V196 L164 222 Z", "url(#cream)")
    + shade("M26 150 L86 110 V190 L26 212 Z", "url(#blue)") + shade("M98 110 L158 150 V212 L98 190 Z", "#58B4F0") + shade("M170 150 L230 122 V190 L170 212 Z", "url(#blue)")
    + line("M42 184 C70 152 92 178 112 168 C138 152 140 190 172 176", INK, 21) + line("M42 184 C70 152 92 178 112 168 C138 152 140 190 172 176", "#62D93F", 11)
    + line("M32 80 L58 70", "#fff", 8, .9)
    + p("M180 172 C150 132 132 108 132 74 C132 44 154 22 180 22 C206 22 228 44 228 74 C228 108 210 132 180 172 Z", "url(#red)") + dot(180, 74, 20, "#FFF8E6", 9) + line("M148 66 C150 52 158 44 168 40", "#fff", 8, .85))

S = 1024
def shoot(body):
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{S}" height="{S}" viewBox="-12 -12 284 284">{DEFS}{body}</svg>'
    with tempfile.TemporaryDirectory() as t:
        src, png = os.path.join(t, "i.html"), os.path.join(t, "i.png")
        open(src, "w", encoding="utf8").write(f'<style>body{{margin:0}}svg{{display:block}}</style>{svg}')
        subprocess.run([CHROME, "--headless", "--disable-gpu", "--hide-scrollbars", "--default-background-color=00000000", f"--user-data-dir={t}/p",
                        f"--window-size={S},{S}", f"--screenshot={png}", "file:///" + src.replace("\\", "/")], check=True, capture_output=True, timeout=60)
        return Image.open(png).convert("RGBA").copy()

def sticker(img, r=22):  # bord blanc arrondi autour du dessin
    edge = img.getchannel("A").filter(ImageFilter.GaussianBlur(r)).point(lambda v: max(0, min(255, (v - 24) * 12)))
    base = Image.new("RGBA", img.size, (255, 255, 255, 0)); base.putalpha(ImageChops.lighter(edge, img.getchannel("A")))
    return Image.alpha_composite(base, img).resize((512, 512), Image.LANCZOS)

if __name__ == "__main__":
    from concurrent.futures import ThreadPoolExecutor
    os.makedirs(OUT, exist_ok=True)
    with ThreadPoolExecutor(3) as ex:
        done = dict(zip(ICONS, ex.map(lambda b: sticker(shoot(b)), ICONS.values())))
    for n, im in done.items():
        im.save(os.path.join(OUT, f"MET_Cartoon_{n}.png"))
    names = {"Equipe": "Équipe", "Lea": "Léa"}
    W, H, C = 1760, 40 + 620 * -(-len(done) // 3), 560
    sheet = Image.new("RGB", (W, H), "#7FB4E0"); d = ImageDraw.Draw(sheet)
    f = lambda s: ImageFont.truetype(r"C:\Windows\Fonts\ariblk.ttf", s)
    for i, (n, im) in enumerate(done.items()):
        x, y = 60 + (i % 3) * C, 40 + (i // 3) * 620
        if i == len(done) - 1 and i % 3 == 0:
            x += C  # la dernière, seule, au milieu
        d.rounded_rectangle((x, y, x + C - 40, y + 580), 40, fill="#FFF3D6" if (i + i // 3) % 2 else "#4D8DC4", outline=INK, width=8)
        b = im.resize((400, 400), Image.LANCZOS); sheet.paste(b, (x + 20, y + 30), b)
        for k, (s, yy) in enumerate(((84, 130), (48, 250))):  # taille réelle à l'écran
            m = im.resize((s, s), Image.LANCZOS); sheet.paste(m, (x + 465 - s // 2, y + yy), m)
        d.text((x + 260, y + 500), names.get(n, n), font=f(52), fill="white", anchor="mm", stroke_width=8, stroke_fill=INK)
    sheet.save(os.path.join(ROOT, "docs", "ui", "captures", "PLANCHE_ICONES_CARTOON.jpg"), quality=92)
    print("ok", len(done))
