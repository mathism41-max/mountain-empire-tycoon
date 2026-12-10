# render_carnet_icons.py : icones « Carnet de Steve » des objets, batiments et branches (decision du createur du
# 2026-12-10 : « tous dans le style du carnet »). Proprietaire : art-blender-artist.
# Usage : blender --background --factory-startup --python tools/blender/render_carnet_icons.py -- <racine> [Cle Cle ...]
#   sans cle : les 59 icones + la planche de controle.
# Sorties : assets/icons/carnet/MET_Icon_<Cle>.png (512 x 512, RGBA, fond transparent, sans texte)
#           docs/reports/icones-carnet-planche-2026-12-10.png (128 et 48 px, fond papier et fond sombre, cles ecrites)
# Procede : le MEME moteur que le billet vert MET_Icon_Banknote (tools/blender/render_hud_icons.py, relu ici sans le
#   modifier) : petits objets 3D construits en script, rendus en aplats a 3 tons, hachures a l'encre dans les ombres,
#   traits interieurs d'encre, contour brun fonce #3B2416 (Art Bible §15) ; ajout : epaisseur du contour qui varie
#   doucement (+-2 px a 512) pour le trait a la main. Aucune image externe, aucune police dans les icones, aucun texte,
#   aucune marque, aucun emoji redessine.
import os, sys, math, random
import numpy as np

_HERE = os.path.dirname(os.path.abspath(__file__))
_SRC = open(os.path.join(_HERE, "render_hud_icons.py"), encoding="utf-8").read()
_I = _SRC.index("--- icones")
_I = _SRC.rfind("\n", 0, _I) + 1
_J = _SRC.index("--- rendu")
_J = _SRC.rfind("\n", 0, _J) + 1
_K = _SRC.index("\nORDER = [")
exec(compile(_SRC[:_I] + "\n" + _SRC[_J:_K], os.path.join(_HERE, "render_hud_icons.py"), "exec"), globals())

OUT = os.path.join(ROOT, "assets", "icons", "carnet")
ONLY = [k for k in ONLY if not k.startswith("--")]
SHEET = os.path.join(ROOT, "docs", "reports", "icones-carnet-planche-2026-12-10.png")
os.makedirs(OUT, exist_ok=True)
TMP = os.path.join(os.environ.get("TEMP", ROOT), "met_carnet_icons")
os.makedirs(TMP, exist_ok=True)

C.update({
    "Stone": "8C8579", "StoneDark": "6E685E", "Orange": "D9822B", "Amber": "F2A23A", "Copper": "B5683A",
    "Wine": "7A2232", "GreenPaint": "3E7A3A", "BluePaint": "2F6496", "Glacier": "8FB3CF", "Weather": "8F8374",
    "WeatherDark": "6E6457", "Coal": "2E2A28", "Waffle": "D7A24A", "WaffleDeep": "A9742C", "Plaster": "E8DCC3",
    "Beard": "E9E4DA", "Rope": "C9B48A", "Card": "6F9BC0", "Pants": "3E4A5E", "Slate": "5B6670", "Cocoa": "6B3E26",
    "Cream2": "FAF1DC", "Berry": "B0303A",
})
METAL.update({"Copper"})
_RND = random.Random(1210)


def M(key, emit=False):
    return mat(key, 0.5, emit=1.0 if emit else 0.0)


def node(name, parent, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    e = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(e)
    e.parent = parent
    e.location = loc
    e.rotation_euler = rot
    e.scale = scale
    return e


def view(root, tilt=12, yaw=0):
    """Lacet d'abord, puis inclinaison vers la camera (on voit un peu le dessus)."""
    root.rotation_mode = "ZXY"
    root.rotation_euler = (R(tilt), 0, R(yaw))


def bar(name, a, b, r, m, parent, verts=24):
    """Cylindre de a a b (coordonnees locales du parent)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    q = d.to_track_quat("Z", "Y")
    ob = cyl(name, r, d.length, tuple((a + b) / 2), m, parent=parent, bevel=0.0, verts=verts)
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = q
    return ob


def mound(name, parent, w, d, h, loc=(0, 0, 0), m=None):
    """Bosse de neige (demi-ellipsoide)."""
    cut = cutter(name + "Cut", "box", (w * 3, d * 3, h * 4), (loc[0], loc[1], loc[2] - h * 2), parent=parent)
    return sphere(name, 1.0, loc, m or M("Snow"), scale=(w, d, h), parent=parent, cutters=(cut,))


def gable(name, parent, w, d, h, rh, wall="Wood", roof="WoodDark", loc=(0, 0, 0), oh=0.24, snow=True, rt=0.16,
          st=0.2, gwall=None):
    """Maison a pignon face camera (-Y) : murs, pignon, deux pans de toit, neige sur les pans."""
    g = node(name, parent, loc)
    if h > 0:
        box(name + "W", (w, d, h), (0, 0, h / 2), M(wall), parent=g, bevel=0.04)
    prism(name + "G", [(-w / 2, h - 0.02), (w / 2, h - 0.02), (0, h + rh)], d, M(gwall or wall), parent=g, bevel=0.03)
    ang = math.atan2(rh, w / 2)
    run = w / 2 + oh
    L = run / math.cos(ang) + 0.06
    for s in (-1, 1):
        n = Vector((s * math.sin(ang), 0, math.cos(ang)))
        mid = Vector((s * run / 2, 0, h + rh - (run / 2) * math.tan(ang)))
        c = mid + n * (rt / 2)
        box(f"{name}R{s}", (L, d + 2 * oh, rt), tuple(c), M(roof), rot=(0, s * ang, 0), parent=g, bevel=0.03)
        if snow:
            c2 = mid + n * (rt + st / 2 - 0.02) + Vector((-s * 0.04, 0, 0))
            box(f"{name}S{s}", (L * 0.93, d + 2 * oh - 0.12, st), tuple(c2), M("Snow"), rot=(0, s * ang, 0), parent=g,
                bevel=0.08, seg=3)
    return g


def window(name, parent, x, z, w, h, yf, lit=True, frame="WoodDark"):
    box(name + "F", (w + 0.16, 0.06, h + 0.16), (x, yf - 0.02, z), M(frame), parent=parent, bevel=0.02)
    box(name, (w, 0.06, h), (x, yf - 0.05, z), M("Lantern", emit=True) if lit else M("Frost"), parent=parent, bevel=0.0)


def door(name, parent, x, w, h, yf, m="WoodDark"):
    box(name, (w, 0.08, h), (x, yf - 0.03, h / 2), M(m), parent=parent, bevel=0.03)


def fir(name, parent, loc=(0, 0, 0), r=1.8, height=4.6, tiers=3, snow=0.44, trunk=0.7, rim=True, col="Fir"):
    g = node(name, parent, loc)
    if trunk > 0:
        cyl(name + "T", 0.16 * r, trunk, (0, 0, trunk / 2), M("WoodDark"), parent=g, bevel=0.03)
    z = trunk * 0.6
    th = height / (tiers * 0.78 + 0.22)
    for i in range(tiers):
        f = 1 - i * (0.42 / max(1, tiers - 1)) if tiers > 1 else 1
        rr = r * f
        hh = th * (1.0 - 0.08 * i)
        cyl(f"{name}C{i}", rr, hh, (0, 0, z + hh / 2), M(col), parent=g, bevel=0.05, r2=0.0, verts=40)
        if snow > 0:
            cyl(f"{name}K{i}", rr * snow * 1.12, hh * snow, (0, 0, z + hh - hh * snow / 2 + 0.01), M("Snow"), parent=g,
                bevel=0.04, r2=0.0, verts=40)
        if rim:
            torus(f"{name}M{i}", rr * 0.92, 0.09 * r / 1.8, (0, 0, z + 0.1), M("Snow"), parent=g, nv=10, nu=40)
        z += hh * 0.74
    return g


def beanie(name, parent, z, r, col="Red", pom=True):
    cut = cutter(name + "Cut", "box", (r * 4, r * 4, r * 2), (0, 0, z - r), parent=parent)
    sphere(name, r, (0, 0, z), M(col), scale=(1, 1, 1.05), parent=parent, cutters=(cut,))
    torus(name + "Rim", r * 0.98, r * 0.16, (0, 0, z + r * 0.06), M(col if col != "Red" else "RedLight"), parent=parent,
          nv=12, nu=40)
    if pom:
        sphere(name + "Pom", r * 0.3, (0, 0, z + r * 1.08), M("Cream"), parent=parent)


def bust(name, parent, loc=(0, 0, 0), s=1.0, jacket="Jacket", hat="Red", collar="Red", skin="Skin"):
    g = node(name, parent, loc, scale=(s, s, s))
    cut = cutter(name + "Cut", "box", (6, 6, 3), (0, 0, -3.65), parent=g)
    sphere(name + "B", 1.6, (0, 0, -1.55), M(jacket), scale=(1.25, 0.8, 0.8), parent=g, cutters=(cut,))
    cyl(name + "N", 0.6, 0.5, (0, 0, -0.62), M(collar), parent=g, bevel=0.12)
    sphere(name + "H", 0.95, (0, 0, 0.3), M(skin), parent=g)
    if hat:
        beanie(name + "Hat", g, 0.5, 1.0, hat)
    for sx in (-1, 1):
        sphere(f"{name}E{sx}", 0.1, (sx * 0.32, -0.86, 0.28), M("Coal"), parent=g)
    return g


def figure(name, parent, loc=(0, 0, 0), s=1.0, jacket="Jacket", hat="Red", pants="Pants", rot=(0, 0, 0)):
    """Personnage en pied (tete, bonnet, veste, jambes, bottes)."""
    g = node(name, parent, loc, rot=rot, scale=(s, s, s))
    for sx in (-1, 1):
        cyl(f"{name}L{sx}", 0.24, 1.3, (sx * 0.28, 0, 0.85), M(pants), parent=g, bevel=0.08)
        box(f"{name}F{sx}", (0.42, 0.62, 0.3), (sx * 0.28, -0.1, 0.15), M("IronDark"), parent=g, bevel=0.1)
    sphere(name + "Body", 0.8, (0, 0, 2.05), M(jacket), scale=(0.78, 0.6, 0.95), parent=g)
    for sx in (-1, 1):
        bar(f"{name}A{sx}", (sx * 0.55, 0, 2.5), (sx * 0.78, -0.05, 1.55), 0.19, M(jacket), g)
        sphere(f"{name}G{sx}", 0.2, (sx * 0.8, -0.06, 1.48), M("IronDark"), parent=g)
    sphere(name + "Head", 0.5, (0, 0, 3.2), M("Skin"), parent=g)
    beanie(name + "Hat", g, 3.32, 0.53, hat)
    cyl(name + "Sc", 0.36, 0.22, (0, 0, 2.78), M("Red" if jacket != "Red" else "Cream"), parent=g, bevel=0.06)
    return g


def ski(name, parent, length, loc, col="Red", rot=(0, 0, 0), w=0.26):
    g = node(name, parent, loc, rot=rot)
    box(name + "B", (w, length, 0.08), (0, 0, 0), M(col), parent=g, bevel=0.03)
    box(name + "T", (w, 0.5, 0.08), (0, -length / 2 - 0.18, 0.12), M(col), rot=(R(-35), 0, 0), parent=g, bevel=0.03)
    return g


def plank_sign(name, parent, color, point=-1, loc=(0, 0, 0)):
    """Vieux panneau de piste : planche en fleche sur un poteau, rond de couleur peint, clous, neige dessus."""
    g = node(name, parent, loc)
    cyl(name + "Post", 0.2, 4.6, (0.0, 0.15, 0.3), M("WoodDark"), parent=g, bevel=0.04)
    w, h = 3.6, 1.35
    tip = point * (w / 2 + 0.6)
    pts = [(-point * w / 2, -h / 2), (point * w / 2, -h / 2), (tip, 0.0), (point * w / 2, h / 2), (-point * w / 2, h / 2)]
    if point > 0:
        pts = [(x, z) for x, z in pts]
    else:
        pts = list(reversed(pts))
    prism(name + "Board", pts, 0.22, M("Weather"), loc=(0, -0.05, 1.9), parent=g, bevel=0.05)
    for k, dz in enumerate((-0.22, 0.24)):
        box(f"{name}Grain{k}", (w * 0.7, 0.03, 0.05), (-point * 0.3, -0.17, 1.9 + dz), M("WeatherDark"), parent=g, bevel=0.0)
    cyl(name + "Disc", 0.46, 0.06, (-point * 0.85, -0.19, 1.9), M(color), rot=(R(90), 0, 0), parent=g, bevel=0.02)
    for sx in (-1, 1):
        sphere(f"{name}Nail{sx}", 0.07, (-point * (w / 2 - 0.3) if sx < 0 else point * 0.75, -0.18, 1.9), M("Iron"), parent=g)
    box(name + "Snow", (w * 0.92, 0.3, 0.2), (-point * 0.15, -0.05, 1.9 + h / 2 + 0.07), M("Snow"), parent=g, bevel=0.09)
    mound(name + "Mound", g, 1.3, 0.8, 0.45, (0, 0.15, -1.95))
    return g


# ------------------------------------------------------------------------------------------------ icones (24 nouvelles)
def icon_bench(root):
    wood, iron = M("WoodLight"), M("IronDark")
    for k in range(3):
        box(f"Seat{k}", (3.6, 0.26, 0.14), (0, -0.4 + k * 0.32, 0), wood, parent=root, bevel=0.05)
    for k in range(2):
        box(f"Back{k}", (3.6, 0.12, 0.3), (0, 0.42 + k * 0.08, 0.5 + k * 0.45), wood, rot=(R(-12), 0, 0), parent=root,
            bevel=0.05)
    for sx in (-1, 1):
        x = sx * 1.45
        prism(f"Side{sx}", [(-0.62, -0.95), (-0.42, -0.95), (-0.32, -0.12), (0.3, -0.12), (0.42, -0.95), (0.62, -0.95),
                            (0.5, -0.02), (0.62, 1.25), (0.5, 1.3), (0.36, -0.02), (-0.5, -0.02)],
              0.14, iron, loc=(x, 0, 0), rot=(0, 0, R(90)), parent=root, bevel=0.03)
        bar(f"Arm{sx}", (x * 1.04, -0.55, 0.42), (x * 1.04, 0.35, 0.55), 0.09, iron, root)
        bar(f"ArmP{sx}", (x * 1.04, -0.55, 0.0), (x * 1.04, -0.55, 0.42), 0.07, iron, root)
    box("SnowSeat", (2.9, 0.5, 0.12), (-0.15, -0.05, 0.12), M("Snow"), parent=root, bevel=0.06)
    view(root, 14, -26)


def icon_snowman(root):
    snow = M("Snow")
    sphere("Base", 1.35, (0, 0, 0), snow, parent=root)
    sphere("Mid", 1.0, (0, 0, 1.85), snow, parent=root)
    sphere("Head", 0.72, (0, 0, 3.25), snow, parent=root)
    cyl("HatBrim", 0.78, 0.08, (0, 0, 3.86), M("IronDark"), parent=root, bevel=0.02)
    cyl("Hat", 0.5, 0.75, (0, 0, 4.26), M("IronDark"), parent=root, bevel=0.05)
    cyl("HatBand", 0.52, 0.16, (0, 0, 4.0), M("Red"), parent=root, bevel=0.02)
    cyl("Nose", 0.13, 0.75, (0, -0.95, 3.2), M("Orange"), rot=(R(90), 0, 0), parent=root, bevel=0.0, r2=0.01)
    for sx in (-1, 1):
        sphere(f"Eye{sx}", 0.09, (sx * 0.26, -0.64, 3.42), M("Coal"), parent=root)
        bar(f"Arm{sx}", (sx * 0.85, -0.1, 2.1), (sx * 2.05, -0.1, 2.9), 0.07, M("WoodDark"), root)
        bar(f"Twig{sx}", (sx * 1.8, -0.1, 2.75), (sx * 2.1, -0.1, 2.5), 0.05, M("WoodDark"), root)
    for k in range(3):
        sphere(f"Btn{k}", 0.1, (0, -0.97 + abs(k - 1) * 0.08, 1.55 + k * 0.38), M("Coal"), parent=root)
    torus("Scarf", 0.68, 0.18, (0, 0, 2.7), M("Red"), parent=root, nv=12)
    box("ScarfTail", (0.34, 0.14, 0.9), (0.45, -0.72, 2.2), M("Red"), rot=(0, R(-12), 0), parent=root, bevel=0.06)
    view(root, 6, 12)


def icon_woodpile(root):
    bark, end, ring = M("Wood"), M("WoodLight"), M("WoodDark")
    rows = [(-1.5, 0.0, 4), (-1.0, 0.86, 3), (-0.5, 1.72, 2)]
    for ri, (x0, z, n) in enumerate(rows):
        for k in range(n):
            x = x0 + k * 1.0
            r = 0.5 + _RND.uniform(-0.04, 0.03)
            cyl(f"Log{ri}{k}", r, 2.4, (x, 0, z), bark, rot=(R(90), 0, 0), parent=root, bevel=0.05, verts=28)
            cyl(f"End{ri}{k}", r * 0.82, 0.05, (x, -1.21, z), end, rot=(R(90), 0, 0), parent=root, bevel=0.0, verts=28)
            torus(f"Ring{ri}{k}", r * 0.38, 0.035, (x, -1.24, z), ring, rot=(R(90), 0, 0), parent=root, nv=8, nu=28)
    box("Snow", (2.2, 2.3, 0.22), (0, 0, 2.28), M("Snow"), parent=root, bevel=0.1)
    box("Snow2", (1.2, 2.2, 0.16), (-1.2, 0, 1.45), M("Snow"), rot=(0, R(30), 0), parent=root, bevel=0.07)
    view(root, 10, 22)


def icon_hearth(root):
    iron, deep = M("Iron"), M("IronDark")
    box("Body", (2.4, 1.8, 2.2), (0, 0, 0), iron, parent=root, bevel=0.14)
    box("Top", (2.7, 2.0, 0.22), (0, 0, 1.18), deep, parent=root, bevel=0.06)
    box("Plinth", (2.6, 1.9, 0.2), (0, 0, -1.15), deep, parent=root, bevel=0.06)
    for sx in (-1, 1):
        cyl(f"Leg{sx}", 0.14, 0.5, (sx * 1.0, -0.7, -1.45), deep, parent=root, bevel=0.03)
    box("DoorFrame", (1.7, 0.1, 1.3), (0, -0.92, 0.0), deep, parent=root, bevel=0.05)
    box("Glow", (1.36, 0.1, 0.98), (0, -0.96, 0.0), M("Lantern", emit=True), parent=root, bevel=0.0)
    for k, (x, h) in enumerate(((-0.3, 0.72), (0.12, 0.92), (0.42, 0.6))):
        prism(f"Flame{k}", [(-0.18, 0), (0.18, 0), (0.08, h * 0.5), (0.0, h), (-0.1, h * 0.45)], 0.04,
              M("Flame", emit=True), loc=(x, -1.03, -0.45), parent=root, bevel=0.0)
    for k in range(3):
        box(f"Bar{k}", (0.07, 0.08, 1.0), (-0.42 + k * 0.42, -1.06, 0), deep, parent=root, bevel=0.0)
    cyl("Pipe", 0.34, 2.0, (0.6, 0.3, 2.25), deep, parent=root, bevel=0.03)
    cyl("PipeRing", 0.4, 0.14, (0.6, 0.3, 1.8), iron, parent=root, bevel=0.03)
    sphere("Knob", 0.12, (0.72, -1.05, 0.0), M("Brass"), parent=root)
    view(root, 10, 20)


def icon_lamp(root):
    iron = M("IronDark")
    cyl("Base", 0.55, 0.4, (0, 0, 0.2), iron, parent=root, bevel=0.08, r2=0.4)
    cyl("Post", 0.24, 5.0, (0, 0, 2.7), iron, parent=root, bevel=0.03)
    torus("Collar", 0.2, 0.07, (0, 0, 4.6), iron, parent=root, nv=10)
    for sx in (-1, 1):
        bar(f"Scroll{sx}", (0, 0, 4.2), (sx * 0.55, 0, 4.9), 0.06, iron, root)
    box("Cage", (1.5, 1.5, 0.16), (0, 0, 5.2), iron, parent=root, bevel=0.04)
    box("Glass", (1.25, 1.25, 1.55), (0, 0, 6.05), M("Lantern", emit=True), parent=root, bevel=0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(f"Rib{sx}{sy}", (0.14, 0.14, 1.65), (sx * 0.66, sy * 0.66, 6.05), iron, parent=root, bevel=0.02)
    cyl("Roof", 1.35, 0.8, (0, 0, 7.2), iron, rot=(0, 0, R(45)), parent=root, bevel=0.05, r2=0.15, verts=4)
    cyl("RoofSnow", 0.9, 0.36, (0, 0, 7.42), M("Snow"), rot=(0, 0, R(45)), parent=root, bevel=0.07, r2=0.14, verts=4)
    sphere("Finial", 0.18, (0, 0, 7.7), iron, parent=root)
    mound("Snow", root, 1.1, 0.8, 0.35)
    view(root, 10, 30)


def icon_lantern(root):
    """Lanterne tempete : reservoir rouge, globe de verre, garde de fil, chapeau, anse."""
    red, steel, glow = M("Red"), M("SteelLight"), M("Lantern", emit=True)
    cyl("Tank", 1.25, 0.8, (0, 0, -1.6), red, parent=root, bevel=0.2)
    cyl("Ring", 1.0, 0.18, (0, 0, -1.1), steel, parent=root, bevel=0.05)
    sphere("Globe", 1.0, (0, 0, 0.1), glow, scale=(0.95, 0.95, 1.25), parent=root)
    prism("Flame", [(-0.18, -0.4), (0.18, -0.4), (0.12, 0.0), (0.0, 0.42), (-0.12, 0.0)], 0.04, M("Flame", emit=True),
          loc=(0, -0.97, 0.05), parent=root, bevel=0.0)
    for sx in (-1, 1):
        bar(f"Wire{sx}", (sx * 1.15, -0.2, -1.1), (sx * 1.1, -0.2, 1.45), 0.07, steel, root)
    torus("Guard", 1.02, 0.06, (0, 0, 0.1), steel, parent=root, nv=8)
    cyl("Cap", 1.0, 0.36, (0, 0, 1.48), red, parent=root, bevel=0.08, r2=0.6)
    cyl("Vent", 0.42, 0.3, (0, 0, 1.78), steel, parent=root, bevel=0.05)
    torus("Bail", 1.25, 0.07, (0, 0, 1.85), steel, rot=(R(90), 0, 0), parent=root, nv=8, arc=(R(15), R(165)))
    sphere("Knob", 0.16, (0.95, -1.05, -1.55), M("Brass"), parent=root)
    view(root, 8, 18)


def _bunting(root, n=5, x0=-2.6, x1=2.6, sag=0.7, z=0.0, size=0.62, cols=None, prefix="B"):
    cols = cols or ["Red", "Cream", "BluePaint", "GreenPaint", "Brass"]
    pts = []
    for i in range(41):
        t = i / 40
        pts.append((x0 + (x1 - x0) * t, 0.0, z - sag * 4 * t * (1 - t)))
    tube(prefix + "Rope", pts, 0.05, M("Rope"), parent=root)
    for k in range(n):
        t = (k + 0.5) / n
        x = x0 + (x1 - x0) * t
        zz = z - sag * 4 * t * (1 - t)
        slope = -sag * 4 * (1 - 2 * t) / (x1 - x0)
        ang = math.atan(slope)
        prism(f"{prefix}Flag{k}", [(-size * 0.55, 0.0), (size * 0.55, 0.0), (0.0, -size * 1.35)], 0.06,
              M(cols[k % len(cols)]), loc=(x, -0.02, zz), rot=(0, ang, 0), parent=root, bevel=0.02)


def icon_bunting(root):
    for sx in (-1, 1):
        cyl(f"Pole{sx}", 0.13, 4.0, (sx * 2.9, 0.1, -0.5), M("WoodDark"), parent=root, bevel=0.03)
        sphere(f"Top{sx}", 0.2, (sx * 2.9, 0.1, 1.55), M("Brass"), parent=root)
    _bunting(root, 5, -2.85, 2.85, 0.9, 1.2, 0.72)
    mound("Snow", root, 3.4, 0.8, 0.35, (0, 0.1, -2.5))
    view(root, 6, 0)


def icon_eve(root):
    star = star_pts(5, 1.55, 0.68)
    prism("Star", star, 0.36, M("Gold"), loc=(0, -0.1, 0.95), parent=root, bevel=0.06)
    _bunting(root, 5, -2.6, 2.6, -0.95, -1.4, 0.58)  # guirlande en sourire sous l'etoile
    for k, (x, z) in enumerate(((-2.0, 1.6), (2.0, 1.5), (-1.4, 2.5), (1.5, 2.4))):
        prism(f"Spark{k}", star_pts(4, 0.28, 0.09), 0.1, M("Brass"), loc=(x, -0.1, z), parent=root, bevel=0.02)
    view(root, 4, 0)


def icon_oldsigngreen(root):
    plank_sign("Sign", root, "GreenPaint", point=-1)
    view(root, 8, 14)


def icon_oldsignblue(root):
    plank_sign("Sign", root, "BluePaint", point=1)
    view(root, 8, -14)


def icon_welcomesign(root):
    wood, dark = M("Wood"), M("WoodDark")
    for sx in (-1, 1):
        cyl(f"Post{sx}", 0.22, 4.4, (sx * 2.0, 0.1, 0.0), dark, parent=root, bevel=0.04)
    box("Board", (4.2, 0.2, 2.0), (0, -0.05, 0.75), M("Plaster"), parent=root, bevel=0.05)
    box("FrameT", (4.5, 0.26, 0.2), (0, -0.07, 1.8), wood, parent=root, bevel=0.04)
    box("FrameB", (4.5, 0.26, 0.2), (0, -0.07, -0.3), wood, parent=root, bevel=0.04)
    prism("Peak", [(-0.9, -0.42), (-0.35, 0.28), (-0.12, 0.02), (0.28, 0.5), (0.85, -0.42)], 0.05, M("Fir"),
          loc=(-0.2, -0.18, 0.8), parent=root, bevel=0.01)
    prism("PeakSnow", [(0.14, 0.32), (0.28, 0.5), (0.42, 0.32), (0.28, 0.38)], 0.05, M("Snow"), loc=(-0.2, -0.2, 0.8),
          parent=root, bevel=0.0)
    cyl("Sun", 0.24, 0.05, (1.15, -0.18, 1.2), M("Gold"), rot=(R(90), 0, 0), parent=root, bevel=0.01)
    gable("Roof", root, 4.4, 0.6, 0.0, 0.85, wall="Wood", roof="WoodDark", loc=(0, 0.05, 1.9), oh=0.2)
    mound("Snow", root, 2.8, 0.9, 0.4, (0, 0.1, -2.2))
    view(root, 8, -12)


def icon_smallspots(root):
    """Petit coin : banc sous un petit sapin, sur une dalle de neige ronde."""
    cyl("Pad", 2.4, 0.3, (0, 0, -0.15), M("Snow"), parent=root, bevel=0.12)
    torus("PadRim", 2.4, 0.08, (0, 0, -0.02), M("Stone"), parent=root, nv=8)
    fir("Fir", root, (1.0, 0.8, 0.0), r=1.05, height=3.3, tiers=3)
    wood, iron = M("WoodLight"), M("IronDark")
    g = node("Bench", root, (-0.6, -0.5, 0.5), rot=(0, 0, R(8)), scale=(0.55, 0.55, 0.55))
    for k in range(2):
        box(f"Seat{k}", (3.0, 0.3, 0.16), (0, -0.2 + k * 0.36, 0), wood, parent=g, bevel=0.05)
    box("Back", (3.0, 0.14, 0.5), (0, 0.4, 0.62), wood, parent=g, bevel=0.05)
    for sx in (-1, 1):
        box(f"Leg{sx}", (0.16, 0.7, 0.85), (sx * 1.2, 0.05, -0.4), iron, parent=g, bevel=0.03)
        box(f"BackP{sx}", (0.14, 0.12, 0.9), (sx * 1.2, 0.44, 0.35), iron, parent=g, bevel=0.03)
    view(root, 18, -18)


def icon_welcomearch(root):
    dark, wood = M("WoodDark"), M("Wood")
    for sx in (-1, 1):
        cyl(f"Log{sx}", 0.36, 4.6, (sx * 2.3, 0, 0), wood, parent=root, bevel=0.06, verts=28)
        cyl(f"Cap{sx}", 0.42, 0.2, (sx * 2.3, 0, -2.2), M("Stone"), parent=root, bevel=0.05)
        bar(f"Brace{sx}", (sx * 2.25, -0.05, 1.2), (sx * 1.3, -0.05, 2.15), 0.12, dark, root)
    cyl("Beam", 0.3, 5.6, (0, 0, 2.25), wood, rot=(0, R(90), 0), parent=root, bevel=0.05, verts=28)
    gable("Roof", root, 5.8, 1.0, 0.0, 0.95, roof="WoodDark", loc=(0, 0, 2.5), oh=0.25)
    for sx in (-1, 1):
        bar(f"Chain{sx}", (sx * 0.95, -0.1, 2.0), (sx * 0.95, -0.1, 1.5), 0.04, M("Iron"), root)
    box("Board", (2.4, 0.16, 0.75), (0, -0.1, 1.2), M("Plaster"), parent=root, bevel=0.05)
    box("BoardFrame", (2.6, 0.12, 0.95), (0, -0.04, 1.2), dark, parent=root, bevel=0.04)
    for sx in (-1, 1):
        box(f"Lamp{sx}", (0.36, 0.36, 0.5), (sx * 2.3, -0.42, 0.7), M("Lantern", emit=True), parent=root, bevel=0.04)
        cyl(f"LampTop{sx}", 0.3, 0.2, (sx * 2.3, -0.42, 1.03), M("IronDark"), rot=(0, 0, R(45)), parent=root,
            bevel=0.02, r2=0.06, verts=4)
    mound("Snow", root, 3.4, 1.0, 0.35, (0, 0, -2.35))
    view(root, 8, 10)


def icon_villagegate(root):
    stone, dark = M("Stone"), M("StoneDark")
    for sx in (-1, 1):
        box(f"Pillar{sx}", (1.0, 1.0, 3.6), (sx * 2.2, 0, 0), stone, parent=root, bevel=0.06)
        for k in range(3):
            box(f"Course{sx}{k}", (1.04, 1.04, 0.08), (sx * 2.2, 0, -1.1 + k * 1.0), dark, parent=root, bevel=0.0)
        box(f"Cap{sx}", (1.3, 1.3, 0.3), (sx * 2.2, 0, 1.95), dark, parent=root, bevel=0.06)
        box(f"CapSnow{sx}", (1.2, 1.2, 0.26), (sx * 2.2, 0, 2.2), M("Snow"), parent=root, bevel=0.11)
        sphere(f"Lamp{sx}", 0.28, (sx * 2.2, -0.62, 0.9), M("Lantern", emit=True), parent=root)
    for sx in (-1, 1):
        g = node(f"Leaf{sx}", root, (sx * 0.85, 0, -0.35))
        for k in range(4):
            box(f"Plank{sx}{k}", (0.36, 0.16, 2.7 - abs(k - 1.5) * 0.0 + (k if sx < 0 else 3 - k) * 0.12),
                (-sx * 0.0 + (k - 1.5) * 0.4, 0, 0), M("Wood"), parent=g, bevel=0.03)
        box(f"RailT{sx}", (1.65, 0.12, 0.2), (0, -0.12, 0.8), M("WoodDark"), parent=g, bevel=0.03)
        box(f"RailB{sx}", (1.65, 0.12, 0.2), (0, -0.12, -0.8), M("WoodDark"), parent=g, bevel=0.03)
        box(f"Diag{sx}", (0.18, 0.1, 1.9), (0, -0.16, 0), M("WoodDark"), rot=(0, R(sx * 42), 0), parent=g, bevel=0.03)
        sphere(f"Ring{sx}", 0.1, (-sx * 0.7, -0.24, 0.1), M("Brass"), parent=g)
    view(root, 10, -10)


def icon_skilockers(root):
    paint, dark = M("BluePaint"), M("WoodDark")
    box("Cab", (3.0, 1.2, 3.4), (0, 0, 0), M("Wood"), parent=root, bevel=0.07)
    box("Top", (3.2, 1.35, 0.2), (0, 0, 1.8), dark, parent=root, bevel=0.05)
    box("TopSnow", (3.0, 1.2, 0.2), (0, 0, 2.0), M("Snow"), parent=root, bevel=0.09)
    for i in range(2):
        for j in range(3):
            x, z = -0.72 + i * 1.44, 1.05 - j * 1.06
            box(f"Door{i}{j}", (1.3, 0.08, 0.94), (x, -0.62, z), paint, parent=root, bevel=0.04)
            box(f"Plate{i}{j}", (0.36, 0.05, 0.2), (x, -0.68, z + 0.25), M("Brass"), parent=root, bevel=0.01)
            sphere(f"Knob{i}{j}", 0.07, (x + 0.48, -0.7, z), M("Brass"), parent=root)
    box("Lock", (0.3, 0.12, 0.28), (0.72 + 0.48, -0.74, -1.12 - 0.18), M("Brass"), parent=root, bevel=0.04)
    torus("Shackle", 0.11, 0.035, (1.2, -0.74, -1.18), M("SteelLight"), rot=(R(90), 0, 0), parent=root, nv=8,
          arc=(0, math.pi))
    for k, x in enumerate((1.75, 1.98)):
        g = node(f"Ski{k}", root, (x, -0.2, -0.1), rot=(0, R(-9 - k * 3), 0))
        box(f"SkiB{k}", (0.24, 0.08, 3.6), (0, 0, 0), M("Red"), parent=g, bevel=0.03)
        box(f"SkiT{k}", (0.24, 0.08, 0.5), (0, -0.14, 1.95), M("Red"), rot=(R(30), 0, 0), parent=g, bevel=0.03)
    view(root, 8, -16)


def icon_pack(root):
    red, cream = M("Red"), M("Cream")
    box("Bag", (3.2, 1.5, 2.2), (0, 0, 0), red, parent=root, bevel=0.42, seg=5)
    box("Zip", (3.0, 1.56, 0.12), (0, 0, 0.75), M("RedLight"), parent=root, bevel=0.05)
    bar("Handle", (-0.7, 0, 1.15), (0.7, 0, 1.15), 0.12, M("Leather"), root)
    for sx in (-1, 1):
        bar(f"HandleS{sx}", (sx * 0.7, 0, 1.15), (sx * 0.85, 0, 0.9), 0.1, M("Leather"), root)
    box("CrossV", (0.5, 0.1, 1.4), (0, -0.78, -0.1), cream, parent=root, bevel=0.04)
    box("CrossH", (1.4, 0.1, 0.5), (0, -0.78, -0.1), cream, parent=root, bevel=0.04)
    for sx in (-1, 1):
        box(f"Buckle{sx}", (0.3, 0.1, 0.24), (sx * 1.25, -0.78, 0.75), M("Brass"), parent=root, bevel=0.03)
    view(root, 12, -18)


def icon_snack(root):
    """Gaufre : grille en relief, creme et fruit rouge, sur une serviette de papier."""
    box("Napkin", (3.6, 3.0, 0.08), (0, 0, -0.35), M("Cream"), rot=(0, 0, R(-8)), parent=root, bevel=0.03)
    box("Waffle", (3.0, 2.3, 0.42), (0, 0, 0), M("Waffle"), parent=root, bevel=0.14)
    for i in range(4):
        for j in range(3):
            box(f"Cell{i}{j}", (0.5, 0.48, 0.1), (-1.05 + i * 0.7, -0.7 + j * 0.7, 0.2), M("WaffleDeep"), parent=root,
                bevel=0.04)
    for k, (x, y, r) in enumerate(((0.3, -0.1, 0.55), (0.75, 0.15, 0.42), (-0.1, 0.25, 0.4), (0.4, 0.1, 0.32))):
        sphere(f"Cream{k}", r, (x, y, 0.42 + r * 0.25), M("Cream2"), scale=(1, 1, 0.7), parent=root)
    sphere("Berry", 0.3, (0.45, -0.35, 0.92), M("Berry"), scale=(1, 1, 1.15), parent=root)
    prism("Leaf", [(-0.15, 0), (0.15, 0), (0, 0.22)], 0.06, M("GreenPaint"), loc=(0.45, -0.38, 1.2), parent=root, bevel=0.0)
    view(root, 42, -14)


def icon_hire(root):
    """Embauche : silhouette du futur employe et son badge de laiton etoile."""
    bust("P", root, (0, 0.3, 0), jacket="Jacket", hat="GreenPaint", collar="Cream")
    g = node("Badge", root, (0.95, -1.2, -1.85), rot=(0, R(-8), 0))
    cyl("Disc", 0.72, 0.16, (0, 0, 0), M("Brass"), rot=(R(90), 0, 0), parent=g, bevel=0.05)
    torus("Rim", 0.62, 0.05, (0, -0.09, 0), M("BrassDeep"), rot=(R(90), 0, 0), parent=g, nv=8)
    prism("Star", star_pts(5, 0.42, 0.18), 0.08, M("Gold"), loc=(0, -0.12, 0), parent=g, bevel=0.02)
    for sx in (-1, 1):
        prism(f"Ribbon{sx}", [(-0.16, 0), (0.16, 0), (0.16, -0.7), (0, -0.55), (-0.16, -0.7)], 0.05, M("Red"),
              loc=(sx * 0.28, 0.06, -0.45), rot=(0, R(-sx * 12), 0), parent=g, bevel=0.0)
    view(root, 4, 10)


def icon_villageigloo(root):
    ice = M("Ice")
    cut = cutter("Cut", "box", (8, 8, 4), (0, 0, -2), parent=root)
    sphere("Dome", 2.2, (0, 0, 0), ice, scale=(1, 1, 0.9), parent=root, cutters=(cut,))
    for k, z in enumerate((0.55, 1.1, 1.55)):
        r = 2.2 * math.sqrt(max(0.0, 1 - (z / (2.2 * 0.9)) ** 2))
        torus(f"Course{k}", r + 0.01, 0.045, (0, 0, z), M("Glacier"), parent=root, nv=8, nu=48)
    for k in range(5):
        a = R(-140 + k * 25)
        bar(f"Joint{k}", (2.18 * math.cos(a), 2.18 * math.sin(a), 0.05),
            (2.05 * math.cos(a), 2.05 * math.sin(a), 0.5), 0.04, M("Glacier"), root)
    g = node("Tunnel", root, (0.25, -1.8, 0))
    cutt = cutter("CutT", "box", (3, 3, 2), (0, 0, -1), parent=g)
    sphere("TunnelArch", 1.0, (0, 0, 0), ice, scale=(0.95, 1.0, 1.0), parent=g, cutters=(cutt,))
    cut2 = cutter("CutD", "box", (3, 3, 2), (0, 0, -1), parent=g)
    sphere("Door", 0.62, (0, -0.55, 0), M("Lantern", emit=True), scale=(0.95, 0.6, 1.1), parent=g, cutters=(cut2,))
    mound("Base", root, 3.0, 2.8, 0.25, (0, 0, 0))
    view(root, 14, -18)


def _groomer(root, side=False):
    """Dameuse a chenilles : caisse rouge, cabine vitree, lame a l'avant, fraise a l'arriere, chenilles."""
    body, dark, glass, steel = M("Red"), M("IronDark"), M("Frost"), M("Steel")
    g = node("Groomer", root)
    for sy in (-1, 1):
        box(f"Track{sy}", (4.0, 0.75, 1.0), (0, sy * 1.15, 0.5), dark, parent=g, bevel=0.42, seg=5)
        for k in range(9):
            box(f"Cleat{sy}{k}", (0.12, 0.8, 0.14), (-1.75 + k * 0.44, sy * 1.15, 1.02), M("Steel"), parent=g, bevel=0.02)
        for k in range(3):
            cyl(f"Wheel{sy}{k}", 0.3, 0.1, (-1.2 + k * 1.2, sy * 1.15 - sy * 0.42, 0.5), M("Slate"),
                rot=(R(90), 0, 0), parent=g, bevel=0.02)
    box("Body", (3.6, 2.2, 0.8), (0.1, 0, 1.35), body, parent=g, bevel=0.12)
    box("Cab", (1.7, 1.9, 1.35), (0.75, 0, 2.4), body, parent=g, bevel=0.12)
    box("Windshield", (0.12, 1.6, 0.9), (1.62, 0, 2.5), glass, rot=(0, R(-12), 0), parent=g, bevel=0.03)
    box("SideWin", (1.2, 0.08, 0.8), (0.72, -0.96, 2.5), glass, parent=g, bevel=0.02)
    box("Roof", (1.8, 2.0, 0.14), (0.75, 0, 3.12), M("IronDark"), parent=g, bevel=0.04)
    sphere("Beacon", 0.2, (0.5, 0, 3.3), M("Amber", emit=True), parent=g)
    box("Hood", (1.3, 2.0, 0.3), (-0.95, 0, 1.85), body, parent=g, bevel=0.1)
    box("Blade", (0.32, 3.2, 1.0), (2.55, 0, 0.6), steel, rot=(0, R(10), 0), parent=g, bevel=0.06)
    for sy in (-1, 1):
        bar(f"Arm{sy}", (1.7, sy * 0.8, 1.1), (2.45, sy * 0.8, 0.75), 0.1, dark, g)
    box("Tiller", (1.0, 2.6, 0.7), (-2.55, 0, 0.55), M("Slate"), parent=g, bevel=0.1)
    box("Comb", (0.5, 2.6, 0.12), (-3.2, 0, 0.22), M("Steel"), rot=(0, R(-20), 0), parent=g, bevel=0.03)
    return g


def icon_groomer(root):
    _groomer(root)
    view(root, 14, -34)


def icon_groomermachine(root):
    """Dameuse de profil, chenille bien visible (reglages de la machine)."""
    _groomer(root)
    view(root, 4, -4)
    for k in range(4):
        sphere(f"Puff{k}", 0.25 + k * 0.06, (-3.4 - k * 0.42, -1.4, 0.6 + k * 0.32), M("Snow"), parent=root)


def icon_pis(root):
    """Pistes : dameuse qui laisse un velours de neige strie, piquet de piste."""
    g = _groomer(root)
    g.scale = (0.7, 0.7, 0.7)
    g.location = (1.4, 0, 0.35)
    cut = cutter("Cut", "box", (12, 6, 3), (0, 0, -1.5), parent=root)
    sphere("Slope", 1.0, (-0.5, 0, 0.0), M("Snow"), scale=(4.6, 2.3, 0.5), parent=root, cutters=(cut,))
    for k in range(5):
        box(f"Cord{k}", (3.6, 0.07, 0.06), (-1.7, -0.9 + k * 0.42, 0.36 + (0.02 if k % 2 else 0)), M("Frost"), parent=root,
            bevel=0.0)
    cyl("Pole", 0.1, 3.0, (-3.4, -0.6, 1.4), M("BluePaint"), parent=root, bevel=0.02)
    for k in range(3):
        cyl(f"PoleBand{k}", 0.115, 0.3, (-3.4, -0.6, 2.3 - k * 0.6), M("Cream"), parent=root, bevel=0.0)
    view(root, 18, -26)


def icon_beacon(root):
    """Gyrophare de station (ambre, pas de police) : socle de fer, dome ambre, rayons de laiton."""
    box("Base", (2.6, 1.4, 0.5), (0, 0, -1.0), M("IronDark"), parent=root, bevel=0.12)
    cyl("Foot", 1.05, 0.35, (0, 0, -0.6), M("Iron"), parent=root, bevel=0.06)
    cut = cutter("Cut", "box", (4, 4, 2), (0, 0, -1.4), parent=root)
    sphere("Dome", 1.0, (0, 0, -0.42), M("Amber", emit=True), scale=(1, 1, 1.25), parent=root, cutters=(cut,))
    cyl("Lamp", 0.38, 0.6, (0, -0.2, 0.1), M("Flame", emit=True), parent=root, bevel=0.05)
    torus("Cage", 0.98, 0.05, (0, 0, 0.0), M("Iron"), parent=root, nv=8)
    sphere("Cap", 0.16, (0, 0, 0.88), M("Iron"), parent=root)
    for k, a in enumerate((150, 120, 90, 60, 30)):
        aa = R(a)
        d0, d1 = 1.55, 2.35 if k % 2 == 0 else 2.05
        prism(f"Ray{k}", [(-0.12, d0), (0.12, d0), (0.04, d1), (-0.04, d1)], 0.08, M("Gold"),
              loc=(0, -0.1, -0.35), rot=(0, R(90 - a), 0), parent=root, bevel=0.01)
    view(root, 8, 0)


def icon_marcel(root):
    """Marcel, vieux guide : chapeau de feutre a ruban rouge, sourcils et moustache blancs, echarpe rouge."""
    cut = cutter("Cut", "box", (6, 6, 3), (0, 0, -3.65), parent=root)
    sphere("Body", 1.6, (0, 0, -1.55), M("GreenPaint"), scale=(1.25, 0.8, 0.8), parent=root, cutters=(cut,))
    box("Strap", (0.3, 0.12, 1.8), (-0.85, -1.1, -1.3), M("Leather"), rot=(0, R(-28), 0), parent=root, bevel=0.05)
    cyl("Scarf", 0.68, 0.55, (0, 0, -0.62), M("Red"), parent=root, bevel=0.14)
    sphere("Head", 0.98, (0, 0, 0.32), M("Skin"), parent=root)
    sphere("Nose", 0.26, (0, -0.98, 0.18), M("Skin", ), parent=root)
    for sx in (-1, 1):
        sphere(f"Ear{sx}", 0.22, (sx * 0.95, 0, 0.3), M("Skin"), scale=(0.6, 1, 1), parent=root)
        sphere(f"Stache{sx}", 0.42, (sx * 0.36, -0.86, -0.08), M("Beard"), scale=(1.05, 0.5, 0.48),
               rot=(0, R(sx * 18), 0), parent=root)
        sphere(f"Brow{sx}", 0.26, (sx * 0.36, -0.82, 0.62), M("Beard"), scale=(1.1, 0.5, 0.4), rot=(0, R(-sx * 10), 0),
               parent=root)
        sphere(f"Eye{sx}", 0.08, (sx * 0.34, -0.9, 0.44), M("Coal"), parent=root)
        sphere(f"Side{sx}", 0.32, (sx * 0.78, -0.3, 0.05), M("Beard"), scale=(0.6, 0.8, 1.0), parent=root)
    cyl("Brim", 1.55, 0.12, (0, 0, 0.95), M("Felt"), rot=(R(-4), 0, 0), parent=root, bevel=0.05)
    cyl("Crown", 0.95, 0.9, (0, 0.05, 1.42), M("Felt"), parent=root, bevel=0.22, r2=0.78)
    cyl("Band", 0.97, 0.22, (0, 0.05, 1.12), M("Red"), parent=root, bevel=0.03, r2=0.93)
    prism("Feather", [(0, 0), (0.12, 0.2), (0.1, 0.95), (0.0, 1.05), (-0.06, 0.4)], 0.05, M("Fir"),
          loc=(0.78, -0.3, 1.1), rot=(0, R(-24), 0), parent=root, bevel=0.0)
    view(root, 4, 14)


# ------------------------------------------------------------------------------------------------ icones (35 a distinguer)
def icon_rental(root):
    """Location : petite cabane, deux paires de skis appuyees contre le mur."""
    gable("Hut", root, 3.0, 2.2, 1.9, 1.15, wall="Wood", roof="WoodDark")
    door("Door", root, -0.55, 0.8, 1.45, -1.1)
    box("Counter", (1.2, 0.3, 0.14), (0.75, -1.25, 0.95), M("WoodLight"), parent=root, bevel=0.04)
    window("Win", root, 0.75, 1.35, 1.0, 0.65, -1.1)
    for k, (x, col) in enumerate(((1.75, "BluePaint"), (2.05, "BluePaint"), (2.45, "Red"), (2.75, "Red"))):
        g = node(f"Ski{k}", root, (x, -0.9, 1.4), rot=(0, R(-14 + k * 2), 0))
        box(f"SkiB{k}", (0.22, 0.08, 3.0), (0, 0, 0), M(col), parent=g, bevel=0.03)
        box(f"SkiT{k}", (0.22, 0.08, 0.45), (0, -0.13, 1.65), M(col), rot=(R(30), 0, 0), parent=g, bevel=0.03)
    mound("Snow", root, 2.6, 1.6, 0.3, (0.3, 0, 0))
    view(root, 12, -14)


def icon_oldstation(root):
    """Vieille station en ruine : cabane grise penchee, toit creve (chevrons a nu), fenetre condamnee, roue de
    l'ancien teleski rouillee au sol."""
    g = node("Ruin", root, rot=(0, R(4), 0))
    wall, dark = M("Weather"), M("WeatherDark")
    box("Walls", (3.2, 2.2, 2.0), (0, 0, 1.0), wall, parent=g, bevel=0.03)
    prism("Gable", [(-1.6, 1.98), (1.6, 1.98), (0, 3.05)], 2.2, wall, parent=g, bevel=0.02)
    ang = math.atan2(1.07, 1.6)
    box("RoofL", (2.15, 2.6, 0.14), (-0.88, 0, 2.62), dark, rot=(0, -ang, 0), parent=g, bevel=0.02)
    for k in range(4):
        box(f"Rafter{k}", (2.0, 0.12, 0.12), (0.92, -1.0 + k * 0.66, 2.5), M("WoodDark"), rot=(0, ang, 0), parent=g,
            bevel=0.0)
    box("RoofScrap", (2.1, 0.8, 0.13), (0.95, 0.85, 2.52), dark, rot=(0, ang + R(4), 0), parent=g, bevel=0.02)
    box("SnowL", (1.8, 2.3, 0.18), (-0.88, 0, 2.78), M("Snow"), rot=(0, -ang, 0), parent=g, bevel=0.08)
    box("Win", (0.9, 0.06, 0.8), (0.75, -1.13, 1.25), M("Coal"), parent=g, bevel=0.0)
    for s in (-1, 1):
        box(f"Board{s}", (1.15, 0.08, 0.16), (0.75, -1.2, 1.25), M("Wood"), rot=(0, R(s * 33), 0), parent=g, bevel=0.02)
    box("Door", (0.8, 0.08, 1.4), (-0.75, -1.13, 0.7), M("WoodDark"), rot=(0, R(6), 0), parent=g, bevel=0.02)
    cyl("Wheel", 0.75, 0.16, (2.4, -0.9, 0.35), M("Copper"), rot=(R(80), 0, R(20)), parent=root, bevel=0.04)
    torus("WheelRim", 0.7, 0.07, (2.4, -0.9, 0.35), M("IronDark"), rot=(R(80), 0, R(20)), parent=root, nv=8)
    mound("Drift", root, 2.9, 1.9, 0.45, (0.2, 0, 0))
    view(root, 12, -16)


def icon_village(root):
    gable("H1", root, 2.0, 1.8, 1.7, 1.0, wall="Wood", loc=(-1.6, 0.6, 0))
    gable("H2", root, 2.2, 2.0, 2.4, 1.2, wall="Plaster", roof="WoodDark", gwall="Wood", loc=(0.3, 0, 0))
    gable("H3", root, 1.8, 1.6, 1.5, 0.95, wall="WoodLight", loc=(2.0, -0.6, 0))
    window("W1", root, -1.6, 1.0, 0.6, 0.5, 0.6 - 0.9)
    window("W2a", root, 0.3, 1.7, 0.7, 0.55, -1.0)
    door("D2", root, 0.3, 0.7, 1.1, -1.0)
    window("W3", root, 2.0, 0.85, 0.55, 0.5, -0.6 - 0.8)
    mound("Snow", root, 4.0, 2.0, 0.3, (0.2, 0, 0))
    view(root, 12, -10)


def icon_villagelodge(root):
    """Gite : grand chalet a deux niveaux, balcon de bois sur toute la facade, soubassement de pierre."""
    gable("Lodge", root, 4.4, 3.0, 3.0, 1.6, wall="Wood", roof="WoodDark", oh=0.35)
    box("Stone", (4.5, 3.1, 1.2), (0, 0, 0.6), M("Stone"), parent=root, bevel=0.05)
    door("Door", root, 0, 0.8, 1.2, -1.55, m="WoodDark")
    for x in (-1.45, 1.45):
        window(f"Wl{x}", root, x, 0.65, 0.7, 0.55, -1.55)
    box("Balcony", (4.7, 0.7, 0.14), (0, -1.85, 1.75), M("WoodDark"), parent=root, bevel=0.03)
    box("Rail", (4.7, 0.1, 0.14), (0, -2.15, 2.35), M("WoodDark"), parent=root, bevel=0.03)
    for k in range(12):
        box(f"Bal{k}", (0.14, 0.08, 0.6), (-2.2 + k * 0.4, -2.15, 2.03), M("WoodLight"), parent=root, bevel=0.02)
    for x in (-1.2, 0, 1.2):
        window(f"Wu{x}", root, x, 2.55, 0.6, 0.6, -1.5)
    window("Wg", root, 0, 3.55, 0.55, 0.45, -1.5)
    mound("Snow", root, 3.4, 2.4, 0.3)
    view(root, 12, -12)


def icon_chalet(root):
    """Chalet : petit et trapu, soubassement de pierre, grand toit bas, cheminee qui fume."""
    gable("C", root, 3.4, 2.6, 1.9, 1.05, wall="WoodLight", roof="WoodDark", oh=0.45)
    box("Base", (3.5, 2.7, 0.8), (0, 0, 0.4), M("Stone"), parent=root, bevel=0.05)
    door("Door", root, -0.75, 0.75, 1.35, -1.3)
    window("W", root, 0.75, 1.15, 0.8, 0.65, -1.3)
    for k, dx in enumerate((-0.6, 0.6)):
        box(f"Shut{k}", (0.24, 0.05, 0.8), (0.75 + dx, -1.36, 1.15), M("Red"), parent=root, bevel=0.02)
    window("Wg", root, 0, 2.35, 0.5, 0.4, -1.3)
    box("Chimney", (0.45, 0.45, 1.2), (0.95, 0.4, 3.0), M("Stone"), parent=root, bevel=0.04)
    box("ChimSnow", (0.55, 0.55, 0.14), (0.95, 0.4, 3.62), M("Snow"), parent=root, bevel=0.06)
    for k in range(3):
        sphere(f"Smoke{k}", 0.22 + k * 0.08, (1.05 + k * 0.22, 0.4, 3.95 + k * 0.42), M("Frost"), parent=root)
    mound("Snow", root, 2.6, 2.0, 0.3)
    view(root, 12, -14)


def icon_summit(root):
    """Chalet du sommet : pic rocheux enneige derriere un petit chalet."""
    rock, snow = M("Stone"), M("Snow")
    prism("Peak", [(-3.0, 0.0), (-0.4, 4.6), (0.4, 3.9), (1.1, 4.4), (3.2, 0.0)], 1.0, rock, loc=(0, 1.2, 0), parent=root,
          bevel=0.08)
    prism("PeakSnow", [(-1.2, 3.0), (-0.4, 4.6), (0.4, 3.9), (1.1, 4.4), (1.9, 2.9), (1.1, 3.3), (0.4, 3.1),
                       (-0.4, 3.5)], 1.05, snow, loc=(0, 1.15, 0), parent=root, bevel=0.06)
    gable("C", root, 2.0, 1.6, 1.15, 0.8, wall="WoodLight", roof="WoodDark", loc=(0.4, -0.6, 0), oh=0.25)
    window("W", root, 0.4, 0.6, 0.6, 0.45, -1.4)
    cyl("Flag", 0.04, 0.9, (1.1, 1.0, 4.85), M("IronDark"), parent=root, bevel=0.0)
    prism("Pennant", [(0, 0), (0.55, -0.15), (0, -0.32)], 0.04, M("Red"), loc=(1.12, 0.98, 5.28), parent=root, bevel=0.0)
    mound("Snow", root, 3.3, 1.8, 0.35, (0, -0.2, 0))
    view(root, 8, -8)


def icon_vil(root):
    """Village : deux maisons et le clocher pointu de la chapelle."""
    gable("H1", root, 2.0, 1.8, 1.6, 1.0, wall="Wood", loc=(-1.9, -0.3, 0))
    gable("H2", root, 1.9, 1.7, 1.5, 0.9, wall="WoodLight", loc=(1.9, -0.4, 0))
    box("Tower", (1.4, 1.4, 4.0), (0, 0.6, 2.0), M("Plaster"), parent=root, bevel=0.05)
    box("Belfry", (0.7, 0.1, 0.9), (0, -0.13, 3.3), M("Coal"), parent=root, bevel=0.0)
    cyl("Bell", 0.22, 0.4, (0, -0.1, 3.3), M("Brass"), parent=root, bevel=0.05, r2=0.12)
    cyl("Spire", 1.15, 2.4, (0, 0.6, 5.2), M("Slate"), rot=(0, 0, R(45)), parent=root, bevel=0.03, r2=0.0, verts=4)
    cyl("SpireSnow", 0.95, 0.9, (0, 0.6, 4.4), M("Snow"), rot=(0, 0, R(45)), parent=root, bevel=0.04, r2=0.72, verts=4)
    cyl("Cross", 0.05, 0.7, (0, 0.6, 6.7), M("Gold"), parent=root, bevel=0.0)
    box("CrossBar", (0.36, 0.08, 0.08), (0, 0.6, 6.8), M("Gold"), parent=root, bevel=0.0)
    window("W1", root, -1.9, 0.85, 0.6, 0.5, -1.2)
    window("W2", root, 1.9, 0.8, 0.55, 0.5, -1.25)
    box("Clock", (0.6, 0.08, 0.6), (0, -0.13, 2.3), M("Cream"), parent=root, bevel=0.05)
    mound("Snow", root, 3.9, 1.8, 0.3, (0, 0, 0))
    view(root, 10, -6)


def icon_station(root):
    """Station : grand sapin et petit teleski sur une bosse de neige (paysage de la station)."""
    mound("Hill", root, 3.6, 1.8, 1.2, (0, 0, 0))
    fir("Fir", root, (-1.8, -0.4, 0.4), r=1.1, height=3.6, tiers=3)
    for k, (x, z, h) in enumerate(((0.2, 0.9, 2.4), (2.4, 0.2, 2.0))):
        cyl(f"Pylon{k}", 0.17, h, (x, 0, z + h / 2), M("Steel"), parent=root, bevel=0.0)
        box(f"Head{k}", (1.0, 0.26, 0.22), (x, 0, z + h), M("IronDark"), parent=root, bevel=0.05)
    bar("Cable", (-0.7, -0.15, 3.55), (3.3, -0.15, 2.1), 0.06, M("IronDark"), root)
    for k, t in enumerate((0.45, 0.82)):
        x = -0.7 + 4.0 * t
        z = 3.55 - 1.45 * t
        bar(f"Hang{k}", (x, -0.17, z), (x, -0.17, z - 1.0), 0.05, M("Iron"), root)
        cyl(f"Disc{k}", 0.26, 0.1, (x, -0.17, z - 1.05), M("Red"), rot=(R(90), 0, 0), parent=root, bevel=0.03)
    view(root, 12, -6)


def icon_firsmall(root):
    fir("F", root, r=1.6, height=2.6, tiers=2, trunk=0.5)
    mound("Snow", root, 1.9, 1.6, 0.35)
    view(root, 14, 0)


def icon_firlarge(root):
    fir("F", root, r=1.5, height=7.4, tiers=5, trunk=0.9, snow=0.3)
    view(root, 8, 0)


def icon_tree(root):
    """Pin de montagne : tronc tortueux visible, trois touffes de branches arrondies."""
    wood = M("Wood")
    bar("Trunk0", (0, 0, 0), (0.25, 0, 2.0), 0.28, wood, root)
    bar("Trunk1", (0.25, 0, 2.0), (-0.15, 0, 3.6), 0.22, wood, root)
    bar("Branch0", (0.2, 0, 1.6), (1.4, 0, 2.4), 0.13, wood, root)
    bar("Branch1", (0.05, 0, 2.6), (-1.3, 0, 3.0), 0.12, wood, root)
    for k, (x, z, sx, sz) in enumerate(((1.45, 2.65, 1.05, 0.62), (-1.35, 3.25, 1.05, 0.6), (-0.1, 4.15, 1.3, 0.75))):
        sphere(f"Tuft{k}", 1.0, (x, 0, z), M("Fir"), scale=(sx, 0.8, sz), parent=root)
        sphere(f"TuftSnow{k}", 1.0, (x - 0.05, -0.02, z + sz * 0.42), M("Snow"), scale=(sx * 0.82, 0.68, sz * 0.4),
               parent=root)
    mound("Snow", root, 1.6, 1.2, 0.3)
    view(root, 6, 0)


def icon_firsnow(root):
    fir("F", root, r=1.7, height=4.8, tiers=3, snow=0.82, col="Fir")
    for k, (x, z) in enumerate(((-1.0, 1.1), (1.1, 1.0), (-0.75, 2.3), (0.8, 2.2))):
        sphere(f"Clump{k}", 0.34, (x, -0.95 + abs(x) * 0.25, z), M("Snow"), scale=(1.3, 0.8, 0.7), parent=root)
    mound("Snow", root, 2.2, 1.7, 0.45)
    view(root, 10, 0)


def icon_villagetree(root):
    """Sapin du village decore : boules rouges, guirlande lumineuse, etoile doree."""
    fir("F", root, r=1.8, height=5.0, tiers=3, snow=0.25, rim=False)
    cols = ["Red", "Brass", "BluePaint", "Red", "Gold", "Red"]
    spots = [(-0.9, 1.05), (0.65, 1.25), (-0.2, 1.9), (0.75, 2.6), (-0.55, 2.95), (0.15, 3.7), (1.25, 0.7), (-1.3, 0.6)]
    for k, (x, z) in enumerate(spots):
        sphere(f"Ball{k}", 0.2, (x, -1.25 + (z / 5.0) * 0.9 + abs(x) * 0.15, z), M(cols[k % len(cols)]), parent=root)
    pts = []
    for i in range(60):
        t = i / 59
        z = 0.6 + t * 3.4
        rr = 1.75 * (1 - t * 0.78)
        a = R(-160) + t * R(560)
        pts.append((rr * math.cos(a), rr * math.sin(a) - 0.05, z))
    tube("Garland", pts, 0.06, M("Gold"), parent=root)
    for i in range(0, 60, 6):
        x, y, z = pts[i]
        if y < 0.1:
            sphere(f"Light{i}", 0.12, (x, y - 0.06, z), M("Lantern", emit=True), parent=root)
    prism("Star", star_pts(5, 0.6, 0.26), 0.2, M("Gold"), loc=(0, -0.1, 5.55), parent=root, bevel=0.04)
    view(root, 8, 0)


def icon_treehouse(root):
    """Cabane dans l'arbre : plateforme et petite cabane sur un gros tronc, echelle."""
    cyl("Trunk", 0.45, 6.2, (0, 0.3, 3.1), M("Wood"), parent=root, bevel=0.05, r2=0.32)
    for k, (z, r, h) in enumerate(((5.4, 1.5, 1.6), (6.4, 1.1, 1.4), (7.2, 0.7, 1.1))):
        cyl(f"Crown{k}", r, h, (0.2, 0.6, z + h / 2), M("Fir"), parent=root, bevel=0.05, r2=0.0, verts=40)
        cyl(f"CrownS{k}", r * 0.5, h * 0.45, (0.2, 0.6, z + h * 0.78), M("Snow"), parent=root, bevel=0.04, r2=0.0, verts=40)
    box("Deck", (3.2, 2.2, 0.2), (0, 0, 2.6), M("WoodDark"), parent=root, bevel=0.04)
    for sx in (-1, 1):
        bar(f"Strut{sx}", (sx * 1.4, -0.9, 2.5), (sx * 0.3, -0.2, 1.2), 0.09, M("WoodDark"), root)
    gable("Hut", root, 1.9, 1.6, 1.3, 0.8, wall="WoodLight", roof="WoodDark", loc=(0.2, 0.1, 2.7), oh=0.2)
    window("W", root, 0.2, 3.35, 0.55, 0.45, -0.7)
    box("Rail", (3.2, 0.08, 0.1), (0, -1.08, 3.15), M("WoodDark"), parent=root, bevel=0.02)
    for k in range(7):
        box(f"Bal{k}", (0.08, 0.08, 0.5), (-1.5 + k * 0.5, -1.08, 2.9), M("WoodDark"), parent=root, bevel=0.0)
    for sx in (-1, 1):
        bar(f"LadS{sx}", (-1.0 + sx * 0.3, -1.6, 0.0), (-1.0 + sx * 0.3, -1.1, 2.6), 0.06, M("WoodLight"), root)
    for k in range(5):
        z = 0.45 + k * 0.45
        y = -1.6 + 0.5 * (z / 2.6)
        bar(f"Rung{k}", (-1.3, y, z), (-0.7, y, z), 0.045, M("WoodLight"), root)
    mound("Snow", root, 1.8, 1.4, 0.3)
    view(root, 8, -10)


def icon_counter(root):
    """Guichet : kiosque de bois, auvent raye rouge et creme, ouverture et tablette, petite cloche."""
    box("Kiosk", (3.0, 2.0, 2.6), (0, 0, 1.3), M("Wood"), parent=root, bevel=0.06)
    box("Opening", (1.9, 0.1, 1.0), (0, -1.0, 1.65), M("Coal"), parent=root, bevel=0.0)
    box("Shelf", (2.3, 0.6, 0.14), (0, -1.15, 1.08), M("WoodLight"), parent=root, bevel=0.04)
    box("Roof", (3.4, 2.4, 0.22), (0, 0, 2.72), M("WoodDark"), parent=root, bevel=0.05)
    box("RoofSnow", (3.2, 2.2, 0.22), (0, 0, 2.93), M("Snow"), parent=root, bevel=0.1)
    for k in range(6):
        box(f"Stripe{k}", (0.53, 0.9, 0.08), (-1.33 + k * 0.53, -1.45, 2.35), M("Red" if k % 2 == 0 else "Cream"),
            rot=(R(-28), 0, 0), parent=root, bevel=0.02)
    cyl("BellBase", 0.22, 0.06, (0.7, -1.2, 1.18), M("IronDark"), parent=root, bevel=0.01)
    sphere("Bell", 0.2, (0.7, -1.2, 1.22), M("Brass"), scale=(1, 1, 0.8), parent=root)
    box("Plank", (2.7, 0.08, 0.5), (0, -1.03, 0.45), M("WoodDark"), parent=root, bevel=0.02)
    view(root, 12, -14)


def _ticket(name, parent, loc, rot, col="Cream", band="Red"):
    g = node(name, parent, loc, rot=rot)
    pts = [(-1.6, -0.8), (1.0, -0.8), (1.0, -0.15), (0.92, 0.0), (1.0, 0.15), (1.0, 0.8), (-1.6, 0.8), (-1.6, 0.15),
           (-1.52, 0.0), (-1.6, -0.15)]
    prism(name + "P", pts, 0.08, M(col), parent=g, bevel=0.02)
    prism(name + "S", [(1.08, -0.8), (1.6, -0.8), (1.6, 0.8), (1.08, 0.8)], 0.08, M(col), parent=g, bevel=0.02)
    for k in range(7):
        sphere(f"{name}H{k}", 0.04, (1.04, -0.06, -0.66 + k * 0.22), M("Ink"), parent=g)
    box(name + "Band", (2.5, 0.05, 0.3), (-0.3, -0.06, 0.38), M(band), parent=g, bevel=0.0)
    prism(name + "Peak", [(-0.5, -0.25), (-0.15, 0.2), (0.0, 0.05), (0.2, 0.3), (0.5, -0.25)], 0.04, M("Fir"),
          loc=(-0.35, -0.07, -0.3), parent=g, bevel=0.0)
    cyl(name + "Dot", 0.16, 0.04, (1.34, -0.06, 0), M(band), rot=(R(90), 0, 0), parent=g, bevel=0.0)
    return g


def icon_tickets(root):
    _ticket("T0", root, (0.25, 0.2, 0.45), (0, R(-14), 0), band="BluePaint")
    _ticket("T1", root, (-0.1, -0.1, -0.2), (0, R(6), 0), band="Red")
    view(root, 6, -8)


def icon_pass(root):
    """Forfait au cordon : carte bleu glacier (montagne), pince de laiton, cordon rouge en boucle."""
    box("Card", (2.4, 0.12, 1.7), (0, 0, -0.9), M("Card"), parent=root, bevel=0.12)
    box("Window", (2.0, 0.05, 1.3), (0, -0.07, -0.95), M("Cream"), parent=root, bevel=0.08)
    prism("Peak", [(-0.85, -0.45), (-0.3, 0.3), (-0.05, 0.05), (0.35, 0.5), (0.85, -0.45)], 0.05, M("BluePaint"),
          loc=(0, -0.1, -1.0), parent=root, bevel=0.01)
    prism("PeakSnow", [(0.2, 0.32), (0.35, 0.5), (0.5, 0.32), (0.35, 0.38)], 0.05, M("Snow"), loc=(0, -0.13, -1.0),
          parent=root, bevel=0.0)
    box("Clip", (0.5, 0.18, 0.35), (0, -0.04, 0.05), M("Brass"), parent=root, bevel=0.06)
    torus("ClipRing", 0.18, 0.05, (0, -0.04, 0.32), M("Brass"), rot=(R(90), 0, 0), parent=root, nv=8)
    pts = []
    for i in range(41):
        t = i / 40
        a = math.pi * 2 * t
        pts.append((0.95 * math.sin(a), 0.25 * math.sin(a * 2) + 0.1, 0.45 + 1.6 * (1 - math.cos(a)) / 2))
    tube("Cord", pts, 0.1, M("Red"), parent=root)
    view(root, 6, 10)


def icon_acc(root):
    """Accueil : cloche de comptoir en laiton sur son socle de bois, petit brin de sapin."""
    box("Base", (3.2, 2.2, 0.4), (0, 0, -0.9), M("Wood"), parent=root, bevel=0.12)
    cyl("Plate", 1.25, 0.12, (0, 0, -0.64), M("IronDark"), parent=root, bevel=0.03)
    cut = cutter("Cut", "box", (4, 4, 2), (0, 0, -1.58), parent=root)
    sphere("Dome", 1.15, (0, 0, -0.6), M("Brass"), scale=(1, 1, 0.95), parent=root, cutters=(cut,))
    torus("Lip", 1.12, 0.07, (0, 0, -0.55), M("BrassDeep"), parent=root, nv=8)
    cyl("Stem", 0.08, 0.35, (0, 0, 0.62), M("BrassDeep"), parent=root, bevel=0.0)
    sphere("Button", 0.2, (0, 0, 0.86), M("Brass"), scale=(1, 1, 0.6), parent=root)
    for k, a in enumerate((140, 90, 40)):
        aa = R(a)
        prism(f"Ring{k}", [(-0.06, 1.3), (0.06, 1.3), (0.04, 1.75), (-0.04, 1.75)], 0.06, M("Gold"),
              loc=(0, -0.2, -0.1), rot=(0, R(90 - a), 0), parent=root, bevel=0.0)
    for k in range(3):
        cyl(f"Twig{k}", 0.24, 0.9, (1.25 + k * 0.18, -0.85, -0.55), M("Fir"), rot=(0, R(70 + k * 12), 0), parent=root,
            bevel=0.02, r2=0.0, verts=16)
    sphere("Berry", 0.12, (1.05, -0.95, -0.5), M("Berry"), parent=root)
    view(root, 14, -10)


def icon_slope(root):
    """Piste : pente damee striee vue de biais, gros piquets rouge et creme de chaque cote, sapin en haut."""
    prism("Hill", [(-3.2, 0.0), (3.2, 0.0), (3.2, 0.5), (-3.2, 3.0)], 3.4, M("Snow"), parent=root, bevel=0.2)
    ang = math.atan2(2.5, 6.4)
    for k in range(6):
        box(f"Cord{k}", (6.5, 0.08, 0.05), (0, -1.25 + k * 0.5, 1.82), M("Glacier"), rot=(0, ang, 0), parent=root,
            bevel=0.0)
    for k, (x, y) in enumerate(((-2.2, -1.85), (0.0, -1.85), (2.2, -1.85), (-1.1, 1.75), (1.1, 1.75))):
        z = 3.0 - (x + 3.2) / 6.4 * 2.5
        cyl(f"Pole{k}", 0.15, 1.7, (x, y, z + 0.7), M("Red"), parent=root, bevel=0.02)
        cyl(f"PoleB{k}", 0.16, 0.35, (x, y, z + 1.05), M("Cream"), parent=root, bevel=0.02)
    fir("Fir", root, (-2.6, 0.9, 2.6), r=0.7, height=2.0, tiers=2, trunk=0.3)
    view(root, 22, -20)


def icon_school(root):
    """Ecole de ski : moniteur en veste rouge qui tend le bras, enfant en veste bleue a cote."""
    figure("Pro", root, (-0.7, 0.2, 0), 1.0, jacket="Red", hat="Cream")
    figure("Kid", root, (0.75, -0.3, 0), 0.68, jacket="Jacket", hat="GreenPaint")
    bar("Point", (-0.15, 0.1, 2.45), (0.45, -0.3, 2.3), 0.16, M("Red"), root)
    sphere("Glove", 0.17, (0.5, -0.32, 2.28), M("IronDark"), parent=root)
    for k, (x, s, col) in enumerate(((-0.7, 1.0, "BluePaint"), (0.75, 0.68, "Red"))):
        for sx in (-1, 1):
            box(f"Ski{k}{sx}", (0.22 * s, 2.6 * s, 0.07), (x + sx * 0.28 * s, -0.4, 0.0), M(col), parent=root,
                bevel=0.02)
    mound("Snow", root, 2.6, 1.6, 0.18, (0, -0.2, -0.05))
    view(root, 10, -18)


def icon_skier(root):
    """Skieur de profil (vers la droite), penche en avant, genoux plies, batons en arriere, skis paralleles."""
    g = node("Sk", root)
    pants, jacket = M("Pants"), M("Jacket")
    for sy in (-1, 1):
        y = sy * 0.3
        bar(f"Thigh{sy}", (0, y, 1.65), (0.6, y, 1.0), 0.25, pants, g)
        bar(f"Shin{sy}", (0.6, y, 1.0), (0.25, y, 0.3), 0.22, pants, g)
        box(f"Boot{sy}", (0.75, 0.4, 0.36), (0.32, y, 0.22), M("IronDark"), parent=g, bevel=0.1)
        ski(f"Ski{sy}", g, 4.0, (0.3, y, 0.0), col="BluePaint", rot=(0, 0, R(90)))
    sphere("Body", 0.8, (0.45, 0, 2.35), jacket, scale=(0.66, 0.62, 0.98), rot=(0, R(32), 0), parent=g)
    sphere("Head", 0.48, (1.0, 0, 3.15), M("Skin"), parent=g)
    beanie("Hat", node("HatN", g, (1.0, 0, 0)), 3.27, 0.51, "Red")
    box("Goggle", (0.24, 0.72, 0.28), (1.42, 0, 3.15), M("Brass"), parent=g, bevel=0.08)
    cyl("Scarf", 0.34, 0.2, (0.85, 0, 2.74), M("Red"), rot=(0, R(30), 0), parent=g, bevel=0.06)
    for sy in (-1, 1):
        y = sy * 0.5
        bar(f"Arm{sy}", (0.75, y, 2.7), (1.45, y, 2.0), 0.18, jacket, g)
        sphere(f"Glove{sy}", 0.2, (1.48, y, 1.95), M("IronDark"), parent=g)
        bar(f"PoleS{sy}", (1.5, y * 1.1, 2.05), (-0.7, y * 1.2, 0.1), 0.05, M("Steel"), g)
        torus(f"Basket{sy}", 0.18, 0.04, (-0.55, y * 1.2, 0.25), M("IronDark"), parent=g, nv=6)
    mound("Snow", root, 2.8, 1.2, 0.12, (0.2, 0, -0.14))
    view(root, 8, -24)


def icon_tbar(root):
    """Teleski a perche : cable, enrouleur, perche et barre en T."""
    bar("Cable", (-2.8, 0, 3.4), (2.8, 0, 3.0), 0.07, M("IronDark"), root)
    box("Grip", (0.55, 0.4, 0.35), (0, 0, 3.0), M("Iron"), parent=root, bevel=0.06)
    cyl("Spring", 0.42, 1.0, (0, 0, 2.3), M("Red"), parent=root, bevel=0.12)
    cyl("SpringCap", 0.45, 0.14, (0, 0, 1.82), M("IronDark"), parent=root, bevel=0.03)
    bar("Rod", (0, 0, 1.8), (0.15, 0, -1.6), 0.08, M("SteelLight"), root)
    box("Cross", (2.4, 0.32, 0.28), (0.16, 0, -1.7), M("WoodLight"), parent=root, bevel=0.1)
    box("Hub", (0.36, 0.4, 0.44), (0.16, 0, -1.6), M("IronDark"), parent=root, bevel=0.06)
    for sx in (-1, 1):
        cyl(f"Pad{sx}", 0.2, 0.36, (0.16 + sx * 1.2, 0, -1.7), M("Leather"), rot=(0, R(90), 0), parent=root, bevel=0.06)
    view(root, 6, 10)


def icon_skirack(root):
    """Ratelier : chevalet de bois, trois paires de skis de couleurs differentes."""
    wood = M("WoodDark")
    for sx in (-1, 1):
        bar(f"LegA{sx}", (sx * 2.3, -0.5, 0.0), (sx * 2.3, 0.0, 2.2), 0.12, wood, root)
        bar(f"LegB{sx}", (sx * 2.3, 0.5, 0.0), (sx * 2.3, 0.0, 2.2), 0.12, wood, root)
    box("Rail", (5.0, 0.3, 0.26), (0, -0.2, 1.75), M("Wood"), parent=root, bevel=0.06)
    box("Base", (5.0, 0.3, 0.2), (0, 0.3, 0.35), M("Wood"), parent=root, bevel=0.05)
    for k, (x, col) in enumerate(((-1.5, "Red"), (0.0, "BluePaint"), (1.5, "GreenPaint"))):
        for j, dx in enumerate((-0.17, 0.17)):
            g = node(f"Ski{k}{j}", root, (x + dx, 0.05 + j * 0.08, 1.75), rot=(R(-8), R(-6 + j * 4), 0))
            box(f"SkiB{k}{j}", (0.26, 0.08, 3.6), (0, 0, 0), M(col), parent=g, bevel=0.03)
            box(f"SkiT{k}{j}", (0.26, 0.08, 0.5), (0, -0.14, 1.95), M(col), rot=(R(30), 0, 0), parent=g, bevel=0.03)
            box(f"Bind{k}{j}", (0.3, 0.14, 0.35), (0, -0.08, -0.2), M("IronDark"), parent=g, bevel=0.04)
    box("SnowRail", (4.6, 0.32, 0.14), (0, -0.2, 1.93), M("Snow"), parent=root, bevel=0.06)
    view(root, 10, -18)


def icon_chair(root):
    """Telesiege : siege a deux places, dossier, garde-corps releve, suspente et pince sur le cable."""
    bar("Cable", (-2.6, 0, 4.4), (2.6, 0, 4.1), 0.07, M("IronDark"), root)
    box("Grip", (0.6, 0.4, 0.35), (0, 0, 4.1), M("Iron"), parent=root, bevel=0.06)
    bar("Hanger", (0, 0, 3.95), (0, 0.4, 1.5), 0.1, M("SteelLight"), root)
    bar("HangerB", (0, 0.4, 1.5), (0, 0.4, 0.6), 0.1, M("SteelLight"), root)
    box("Seat", (2.8, 1.2, 0.26), (0, -0.1, 0.0), M("BluePaint"), parent=root, bevel=0.1)
    box("Back", (2.8, 0.24, 1.3), (0, 0.45, 0.7), M("BluePaint"), rot=(R(-10), 0, 0), parent=root, bevel=0.1)
    box("Frame", (3.0, 0.2, 0.14), (0, 0.4, 0.55), M("Steel"), parent=root, bevel=0.04)
    for sx in (-1, 1):
        bar(f"Side{sx}", (sx * 1.5, 0.4, 0.0), (sx * 1.5, 0.4, 1.4), 0.08, M("Steel"), root)
        bar(f"Arm{sx}", (sx * 1.5, 0.4, 1.4), (sx * 1.5, -0.5, 1.75), 0.08, M("Steel"), root)
    bar("Bar", (-1.5, -0.5, 1.75), (1.5, -0.5, 1.75), 0.08, M("Steel"), root)
    box("SeatSnow", (2.3, 0.8, 0.1), (0.1, -0.15, 0.16), M("Snow"), parent=root, bevel=0.04)
    view(root, 10, -26)


def icon_rem(root):
    """Remontees : deux pylones, cable tendu en pente, cabine rouge suspendue."""
    for k, (x, z, h) in enumerate(((-2.4, -1.0, 4.6), (2.4, -1.0, 2.6))):
        cyl(f"Pylon{k}", 0.2, h, (x, 0, z + h / 2), M("Steel"), parent=root, bevel=0.0, r2=0.14)
        box(f"Arm{k}", (1.2, 0.24, 0.2), (x, 0, z + h), M("IronDark"), parent=root, bevel=0.04)
        cyl(f"Foot{k}", 0.4, 0.3, (x, 0, z + 0.15), M("Stone"), parent=root, bevel=0.05)
    bar("Cable", (-3.4, -0.05, 3.85), (3.4, -0.05, 1.45), 0.05, M("IronDark"), root)
    x0, z0 = 0.0, 3.85 - (0 + 3.4) / 6.8 * 2.4
    bar("Hang", (x0, -0.06, z0), (x0, -0.06, z0 - 0.8), 0.06, M("Iron"), root)
    box("Cabin", (1.3, 1.0, 1.25), (x0, 0, z0 - 1.55), M("Red"), parent=root, bevel=0.2, seg=4)
    box("CabWin", (1.0, 0.06, 0.5), (x0, -0.52, z0 - 1.35), M("Frost"), parent=root, bevel=0.05)
    box("CabRoof", (1.2, 0.9, 0.14), (x0, 0, z0 - 0.88), M("IronDark"), parent=root, bevel=0.05)
    mound("Snow", root, 3.4, 1.0, 0.3, (0, 0, -1.0))
    view(root, 6, -8)


def icon_sled(root):
    """Luge moderne : coque rouge en forme de barque, avant releve, poignees, cordelette."""
    box("Shell", (3.6, 1.9, 0.8), (0, 0, 0.45), M("Red"), parent=root, bevel=0.32, seg=5)
    box("Seat", (2.6, 1.4, 0.2), (-0.3, 0, 0.82), M("RedLight"), parent=root, bevel=0.08)
    cyl("Nose", 0.55, 1.9, (1.65, 0, 0.75), M("Red"), rot=(R(90), 0, 0), parent=root, bevel=0.1)
    for sy in (-1, 1):
        box(f"Grip{sy}", (0.7, 0.14, 0.24), (0.1, sy * 0.98, 0.7), M("IronDark"), parent=root, bevel=0.06)
        box(f"Runner{sy}", (3.2, 0.2, 0.12), (0, sy * 0.7, 0.02), M("IronDark"), parent=root, bevel=0.05)
    tube("Cord", [(2.15, -0.3, 0.9), (2.7, -0.7, 0.7), (2.9, -1.3, 0.4), (2.4, -1.7, 0.2)], 0.07, M("Rope"), parent=root)
    view(root, 18, -30)


def icon_sledwood(root):
    """Luge de bois : lattes, patins de fer recourbes devant, montants."""
    wood, iron = M("WoodLight"), M("IronDark")
    for k in range(4):
        box(f"Slat{k}", (3.4, 0.3, 0.12), (0, -0.6 + k * 0.4, 1.0), wood, parent=root, bevel=0.04)
    for sy in (-1, 1):
        pts = []
        for i in range(25):
            t = i / 24
            x = -1.9 + 4.3 * t
            z = 0.0 if x < 1.6 else (x - 1.6) * 1.1
            pts.append((min(x, 2.05), sy * 0.75, z + (0.0 if x < 1.6 else 0.0)))
        pts += [(2.15, sy * 0.75, 0.75), (2.0, sy * 0.75, 1.0)]
        tube(f"Runner{sy}", pts, 0.1, iron, parent=root)
        box(f"Rail{sy}", (3.6, 0.2, 0.3), (0, sy * 0.75, 0.85), M("Wood"), parent=root, bevel=0.05)
        for k, x in enumerate((-1.3, 0.0, 1.3)):
            bar(f"Strut{sy}{k}", (x - 0.15, sy * 0.75, 0.05), (x + 0.15, sy * 0.75, 0.75), 0.08, M("Wood"), root)
    pts = [(2.05, -0.6, 0.95), (2.6, -0.4, 0.9), (2.9, 0.0, 0.7), (2.6, 0.45, 0.85), (2.05, 0.6, 0.95)]
    tube("Rope", pts, 0.05, M("Rope"), parent=root)
    view(root, 18, -28)


def icon_kidssledrun(root):
    """Piste de luge : couloir creuse dans la neige, bords releves, petite luge rouge, fanion."""
    prism("Hill", [(-3.2, 0.0), (3.2, 0.0), (3.2, 0.4), (-3.2, 3.2)], 3.0, M("Snow"), parent=root, bevel=0.2)
    ang = math.atan2(2.8, 6.4)
    for sy in (-1, 1):
        box(f"Berm{sy}", (6.4, 0.5, 0.55), (0, sy * 0.85, 1.85), M("Glacier"), rot=(0, ang, 0), parent=root, bevel=0.22)
    g = node("Sled", root, (0.3, 0, 1.95), rot=(0, ang, 0))
    box("SledBody", (1.8, 1.1, 0.45), (0, 0, 0.15), M("Red"), parent=g, bevel=0.18)
    cyl("SledNose", 0.3, 1.1, (0.85, 0, 0.35), M("Red"), rot=(R(90), 0, 0), parent=g, bevel=0.06)
    tube("SledRope", [(0.65, 0, 0.2), (1.0, -0.2, 0.3), (0.9, -0.45, 0.35)], 0.04, M("Rope"), parent=g)
    for k, x in enumerate((-2.3, 2.0)):
        z = 3.2 - (x + 3.2) / 6.4 * 2.8
        cyl(f"Pole{k}", 0.06, 1.6, (x, -1.2, z + 0.7), M("WoodDark"), parent=root, bevel=0.0)
        prism(f"Flag{k}", [(0, 0), (0.7, -0.2), (0, -0.45)], 0.04, M("GreenPaint" if k else "Brass"), loc=(x + 0.04, -1.2, z + 1.45),
              parent=root, bevel=0.0)
    view(root, 22, -20)


def icon_mulledwinestand(root):
    """Vin chaud : chaudron de fonte sur un trepied, feu de bois dessous, vapeur, louche."""
    iron = M("IronDark")
    for k, a in enumerate((90, 210, 330)):
        aa = R(a)
        bar(f"Leg{k}", (1.7 * math.cos(aa), 1.7 * math.sin(aa), -1.8), (0, 0, 2.3), 0.09, iron, root)
    bar("Chain", (0, 0, 2.3), (0, 0, 1.05), 0.05, M("Iron"), root)
    cut = cutter("Cut", "box", (5, 5, 2), (0, 0, 1.0), parent=root)
    sphere("Pot", 1.25, (0, 0, 0.0), M("Iron"), scale=(1, 1, 0.85), parent=root, cutters=(cut,))
    torus("Rim", 1.18, 0.09, (0, 0, -0.02), iron, parent=root, nv=8)
    cyl("Wine", 1.1, 0.06, (0, 0, -0.1), M("Wine"), parent=root, bevel=0.0)
    torus("Bail", 1.2, 0.05, (0, 0, 0.0), M("Iron"), rot=(R(90), 0, 0), parent=root, nv=6, arc=(0, math.pi))
    sphere("Orange", 0.28, (0.4, -0.3, -0.06), M("Orange"), scale=(1, 1, 0.35), parent=root)
    bar("Ladle", (-0.4, 0.1, -0.1), (-1.5, -0.3, 1.1), 0.06, M("Copper"), root)
    for k in range(3):
        bar(f"Log{k}", (-0.9 + k * 0.3, -0.6, -1.85), (0.9 - k * 0.2, 0.5, -1.75), 0.14, M("Wood"), root)
    for k, (x, h) in enumerate(((-0.35, 0.7), (0.1, 0.9), (0.45, 0.6))):
        prism(f"Fire{k}", [(-0.22, 0), (0.22, 0), (0.06, h * 0.6), (0.0, h), (-0.1, h * 0.5)], 0.05,
              M("Amber" if k % 2 else "Lantern", emit=True), loc=(x, -0.7, -1.8), parent=root, bevel=0.0)
    for k, (x, z, r) in enumerate(((-0.2, 1.1, 0.28), (0.15, 1.55, 0.34), (-0.15, 2.05, 0.3))):
        sphere(f"Steam{k}", r, (x, -0.5, z), M("Frost"), parent=root)
    view(root, 12, -8)


def icon_altbar(root):
    """Bar d'altitude : comptoir de bois devant un pic enneige, tasse fumante sur le comptoir."""
    prism("Peak", [(-2.8, 0.0), (-0.2, 3.8), (0.6, 3.2), (2.9, 0.0)], 0.8, M("Stone"), loc=(0, 1.4, 1.0), parent=root,
          bevel=0.08)
    prism("PeakSnow", [(-1.1, 2.3), (-0.2, 3.8), (0.6, 3.2), (1.5, 2.1), (0.6, 2.5), (-0.2, 2.6)], 0.85, M("Snow"),
          loc=(0, 1.35, 1.0), parent=root, bevel=0.05)
    box("Bar", (4.4, 1.4, 1.6), (0, 0, 0.8), M("Wood"), parent=root, bevel=0.06)
    for k in range(4):
        box(f"Plank{k}", (0.06, 0.05, 1.4), (-1.65 + k * 1.1, -0.72, 0.8), M("WoodDark"), parent=root, bevel=0.0)
    box("Top", (4.7, 1.6, 0.2), (0, 0, 1.7), M("WoodDark"), parent=root, bevel=0.05)
    cyl("Mug", 0.45, 0.8, (0.6, -0.2, 2.2), M("Cream"), parent=root, bevel=0.08)
    cyl("Cocoa", 0.38, 0.05, (0.6, -0.2, 2.6), M("Cocoa"), parent=root, bevel=0.0)
    torus("Handle", 0.24, 0.07, (1.08, -0.2, 2.2), M("Cream"), rot=(R(90), 0, 0), parent=root, nv=8)
    box("MugBand", (0.92, 0.92, 0.14), (0.6, -0.2, 2.15), M("Red"), parent=root, bevel=0.06)
    for k, (x, z, r) in enumerate(((0.55, 2.95, 0.18), (0.75, 3.3, 0.22))):
        sphere(f"Steam{k}", r, (x, -0.25, z), M("Frost"), parent=root)
    box("Board", (1.0, 0.08, 0.7), (-1.3, -0.4, 2.2), M("Coal"), rot=(R(-12), 0, 0), parent=root, bevel=0.04)
    box("BoardFrame", (1.15, 0.06, 0.85), (-1.3, -0.36, 2.2), M("Wood"), rot=(R(-12), 0, 0), parent=root, bevel=0.03)
    view(root, 10, -10)


def icon_hotel(root):
    """Hotel : grand immeuble de 4 etages, beaucoup de fenetres, marquise, toit plat enneige."""
    box("Block", (3.6, 2.4, 5.0), (0, 0, 2.5), M("Plaster"), parent=root, bevel=0.05)
    box("Base", (3.7, 2.5, 1.1), (0, 0, 0.55), M("Stone"), parent=root, bevel=0.04)
    box("Roof", (3.9, 2.7, 0.24), (0, 0, 5.1), M("WoodDark"), parent=root, bevel=0.05)
    box("RoofSnow", (3.7, 2.5, 0.28), (0, 0, 5.34), M("Snow"), parent=root, bevel=0.12)
    for f in range(4):
        for i in range(3):
            window(f"W{f}{i}", root, -1.1 + i * 1.1, 1.6 + f * 0.95, 0.55, 0.55, -1.2, lit=(f + i) % 3 != 1)
    door("Door", root, 0, 0.9, 1.0, -1.25, m="Coal")
    box("Canopy", (1.6, 0.8, 0.14), (0, -1.6, 1.15), M("Red"), parent=root, bevel=0.04)
    for sx in (-1, 1):
        box(f"Flag{sx}", (0.05, 0.05, 0.8), (sx * 1.6, -1.35, 4.95), M("IronDark"), parent=root, bevel=0.0)
    for k in range(4):
        sphere(f"Star{k}", 0.12, (-0.45 + k * 0.3, -1.25, 4.65), M("Gold"), parent=root)
    view(root, 8, -16)


def icon_villageinn(root):
    """Auberge : maison a colombages, enseigne ronde suspendue a une potence de fer forge."""
    gable("Inn", root, 3.4, 2.4, 2.8, 1.45, wall="Plaster", roof="WoodDark", gwall="Plaster", oh=0.3)
    for x in (-1.62, 1.62):
        box(f"Post{x}", (0.18, 0.08, 2.8), (x, -1.23, 1.4), M("WoodDark"), parent=root, bevel=0.02)
    box("Beam", (3.4, 0.08, 0.18), (0, -1.23, 1.4), M("WoodDark"), parent=root, bevel=0.02)
    for s in (-1, 1):
        box(f"Diag{s}", (0.14, 0.06, 1.55), (s * 1.05, -1.25, 2.1), M("WoodDark"), rot=(0, R(s * 38), 0), parent=root,
            bevel=0.0)
    door("Door", root, 0, 0.85, 1.25, -1.2)
    window("W1", root, -0.95, 0.75, 0.6, 0.55, -1.2)
    window("W2", root, 0.95, 0.75, 0.6, 0.55, -1.2)
    window("W3", root, 0, 2.1, 0.6, 0.5, -1.2)
    bar("Bracket", (1.7, -1.0, 2.5), (2.9, -1.0, 2.5), 0.07, M("IronDark"), root)
    bar("BracketD", (1.7, -1.0, 1.9), (2.6, -1.0, 2.5), 0.05, M("IronDark"), root)
    for sx in (-1, 1):
        bar(f"Hook{sx}", (2.55 + sx * 0.3, -1.0, 2.5), (2.55 + sx * 0.3, -1.0, 2.15), 0.04, M("Iron"), root)
    cyl("Sign", 0.78, 0.14, (2.55, -1.0, 1.45), M("Wood"), rot=(R(90), 0, 0), parent=root, bevel=0.05)
    cyl("SignFace", 0.6, 0.04, (2.55, -1.09, 1.45), M("Cream"), rot=(R(90), 0, 0), parent=root, bevel=0.0)
    cyl("Cup", 0.22, 0.42, (2.55, -1.14, 1.42), M("Red"), parent=root, bevel=0.04)
    mound("Snow", root, 2.8, 1.9, 0.3)
    view(root, 10, -12)


def icon_villagestation(root):
    """Gare du village : batiment a grande horloge sur le pignon, quai couvert d'un auvent."""
    gable("St", root, 3.2, 2.0, 2.2, 1.6, wall="Stone", roof="Slate", gwall="Wood", oh=0.3)
    cyl("Clock", 0.48, 0.1, (0, -1.06, 2.85), M("Cream"), rot=(R(90), 0, 0), parent=root, bevel=0.03)
    torus("ClockRim", 0.48, 0.07, (0, -1.1, 2.85), M("Brass"), rot=(R(90), 0, 0), parent=root, nv=8)
    box("HandH", (0.06, 0.04, 0.3), (0, -1.15, 2.95), M("Ink"), parent=root, bevel=0.0)
    box("HandM", (0.28, 0.04, 0.05), (0.12, -1.15, 2.85), M("Ink"), parent=root, bevel=0.0)
    door("Door", root, 0, 0.85, 1.4, -1.0)
    for x in (-1.0, 1.0):
        window(f"W{x}", root, x, 1.2, 0.55, 0.7, -1.0)
    box("Canopy", (5.8, 1.4, 0.14), (0.4, -1.65, 1.95), M("BluePaint"), rot=(R(8), 0, 0), parent=root, bevel=0.04)
    box("CanopySnow", (5.6, 1.2, 0.14), (0.4, -1.65, 2.08), M("Snow"), rot=(R(8), 0, 0), parent=root, bevel=0.06)
    for x in (-2.2, 3.0):
        cyl(f"Col{x}", 0.08, 1.95, (x, -2.15, 0.98), M("IronDark"), parent=root, bevel=0.0)
    box("Platform", (6.2, 1.6, 0.25), (0.4, -1.65, -0.12), M("StoneDark"), parent=root, bevel=0.04)
    for k in range(2):
        box(f"Rail{k}", (6.6, 0.1, 0.08), (0.4, -2.75 - k * 0.5, -0.2), M("Steel"), parent=root, bevel=0.0)
    view(root, 14, -16)


def icon_equ(root):
    bust("A", root, (-0.95, 0.4, 0.2), 0.95, jacket="Red", hat="Cream", collar="Cream")
    bust("B", root, (0.95, -0.3, -0.1), 1.0, jacket="Jacket", hat="GreenPaint", collar="Red")
    view(root, 4, 0)


def icon_traitextra(root):
    """Qualite « en plus » : la meme equipe de deux, avec un medaillon etoile de laiton en plus."""
    bust("A", root, (-0.95, 0.4, 0.2), 0.95, jacket="Red", hat="Cream", collar="Cream")
    bust("B", root, (0.95, -0.3, -0.1), 1.0, jacket="Jacket", hat="GreenPaint", collar="Red")
    g = node("Medal", root, (1.95, -1.4, 1.75))
    cyl("Disc", 0.62, 0.16, (0, 0, 0), M("Gold"), rot=(R(90), 0, 0), parent=g, bevel=0.05)
    prism("Star", star_pts(5, 0.42, 0.18), 0.08, M("Brass"), loc=(0, -0.12, 0), parent=g, bevel=0.02)
    view(root, 4, 0)


ICONS = {
    # 24 sans image aujourd'hui
    "Bench": (icon_bench, 1.0), "Snowman": (icon_snowman, 1.0), "Woodpile": (icon_woodpile, 1.0),
    "Hearth": (icon_hearth, 1.0), "Lamp": (icon_lamp, 1.0), "Lantern": (icon_lantern, 1.0),
    "Bunting": (icon_bunting, 1.0), "EVE": (icon_eve, 1.0), "OldSignGreen": (icon_oldsigngreen, 1.0),
    "OldSignBlue": (icon_oldsignblue, 1.0), "WelcomeSign": (icon_welcomesign, 1.0), "SmallSpots": (icon_smallspots, 1.0),
    "WelcomeArch": (icon_welcomearch, 1.0), "VillageGate": (icon_villagegate, 1.0), "SkiLockers": (icon_skilockers, 1.0),
    "Pack": (icon_pack, 0.96), "Snack": (icon_snack, 1.0), "Hire": (icon_hire, 1.0),
    "VillageIgloo": (icon_villageigloo, 1.0), "Groomer": (icon_groomer, 1.0),
    "GroomerMachine": (icon_groomermachine, 1.0), "PIS": (icon_pis, 1.0), "Beacon": (icon_beacon, 1.0),
    "Marcel": (icon_marcel, 0.98),
    # 35 a distinguer
    "Rental": (icon_rental, 1.0), "OldStation": (icon_oldstation, 1.0), "Village": (icon_village, 1.0),
    "VillageLodge": (icon_villagelodge, 1.0), "Chalet": (icon_chalet, 1.0), "Summit": (icon_summit, 1.0),
    "VIL": (icon_vil, 1.0), "Station": (icon_station, 1.0), "FirSmall": (icon_firsmall, 0.86),
    "FirLarge": (icon_firlarge, 1.0), "Tree": (icon_tree, 1.0), "FirSnow": (icon_firsnow, 1.0),
    "VillageTree": (icon_villagetree, 1.0), "Treehouse": (icon_treehouse, 1.0), "Counter": (icon_counter, 1.0),
    "Tickets": (icon_tickets, 1.0), "Pass": (icon_pass, 1.0), "ACC": (icon_acc, 1.0), "Slope": (icon_slope, 1.0),
    "School": (icon_school, 1.0), "Skier": (icon_skier, 1.0), "TBar": (icon_tbar, 1.0), "SkiRack": (icon_skirack, 1.0),
    "Chair": (icon_chair, 1.0), "REM": (icon_rem, 1.0), "Sled": (icon_sled, 1.0), "SledWood": (icon_sledwood, 1.0),
    "KidsSledRun": (icon_kidssledrun, 1.0), "MulledWineStand": (icon_mulledwinestand, 1.0),
    "AltBar": (icon_altbar, 1.0), "Hotel": (icon_hotel, 1.0), "VillageInn": (icon_villageinn, 1.0),
    "VillageStation": (icon_villagestation, 1.0), "EQU": (icon_equ, 1.0), "TraitExtra": (icon_traitextra, 1.0),
}
ORDER = list(ICONS)


# ------------------------------------------------------------------------------------------------ contour a la main
def _smooth_noise(n, cells, seed):
    rng = np.random.default_rng(seed)
    g = rng.random((cells + 3, cells + 3)).astype(np.float32)
    t = np.linspace(0, cells, n, dtype=np.float32) + 1.0
    i = np.floor(t).astype(int)
    f = t - i
    f = f * f * (3 - 2 * f)
    rows = g[i] * (1 - f)[:, None] + g[i + 1] * f[:, None]
    return rows[:, i] * (1 - f)[None, :] + rows[:, i + 1] * f[None, :]


def postprocess(color_path, id_path, n_path, out_path):
    px = load_px(color_path)
    rgb, a = px[..., :3], px[..., 3]
    ink = np.broadcast_to(srgb01(C["Ink"]), rgb.shape)
    lines = ink_lines(load_px(id_path), load_px(n_path)) * a
    rgb = rgb * (1 - lines[..., None]) + ink * lines[..., None]
    # 5 epaisseurs nettes (r-2 .. r+2 px), choisies par un bruit doux : le trait varie sans flou
    wob = _smooth_noise(a.shape[0], 6, sum(map(ord, os.path.basename(out_path))))
    lvl = np.clip((wob * 5).astype(int), 0, 4)
    ol = np.zeros_like(a)
    for i, dr in enumerate((-2.0, -1.0, 0.0, 1.0, 2.0)):
        ol = np.where(lvl == i, dilate(a, OUTLINE_PX + dr), ol)
    c2, a2 = over(rgb, a, ink, ol)
    save_px(np.concatenate([c2, a2[..., None]], axis=2), out_path)
    ys, xs = np.nonzero(a2 > 0.02)
    return int(min(xs.min(), ys.min(), SIZE - 1 - xs.max(), SIZE - 1 - ys.max()))


# ------------------------------------------------------------------------------------------------ planche
def render_labels(items, W, H):
    """Etiquettes (cles) rendues par des objets texte de Blender, coordonnees en pixels depuis le haut."""
    sc, _root = reset()
    sc.render.resolution_x, sc.render.resolution_y = W, H
    try:
        sc.eevee.taa_render_samples = 16
    except Exception:
        pass
    for k, (txt, cx, cy, size, hexs) in enumerate(items):
        cu = bpy.data.curves.new(f"L{k}", "FONT")
        cu.body = txt
        cu.size = size
        cu.align_x, cu.align_y = "CENTER", "CENTER"
        ob = bpy.data.objects.new(f"L{k}", cu)
        sc.collection.objects.link(ob)
        ob.location = (cx, 0, H - cy)
        ob.rotation_euler = (R(90), 0, 0)
        m = mat("Lbl", 0.5, emit=1.0, hexs=hexs)
        cu.materials.append(m)
    cd = bpy.data.cameras.new("LCam")
    cd.type = "ORTHO"
    cd.ortho_scale = max(W, H)
    cam = bpy.data.objects.new("LCam", cd)
    cam.location = (W / 2, -50, H / 2)
    cam.rotation_euler = (R(90), 0, 0)
    sc.collection.objects.link(cam)
    sc.camera = cam
    p = os.path.join(TMP, "labels.png")
    sc.render.filepath = p
    bpy.ops.render.render(write_still=True)
    return load_px(p)[::-1]


def make_carnet_sheet(keys):
    cols, cw, ch, pad, head = 10, 200, 172, 24, 56
    rows = math.ceil(len(keys) / cols)
    panel_h = head + rows * ch
    W = pad * 2 + cols * cw
    H = pad * 3 + panel_h * 2
    sheet = np.zeros((H, W, 3), dtype=np.float32)
    sheet[:] = srgb01("8C7A62")
    icons = {k: load_px(os.path.join(OUT, f"MET_Icon_{k}.png"))[::-1] for k in keys}
    small = {k: (resample(icons[k][::-1], 128)[::-1], resample(icons[k][::-1], 48)[::-1]) for k in keys}
    labels = []
    for p, (bg, txt) in enumerate((("F2E4C4", "2F2216"), ("1E2633", "EBD7A8"))):
        y0 = pad + p * (panel_h + pad)
        sheet[y0:y0 + panel_h, pad:W - pad] = srgb01(bg)
        labels.append(("Icones Carnet de Steve : %d cles, 128 px et 48 px, fond %s" % (len(keys), "papier" if p == 0 else "sombre"),
                       W / 2, y0 + head / 2, 22, txt))
        for i, k in enumerate(keys):
            cx0 = pad + (i % cols) * cw
            cy0 = y0 + head + (i // cols) * ch
            for img, x, y in ((small[k][0], cx0 + 6, cy0 + 4), (small[k][1], cx0 + 142, cy0 + 44)):
                n = img.shape[0]
                reg = sheet[y:y + n, x:x + n]
                al = img[..., 3:4]
                reg[:] = img[..., :3] * al + reg * (1 - al)
            labels.append((k, cx0 + cw / 2, cy0 + 148, 17, txt))
    lab = render_labels(labels, W, H)
    al = lab[..., 3:4]
    sheet = lab[..., :3] * al + sheet * (1 - al)
    out = np.concatenate([sheet, np.ones((H, W, 1), dtype=np.float32)], axis=2)[::-1]
    save_px(out, SHEET)
    print(f"SHEET {SHEET} | {W}x{H} | {len(keys)} icones", flush=True)


todo = ONLY or ORDER
for k in todo:
    render_icon(k)
if all(os.path.exists(os.path.join(OUT, f"MET_Icon_{k}.png")) for k in ORDER) and "--nosheet" not in sys.argv:
    make_carnet_sheet(ORDER)
print("DONE", flush=True)
