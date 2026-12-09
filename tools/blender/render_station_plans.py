"""Planches des 10 plans de station (vue de dessus) et 10 vignettes « plan d'Émile » du menu Modèles (DEC-098).

Propriétaire : art-blender-artist. Blender 5.3 en arrière-plan :
    blender --background --factory-startup --python tools/blender/render_station_plans.py -- [planches] [vignettes]
Entrées : assets/plans/station_models/plan_XX_<Id>.json (tools/blender/station_plans.py) ; géométrie de la Config lue en
lecture seule par tools/blender/check_station_plans.py.
Sorties :
  assets/plans/station_models/planches/MET_Plan_XX_<Id>_planche.png  (document de travail, PAS à importer)
  assets/textures/ui/plans/MET_PlanEmile_XX_<Id>.png                 (vignettes du menu, 512 x 384, à importer)

Planche : rendu Workbench à plat (couleurs d'objet, aucune lumière), caméra orthographique vue de dessus, montagne en
HAUT et x positif à GAUCHE (comme Studio vu d'en haut, le joueur au village regardant la montagne). Trois cadres + une
légende, assemblés en numpy : la montagne (z -5..660 m), le front de neige (z -115..0 m), le village et le bas de la
vallée (z -425..-120 m).

Vignettes : pages du carnet d'Émile (DEC-076, planche 101) dessinées en numpy, crayon et encre brun foncé #3B2416 sur
papier crème, une page par plan d'après CARNET_PLANS_EMILE.md §2.2 (plans 1 à 3 : d'après leur note, §2.1). AUCUN TEXTE
dans l'image : la note d'Émile et « Plus tard » viennent de Strings (FR/EN) ; bande libre en haut (60 px) pour
« Plus tard » et en bas (72 px) pour la note manuscrite (contrôlé à chaque rendu). Aucune IA, aucune image extérieure.
"""

import bpy
import json
import math
import os
import sys
import glob

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import check_station_plans as C  # noqa: E402
import tex_tools as T  # noqa: E402
from kit_sheet import load_rgba  # noqa: E402

ROOT = C.ROOT
PLAN_DIR = C.PLAN_DIR
SHEET_DIR = os.path.join(PLAN_DIR, "planches")
THUMB_DIR = os.path.join(ROOT, "assets", "textures", "ui", "plans")
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
DO_SHEETS = not ARGS or "planches" in ARGS
DO_THUMBS = not ARGS or "vignettes" in ARGS


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def lin(h):
    """Couleur d'objet Workbench = linéaire : conversion sRGB -> linéaire pour retrouver le ton exact à l'image."""
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb(h))


TYPE_COL = {
    "Fir": "2F6B3A", "BigFir": "1D4A27", "Bench": "8A5A2B", "Lamp": "E0A21B", "PathLight": "F2CF63",
    "Garland": "C2352B", "Deckchair": "3C7FB8", "Parasol": "D9632B", "Snowman": "7FA7C9", "Igloo": "5BC0C9",
    "Flag": "8E3B8C", "Arch": "6B3A1E", "SmallDecor": "A88A5E", "Monument": "111111",
}
CAT_COL = {
    "ground_front": "EEF1F4", "ground_village": "E8ECF0", "ground_bottom": "DCE6EE", "ground_mountain": "F4F6F8",
    "ground_summit": "E3E6EA", "corridor": "C9DDF0", "street": "D9CBB0", "alley": "E2D6BF", "reserve": "C8C8C8",
    "rail": "4A4A4A", "building": "8B6B4E", "village": "A08A72", "chalet": "6E5440", "story": "C8202A",
    "story_in": "F6C9CC", "facade": "222222", "lane": "D9CBB0", "plate": "999999", "lamp": "E0A21B",
}
Q_COL = {6: "B5523B", 7: "C77A3A", 8: "7A4E8C", 9: "4E6E8C", 10: "3F7F5A"}
FAM_FR = {"Rental": "Location", "Groomer": "Garage", "Photo": "Photo", "Lockers": "Casiers", "Wine": "Vin chaud",
          "Sled": "Luge", "School": "École", "Hotel": "Hôtel", "AltBar": "Bar d'altitude", "Treehouse": "Cabane",
          "Station": "Gare", "Rink": "Patinoire", "Resto": "Restaurant", "Inn": "Auberge", "Igloo": "Igloos",
          "Cafe": "Café", "Rescue": "Secours", "Gate": "Porte", "Bandstand": "Kiosque", "Fountain": "Fontaine"}

# Cadres (x0, z0, x1, z1 en m du repère de la vallée) et pixels par mètre
FRAMES = {
    "mountain": ((-200.0, -5.0, 200.0, 660.0), 1.6),
    "front": ((-150.0, -115.0, 150.0, 0.0), 4.2667),
    "village": ((-200.0, -425.0, 200.0, -120.0), 3.2),
}
LEGEND_ORIGIN = (3000.0, 0.0)  # la légende est construite loin de la vallée, avec sa propre caméra
TEXT_COL = "1B2A4E"


# ---------------------------------------------------------------------------------------------------------------
def clear_scene():
    for ob in list(bpy.data.objects):
        if ob.type != "CAMERA":
            bpy.data.objects.remove(ob, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.curves):
        for d in list(coll):
            coll.remove(d)


def B(x, z):
    """Repère de la vallée (m) -> Blender : X = -x (x positif à gauche), Y = z (montagne en haut)."""
    return (-x, z)


def mesh_obj(name, verts2d, h, col, faces=None):
    verts = [(B(*v)[0], B(*v)[1], h) for v in verts2d]
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces or [list(range(len(verts)))])
    me.update()
    ob = bpy.data.objects.new(name, me)
    ob.color = (*lin(col), 1.0)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def rect(name, r, h, col):
    x0, z0, x1, z1 = r
    return mesh_obj(name, [(x0, z0), (x1, z0), (x1, z1), (x0, z1)], h, col)


def disc(name, c, rad, h, col, n=28):
    return mesh_obj(name, [(c[0] + rad * math.cos(2 * math.pi * k / n), c[1] + rad * math.sin(2 * math.pi * k / n))
                           for k in range(n)], h, col)


def seg(name, a, b, half, h, col):
    dx, dz = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dz) or 1.0
    nx, nz = -dz / L * half, dx / L * half
    return mesh_obj(name, [(a[0] + nx, a[1] + nz), (b[0] + nx, b[1] + nz), (b[0] - nx, b[1] - nz),
                           (a[0] - nx, a[1] - nz)], h, col)


def text(body, x, z, size, h=0.5, col=TEXT_COL, align="CENTER"):
    cu = bpy.data.curves.new("T", "FONT")
    cu.body = body
    cu.size = size
    cu.align_x = align
    cu.align_y = "CENTER"
    ob = bpy.data.objects.new("T", cu)
    ob.location = (*B(x, z), h)
    ob.color = (*lin(col), 1.0)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def tsize(z):
    return 7.5 if z > 0 else (3.2 if z > -118 else 4.2)


def setup_render():
    sc = bpy.context.scene
    try:
        sc.render.engine = "BLENDER_WORKBENCH"
    except TypeError as e:
        raise SystemExit(f"moteur Workbench introuvable : {e}")
    sh = sc.display.shading
    sh.light = "FLAT"
    sh.color_type = "OBJECT"
    sh.show_specular_highlight = False
    sh.show_object_outline = False
    sh.show_shadows = False
    sh.show_cavity = False
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    sc.render.film_transparent = False
    if sc.world is None:
        sc.world = bpy.data.worlds.new("W")
    sc.world.color = rgb("FFFFFF")
    sc.render.image_settings.file_format = "PNG"
    sc.render.resolution_percentage = 100
    cam = bpy.data.cameras.new("Cam")
    cam.type = "ORTHO"
    cam.sensor_fit = "HORIZONTAL"
    ob = bpy.data.objects.new("Cam", cam)
    sc.collection.objects.link(ob)
    sc.camera = ob
    return sc, ob


def render_frame(sc, cam, frame, out):
    (x0, z0, x1, z1), ppm = frame
    w, h = x1 - x0, z1 - z0
    sc.render.resolution_x = int(round(w * ppm))
    sc.render.resolution_y = int(round(h * ppm))
    bx0, by = B(x0, (z0 + z1) / 2)
    bx1, _ = B(x1, 0)
    cam.location = ((bx0 + bx1) / 2, by, 100.0)
    cam.rotation_euler = (0, 0, 0)
    cam.data.ortho_scale = w
    cam.data.clip_end = 300.0
    sc.render.filepath = out
    bpy.ops.render.render(write_still=True)
    return load_rgba(out)


# ---------------------------------------------------------------------------------------------------------------
def build_plan_scene(plan):
    clear_scene()
    cfg = C.config()
    # sols
    rect("g_front", (-200, -120, 200, 0), 0.0, CAT_COL["ground_front"])
    rect("g_mount", (-200, 0, 200, 440), 0.0, CAT_COL["ground_mountain"])
    rect("g_summit", (-200, 440, 200, 670), 0.0, CAT_COL["ground_summit"])
    rect("g_village", (-200, -375, 200, -120), 0.0, CAT_COL["ground_village"])
    rect("g_bottom", (-200, -430, 200, -375), 0.0, CAT_COL["ground_bottom"])
    for k, a in C.AREAS.items():  # aires permises : liseré discret
        x0, z0, x1, z1 = a
        for e, r in enumerate([(x0, z0, x1, z0 + 0.4), (x0, z1 - 0.4, x1, z1), (x0, z0, x0 + 0.4, z1),
                               (x1 - 0.4, z0, x1, z1)]):
            rect(f"area_{k}_{e}", r, 0.01, "B9C3CE")
    obs = C.all_obstacles(plan)
    H = {"corridor": 0.02, "street": 0.04, "alley": 0.05, "lane": 0.05, "reserve": 0.06, "rail": 0.06, "plate": 0.07,
         "lamp": 0.09, "building": 0.08, "chalet": 0.08, "quarter": 0.08}
    for o in obs:
        cat = o["cat"]
        if cat in ("apron", "story"):
            continue
        col = CAT_COL.get(cat, "888888")
        if cat == "building" and o["name"].startswith("village"):
            col = CAT_COL["village"]
        if cat == "quarter":
            col = Q_COL[int(o["name"].split()[1])]
        if o["kind"] == "rect":
            rect(o["name"], o["geom"], H.get(cat, 0.07), col)
        elif o["kind"] == "disc":
            disc(o["name"], o["geom"][0], o["geom"][1], H.get(cat, 0.07), col)
        else:
            a, b, hw = o["geom"]
            seg(o["name"], a, b, hw, H.get(cat, 0.05), CAT_COL["alley"])
    # lieux d'histoire : bord rouge + intérieur rose
    for o in obs:
        if o["cat"] != "story":
            continue
        g = o["geom"]
        if o["kind"] == "disc":
            disc(o["name"], g[0], g[1] + o["gap"], 0.14, CAT_COL["story"])
            disc(o["name"] + "_in", g[0], max(g[1] + o["gap"] - 1.2, 0.5), 0.15, CAT_COL["story_in"])
        elif o["kind"] == "seg":
            seg(o["name"], g[0], g[1], g[2] + 0.8, 0.14, CAT_COL["story"])
            seg(o["name"] + "_in", g[0], g[1], g[2] - 0.4, 0.15, CAT_COL["story_in"])
        else:
            x0, z0, x1, z1 = g
            m = o["gap"]
            rect(o["name"], (x0 - m, z0 - m, x1 + m, z1 + m), 0.14, CAT_COL["story"])
            rect(o["name"] + "_in", (x0 - m + 1.2, z0 - m + 1.2, x1 + m - 1.2, z1 + m - 1.2), 0.15, CAT_COL["story_in"])
    story_lbl = [("Empreintes (ch. 2)", -176, 196), ("Pierre 1", -178, 128), ("Pierre 2", -143, 2),
                 ("Pierre 3", -160, 337), ("Pierre 4", 0, 515), ("Pierre 5", 15, 585), ("Pierre 6", -40, 636),
                 ("Vieux garage (ch. 7)", -180, 60), ("Gravures", -158, -86)]
    for body, x, z in story_lbl:
        text(body, x, z, tsize(z) * (0.8 if z > 0 else 1.0), col="8C1018")
    # emplacements
    for s in plan["slots"]:
        col = TYPE_COL[s["type"]]
        if s["type"] == "Garland":
            seg(s["id"], tuple(s["a"]), tuple(s["b"]), 0.35, 0.13, col)
            continue
        r = C.slot_rect(s)
        rect(s["id"], r, 0.12, col)
        if s["type"] in ("Bench", "Deckchair", "Flag", "Snowman", "Arch", "Monument"):
            fx, fz = C.facade(s["rot"])
            x0, z0, x1, z1 = r
            t = 0.35
            edge = {(0, -1): (x0, z0, x1, z0 + t), (0, 1): (x0, z1 - t, x1, z1), (-1, 0): (x0, z0, x0 + t, z1),
                    (1, 0): (x1 - t, z0, x1, z1)}[(round(fx), round(fz))]
            rect(s["id"] + "_f", edge, 0.125, CAT_COL["facade"])
    # noms des bâtiments
    for bid, fam, x, z, rot, w, d, _ in C.building_list(plan):
        name = FAM_FR.get(fam)
        if not name:
            continue
        suffix = "" if bid.startswith("Village_") else f" {bid.split('_')[-1]}"
        text(name + suffix, x, z, tsize(z) * 0.85, col="FFFFFF")
    for name, r, _ in cfg["after"]:
        if "." not in name and name != "LakeIce":
            x0, x1, z0, z1 = r
            text({"Refuge": "Refuge", "Lake": "Lac"}[name], (x0 + x1) / 2, (z0 + z1) / 2, 4.2, col="FFFFFF")
    for sid in ("Summit_A", "Summit_B"):
        e = cfg["emp"][sid]
        text("Grand chalet " + sid[-1], e[2], e[3], 6.0, col="FFFFFF")
    for q in plan["quarters"]:
        cx, cz = q["center"]
        text(f"{q['name']} (palier {q['tier']})", cx, cz + (17 if q["layout"] != "rowz" else 29), 3.6,
             col=Q_COL[q["tier"]])
    # titres des cadres
    fam_line = "  ".join(f"{FAM_FR[f]} {sid.split('_')[-1]}" for f, sid in plan["buildings"].items())
    text(f"Plan {plan['order']} : {plan['name']} ({plan['id']})", 147, -6.5, 5.0, align="LEFT")
    text(f"Front de neige (z -115 à 0 m) - {len(plan['slots'])} emplacements, déblocage : {plan['unlock']}",
         147, -112, 3.0, align="LEFT")
    text("Village et bas de la vallée (z -425 à -120 m) - village " + "".join(plan["village_sites"].values()),
         197, -124, 4.0, align="LEFT")
    text(f"Montagne (z -5 à 660 m) - pistes {plan['slopes']['1']}{plan['slopes']['2']}{plan['slopes']['3']}",
         197, 652, 7.5, align="LEFT")
    text(fam_line, 147, -12.0, 2.6, align="LEFT")
    build_legend()


def build_legend():
    ox, oz = LEGEND_ORIGIN
    rect("leg_bg", (ox - 200, oz - 126, ox + 200, oz + 0), 0.0, "FFFFFF")
    text("Légende (vue de dessus, montagne en haut, x positif à gauche)", ox + 195, oz - 8, 7.0, align="LEFT")
    items = [(C.TYPES[t][0].split(" (")[0], TYPE_COL[t]) for t in TYPE_COL]
    items += [("Bâtiment du plan", CAT_COL["building"]), ("Bâtiment du village", CAT_COL["village"]),
              ("Chalet (refuge, lac, sommet)", CAT_COL["chalet"]), ("Rue, place, allée", CAT_COL["street"]),
              ("Réserve, vestige", CAT_COL["reserve"]), ("Piste ou remontée (zone)", CAT_COL["corridor"]),
              ("Voie ferrée", CAT_COL["rail"]), ("Lieu d'histoire (vide)", CAT_COL["story"])]
    items += [(f"Quartier palier {t}", Q_COL[t]) for t in (6, 7, 8, 9, 10)]
    for k, (name, col) in enumerate(items):
        cx = ox + 190 - (k // 14) * 200
        cz = oz - 22 - (k % 14) * 7.3
        rect(f"leg_{k}", (cx - 5.2, cz - 2.6, cx, cz + 2.6), 0.1, col)  # x positif à gauche de l'image
        text(name, cx - 8, cz, 4.4, align="LEFT")
    text("Trait noir = façade (cran). Emprises à l'échelle (annexe A).", ox + 195, oz - 120, 4.4, align="LEFT")


def save_png_rgb(arr, path):
    """PNG RGB 8 bits, zlib niveau 9, filtre « Sub » (planches à aplats : environ 5 fois plus léger que bpy)."""
    import struct
    import zlib
    a = (np.clip(arr, 0, 1) * 255 + 0.5).astype(np.uint8)[::-1]  # ligne 0 = bas -> haut d'abord
    h, w = a.shape[:2]
    sub = a.astype(np.int16)
    sub[:, 1:] -= a[:, :-1].astype(np.int16)
    rows = (sub % 256).astype(np.uint8).reshape(h, w * 3)
    raw = np.concatenate([np.ones((h, 1), np.uint8), rows], axis=1).tobytes()

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + \
        chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(data)


def render_sheet(plan):
    sc = bpy.context.scene
    build_plan_scene(plan)
    tmp = os.path.join(SHEET_DIR, "_tmp")
    os.makedirs(tmp, exist_ok=True)
    imgs = {k: render_frame(sc, CAM, f, os.path.join(tmp, f"{k}.png")) for k, f in FRAMES.items()}
    leg = render_frame(sc, CAM, ((LEGEND_ORIGIN[0] - 200, LEGEND_ORIGIN[1] - 126, LEGEND_ORIGIN[0] + 200,
                                  LEGEND_ORIGIN[1]), 1.6), os.path.join(tmp, "legend.png"))
    m, f, v = imgs["mountain"], imgs["front"], imgs["village"]
    gap = 8
    Wl = m.shape[1]
    Wr = max(f.shape[1], v.shape[1])
    Hr = f.shape[0] + gap + v.shape[0]
    Hl = m.shape[0] + gap + leg.shape[0]
    Hc = max(Hr, Hl)
    W = Wl + gap + Wr
    canvas = np.full((Hc, W, 4), 0.35, np.float32)
    canvas[..., 3] = 1.0

    def put(im, x0, ytop):
        h, w = im.shape[:2]
        y0 = Hc - ytop - h
        canvas[y0:y0 + h, x0:x0 + w] = im
    put(m, 0, 0)
    put(leg, 0, m.shape[0] + gap)
    put(f, Wl + gap, 0)
    put(v, Wl + gap, f.shape[0] + gap)
    out = os.path.join(SHEET_DIR, f"MET_Plan_{plan['order']:02d}_{plan['id']}_planche.png")
    save_png_rgb(canvas[..., :3], out)
    for p in glob.glob(os.path.join(tmp, "*.png")):
        os.remove(p)
    os.rmdir(tmp)
    return out, (W, Hc)


# ---------------------------------------------------------------------------------------------------------------
# Vignettes : pages du carnet d'Émile
TW, TH = 512, 384
INK = "3B2416"
PENCIL = "55504A"
PAPER = "F1E6CC"
TOP_BAND, BOTTOM_BAND = 60, 72


class Page:
    def __init__(self, seed):
        self.rng = np.random.default_rng(seed)
        self.c = T.canvas(TW, TH, PAPER)
        self.X, self.Y = T.grid(TW, TH)
        n = T.value_noise(TW, TH, 24, 18, self.rng, octaves=3)
        self.c *= (0.95 + 0.06 * n)[..., None]
        # bords un peu jaunis, coins plus sombres
        d = np.minimum(np.minimum(self.X, TW - self.X), np.minimum(self.Y, TH - self.Y))
        self.c *= (0.90 + 0.10 * np.clip(d / 26.0, 0, 1))[..., None]

    def Y_(self, y):
        """y depuis le HAUT de la page -> y Blender (depuis le bas)."""
        return TH - y

    def P(self, x, y):
        """Dessin prévu sur toute la page (x 20..492, y 40..340 depuis le haut), réduit à 80 % autour du centre pour
        laisser libres les bandes du haut (« Plus tard ») et du bas (note d'Émile) : -> (x, y Blender)."""
        return 256 + (x - 256) * 0.8, self.Y_(188 + (y - 190) * 0.8)

    def line(self, pts, w=1.6, col=INK, alpha=0.9, wobble=0.6, twice=True):
        pts = [self.P(x, y) for x, y in pts]
        pts = [(x + self.rng.normal(0, wobble), y + self.rng.normal(0, wobble)) for x, y in pts]
        T.stroke(self.c, self.X, self.Y, pts, w, col, alpha)
        if twice:  # second passage du crayon, léger décalage
            pts2 = [(x + self.rng.normal(0, 0.5), y + self.rng.normal(0, 0.5)) for x, y in pts]
            T.stroke(self.c, self.X, self.Y, pts2, w * 0.6, col, alpha * 0.45)

    def poly(self, pts, close=True, **kw):
        self.line(list(pts) + ([pts[0]] if close else []), **kw)

    def rect(self, x0, y0, x1, y1, **kw):
        self.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], **kw)

    def circle(self, cx, cy, r, n=None, start=0.0, end=2 * math.pi, **kw):
        n = n or max(12, int(r * 1.2))
        self.line([(cx + r * math.cos(start + (end - start) * k / n), cy - r * math.sin(start + (end - start) * k / n))
                   for k in range(n + 1)], **kw)

    def fill(self, mask, col=PENCIL, alpha=0.35, spacing=4.0, angle=35.0, width=1.0):
        a = math.radians(angle)
        u = self.X * math.cos(a) + self.Y * math.sin(a)
        stripes = np.clip(1.0 - np.abs((u % spacing) - spacing / 2) / width, 0, 1)
        T.blend(self.c, mask * stripes, col, alpha)

    def mask_poly(self, pts):
        return T.poly_mask(self.X, self.Y, [self.P(x, y) for x, y in pts])

    def dot(self, x, y, r=1.6, col=INK, alpha=0.9):
        T.disc(self.c, self.X, self.Y, *self.P(x, y), r, col, alpha)

    def fir(self, x, y, s=10.0, round_=False):
        if round_:
            self.circle(x, y - s * 0.6, s * 0.55, w=1.3)
            self.line([(x, y), (x, y - s * 0.1)], w=1.3)
            return
        self.poly([(x, y - s * 1.6), (x - s * 0.55, y - s * 0.55), (x - s * 0.25, y - s * 0.6), (x - s * 0.7, y),
                   (x + s * 0.7, y), (x + s * 0.25, y - s * 0.6), (x + s * 0.55, y - s * 0.55)], w=1.3)
        self.line([(x, y), (x, y + s * 0.25)], w=1.3)

    def house(self, x, y, w=24, h=16, roof=10, win=True):
        self.rect(x - w / 2, y - h, x + w / 2, y, w=1.5)
        self.poly([(x - w / 2 - 3, y - h), (x, y - h - roof), (x + w / 2 + 3, y - h)], close=False, w=1.6)
        self.fill(self.mask_poly([(x - w / 2 - 3, y - h), (x, y - h - roof), (x + w / 2 + 3, y - h)]), alpha=0.25)
        if win:
            self.rect(x - w / 4 - 2, y - h * 0.7, x - w / 4 + 3, y - h * 0.35, w=1.0)
            self.rect(x + w / 6, y - h * 0.55, x + w / 6 + 4, y, w=1.0)

    def roof_top(self, x, y, w, h, angle=0.0):
        """Bâtiment vu de dessus : rectangle et faîtage."""
        ca, sa = math.cos(math.radians(angle)), math.sin(math.radians(angle))

        def P(u, v):
            return (x + u * ca - v * sa, y + u * sa + v * ca)
        pts = [P(-w / 2, -h / 2), P(w / 2, -h / 2), P(w / 2, h / 2), P(-w / 2, h / 2)]
        self.poly(pts, w=1.5)
        self.line([P(-w / 2, 0), P(w / 2, 0)], w=1.0)
        self.fill(self.mask_poly([P(-w / 2, 0), P(w / 2, 0), P(w / 2, h / 2), P(-w / 2, h / 2)]), alpha=0.3)

    def arrow(self, a, b, w=1.3):
        self.line([a, b], w=w)
        ang = math.atan2(b[1] - a[1], b[0] - a[0])
        for d in (2.6, -2.6):
            self.line([b, (b[0] - 7 * math.cos(ang + d / 6), b[1] - 7 * math.sin(ang + d / 6))], w=w, twice=False)

    def snowman(self, x, y, s=1.0):
        self.circle(x, y - 6 * s, 6 * s, w=1.2)
        self.circle(x, y - 16 * s, 4.2 * s, w=1.2)
        self.dot(x, y - 16 * s, 0.9)

    def igloo(self, x, y, r=10):
        self.circle(x, y, r, start=0, end=math.pi, w=1.4)
        self.line([(x - r, y), (x + r, y)], w=1.2)
        self.circle(x, y, r * 0.35, start=0, end=math.pi, w=1.1)
        self.line([(x - r * 0.75, y - r * 0.5), (x + r * 0.75, y - r * 0.5)], w=0.8, alpha=0.5)

    def figure(self, x, y, s=1.0):
        self.circle(x, y - 9 * s, 2.0 * s, n=10, w=1.0)
        self.line([(x, y - 7 * s), (x, y - 3 * s)], w=1.0, twice=False)
        self.line([(x - 2.5 * s, y), (x, y - 3 * s), (x + 2.5 * s, y)], w=1.0, twice=False)
        self.line([(x - 3 * s, y - 6 * s), (x + 3 * s, y - 6 * s)], w=0.9, twice=False)

    def cord(self):
        """Cordon rouge du carnet, qui dépasse en haut à droite (CINEMATIQUE_OUVERTURE_V2 §2)."""
        T.stroke(self.c, self.X, self.Y, [(486, TH), (490, TH - 22), (484, TH - 40)], 3.0, "9E2A22", 0.95)

    def margin(self):
        T.stroke(self.c, self.X, self.Y, [(22, 8), (22, TH - 8)], 0.8, "B86A5A", 0.35)


def page_heritage(p):  # Autour du guichet
    cx, cy = 256, 196
    p.circle(cx, cy, 92, w=1.0, alpha=0.45)
    p.house(cx, cy + 14, 34, 20, 12)  # guichet
    p.line([(cx - 10, cy + 14), (cx - 10, cy + 2), (cx + 10, cy + 2), (cx + 10, cy + 14)], w=1.0)
    for k in range(7):
        a = math.radians(90 + k * 360 / 7 + 10)
        x, y = cx + 112 * math.cos(a), cy - 78 * math.sin(a)
        p.roof_top(x, y, 30, 18, angle=-math.degrees(a) + 90)
        p.arrow((x + (cx - x) * 0.22, y + (cy - y) * 0.22), (x + (cx - x) * 0.55, y + (cy - y) * 0.55))
    for x, y in ((90, 110), (420, 112), (100, 290), (412, 292), (256, 312)):
        p.fir(x, y, 9)


def page_buvette(p):  # La rue de la buvette
    p.line([(70, 210), (440, 160)], w=1.3)
    p.line([(76, 250), (446, 200)], w=1.3)
    p.house(70, 255, 30, 22, 12)  # guichet
    p.house(445, 205, 34, 22, 14)  # buvette
    for k in range(3):  # vapeur du chocolat
        x = 438 + k * 7
        p.line([(x, 168), (x - 4, 158), (x + 2, 150), (x - 3, 140)], w=1.0, alpha=0.6, twice=False)
    for k in range(5):
        t = (k + 1) / 6
        x, y = 70 + 370 * t, 210 - 50 * t
        p.roof_top(x, y - 24, 30, 16, angle=-8)
        p.roof_top(x + 6, y + 66, 30, 16, angle=-8)
    for k in range(9):
        t = (k + 0.5) / 9
        p.dot(80 + 360 * t, 232 - 50 * t, 1.3, alpha=0.6)


def page_oldstation(p):  # Côté vieille gare
    x0, y0 = 70, 120
    p.rect(x0, y0, x0 + 90, y0 + 150, w=1.8)  # la gare d'Émile, vue de dessus
    p.line([(x0, y0 + 75), (x0 + 90, y0 + 75)], w=1.0)
    p.fill(p.mask_poly([(x0, y0), (x0 + 90, y0), (x0 + 90, y0 + 75), (x0, y0 + 75)]), alpha=0.35)
    p.circle(x0 + 45, y0 + 160, 14, start=math.pi, end=2 * math.pi, w=1.2)  # poulie
    for k, (x, y) in enumerate([(260, 110), (300, 190), (265, 275), (380, 140), (400, 250)]):
        p.roof_top(x, y, 34, 20, angle=0)
        p.arrow((x - 22, y), (x0 + 112, y0 + 75 + (y - 190) * 0.4))
    for k in range(4):  # traces des skieurs qui arrivent
        p.line([(470, 70 + k * 12), (300, 70 + k * 6), (170, 120 + k * 8)], w=0.8, alpha=0.4, twice=False)


def page_twobanks(p):  # Les deux rives
    p.line([(230, 64), (230, 318)], w=1.5)
    p.line([(282, 64), (282, 318)], w=1.5)
    for k in range(4):
        y = 92 + k * 62
        p.roof_top(180, y, 64, 34)
        p.roof_top(332, y + 31, 64, 34)
        p.arrow((214, y + 6), (296, y + 22))
        if k < 3:
            p.arrow((298, y + 40), (216, y + 56))


def page_firhamlets(p):  # Les hameaux des sapins
    rng = p.rng
    for hx, hy in ((140, 150), (370, 130), (250, 262)):
        for k in range(3):
            p.house(hx - 38 + k * 38 + rng.normal(0, 3), hy + rng.normal(0, 4), 30, 18, 13, win=True)
        for k in range(8):
            a = math.pi * (0.15 + 1.7 * k / 7) + rng.normal(0, 0.12)
            p.fir(hx + 92 * math.cos(a), hy + 14 + 46 * math.sin(a), 12)
    for k in range(3):
        p.igloo(392 + k * 40, 330, 16)
    p.snowman(62, 334, 1.6)


def page_perched(p):  # La station perchée : coupe de la pente, aucun sommet
    pts = [(40, 320), (130, 320), (130, 290), (220, 290), (220, 250), (310, 250), (310, 200), (400, 200), (400, 130),
           (480, 130)]
    p.line(pts, w=1.6)
    p.fill(p.mask_poly(pts + [(480, 330), (40, 330)]), alpha=0.22, spacing=5)
    p.house(440, 128, 50, 26, 14)  # le bar d'altitude
    for k in range(3):
        x = 330 + k * 22
        p.line([(x, 198), (x + 14, 190), (x + 16, 198)], w=1.1)  # transats
    p.line([(395, 128), (395, 98)], w=1.0)
    p.circle(395, 98, 12, start=0, end=math.pi, w=1.1)  # parasol
    for k, (x, y) in enumerate([(170, 288), (260, 248)]):
        p.figure(x, y)
    p.arrow((90, 300), (180, 240))


def page_grandrue(p):  # La Grand-Rue : façades de face, guirlandes, lampadaires
    xs = [56, 136, 216, 296, 376, 456]
    tops = []
    for k, x in enumerate(xs):
        h = 96 + (k % 3) * 14
        p.rect(x - 36, 290 - h, x + 36, 290, w=1.5)
        p.poly([(x - 40, 290 - h), (x, 290 - h - 26), (x + 40, 290 - h)], close=False, w=1.6)
        tops.append((x, 290 - h - 26))
        for r in range(2):
            for c in range(2):
                p.rect(x - 24 + c * 30, 290 - h + 16 + r * 30, x - 8 + c * 30, 290 - h + 36 + r * 30, w=1.0)
        p.rect(x - 9, 250, x + 9, 290, w=1.1)
    for a, b in zip(tops, tops[1:]):
        pts = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t + 26 * math.sin(math.pi * t))
               for t in np.linspace(0, 1, 14)]
        p.line(pts, w=1.0)
        for t in np.linspace(0.12, 0.88, 6):
            x = a[0] + (b[0] - a[0]) * t
            y = a[1] + (b[1] - a[1]) * t + 26 * math.sin(math.pi * t)
            p.poly([(x - 3, y), (x + 3, y), (x, y + 7)], w=0.9)
    for x in (96, 256, 416):
        p.line([(x, 318), (x, 262)], w=1.3)
        p.circle(x, 258, 4.5, w=1.1)
    p.line([(20, 318), (492, 318)], w=1.2)


def page_square(p):  # La place du village
    cx, cy = 256, 200
    p.circle(cx, cy, 70, w=1.6)
    p.circle(cx, cy, 10, w=1.1)  # fontaine
    p.rect(cx - 170, cy - 40, cx - 92, cy + 40, w=1.6)  # patinoire
    for k in range(5):
        p.line([(cx - 162 + k * 14, cy - 30), (cx - 150 + k * 14, cy + 30)], w=0.7, alpha=0.4, twice=False)
    p.roof_top(cx + 131, cy, 78, 64)  # restaurant en face
    for k in range(7):
        a = 2 * math.pi * k / 7 + 0.3
        p.figure(cx + 44 * math.cos(a), cy + 40 * math.sin(a) + 8, s=0.9)
    p.arrow((cx - 84, cy - 52), (cx + 84, cy - 52))
    p.arrow((cx + 84, cy + 56), (cx - 84, cy + 56))


def page_lights(p):  # Le village des lumières : page noircie au crayon, fenêtres blanches
    yt = TH - p.Y  # depuis le haut
    dark = (np.clip((yt - (TOP_BAND - 6)) / 10, 0, 1) * np.clip((TH - BOTTOM_BAND + 6 - yt) / 10, 0, 1)
            * np.clip((p.X - 12) / 10, 0, 1) * np.clip((TW - 12 - p.X) / 10, 0, 1)).astype(np.float32)
    p.fill(dark, alpha=0.55, spacing=2.2, angle=28, width=1.4)
    p.fill(dark, alpha=0.40, spacing=2.6, angle=-32, width=1.3)
    mount = [(20, 150), (120, 80), (200, 120), (290, 62), (380, 118), (492, 76), (492, 175), (20, 175)]
    p.fill(p.mask_poly(mount), alpha=0.5, spacing=2.0, angle=60)  # montagne plus sombre, sans aucune lumière
    p.line(mount[:6], w=1.4, col="1E140C")
    for k, x in enumerate((70, 150, 230, 310, 390, 460)):
        h = 70 + (k % 3) * 12
        y0 = 300 - h
        p.rect(x - 32, y0, x + 32, 300, w=1.4, col="1E140C")
        p.poly([(x - 36, y0), (x, y0 - 22), (x + 36, y0)], close=False, w=1.4, col="1E140C")
        for r in range(2):
            for c in range(2):
                wx, wy = x - 20 + c * 26, y0 + 14 + r * 26
                ax, ay = p.P(wx, wy + 14)
                bx, by = p.P(wx + 12, wy)
                m = ((p.X > ax) & (p.X < bx) & (p.Y > ay) & (p.Y < by)).astype(np.float32)
                T.blend(p.c, m, "FFF6DC", 0.95)
    for x in (110, 270, 430):
        p.line([(x, 330), (x, 268)], w=1.3, col="1E140C")
        T.disc(p.c, p.X, p.Y, *p.P(x, 262), 8, "FFF6DC", 0.35, soft=6)
        T.disc(p.c, p.X, p.Y, *p.P(x, 262), 3.8, "FFF6DC", 0.95)


def page_valley(p):  # La vallée entière : double page dépliée
    T.stroke(p.c, p.X, p.Y, [(256, 6), (256, TH - 6)], 1.0, "7A6A55", 0.6)  # pli central (page entière)
    T.blend(p.c, np.clip(1 - np.abs(p.X - 256) / 14, 0, 1) * 0.5, "8A7A60", 0.25)  # ombre du pli (page entière)
    p.line([(20, 110), (90, 72), (150, 96), (230, 52), (320, 90), (400, 60), (492, 100)], w=1.5)  # crête
    for k in range(6):  # pistes
        x = 70 + k * 72
        p.line([(x, 90 + (k % 2) * 8), (x - 20, 170), (x + 8, 236)], w=0.9, alpha=0.5, twice=False)
    for hx, hy in ((90, 250), (200, 230), (320, 255), (430, 236), (150, 296), (380, 300)):
        for k in range(3):
            p.roof_top(hx - 14 + k * 14, hy, 11, 8)
    p.line([(20, 326), (492, 318)], w=1.3)  # voie ferrée
    p.line([(20, 334), (492, 326)], w=1.3)
    for k in range(30):
        x = 26 + k * 16
        y = 326 - (x - 20) * 8 / 472
        p.line([(x, y - 3), (x, y + 11)], w=0.9, twice=False)
    rng = p.rng
    for _ in range(90):  # les skieurs
        x, y = rng.uniform(40, 470), rng.uniform(110, 300)
        p.dot(x, y, 1.1, alpha=0.75)
    for x, y in ((40, 200), (470, 190), (250, 150), (60, 290), (470, 290)):
        p.fir(x, y, 8)


PAGES = {"Heritage": page_heritage, "BuvetteStreet": page_buvette, "OldStation": page_oldstation,
         "TwoBanks": page_twobanks, "FirHamlets": page_firhamlets, "Perched": page_perched,
         "GrandRue": page_grandrue, "VillageSquare": page_square, "Lights": page_lights, "WholeValley": page_valley}


def render_thumb(plan):
    p = Page(1000 + plan["order"])
    p.margin()
    PAGES[plan["id"]](p)
    p.cord()
    out = os.path.join(THUMB_DIR, f"MET_PlanEmile_{plan['order']:02d}_{plan['id']}.png")
    T.save_png(p.c, out)
    return out


def bands_free(path):
    """Contrôle : bandes du haut et du bas sans trait d'encre (place des textes de Strings)."""
    im = load_rgba(path)[..., :3]
    lum = im.mean(axis=2)
    top = lum[TH - TOP_BAND:, 30:470]  # ligne 0 = bas ; on laisse le cordon (x > 470), la marge (x < 30), le pli
    bottom = lum[:BOTTOM_BAND, 30:TW - 8]
    if "WholeValley" in path:  # pli central de la double page : seul trait permis dans les bandes
        top = np.concatenate([top[:, :215], top[:, 236:]], axis=1)
        bottom = np.concatenate([bottom[:, :215], bottom[:, 236:]], axis=1)
    return float(top.min()), float(bottom.min())


# ---------------------------------------------------------------------------------------------------------------
plans = [json.load(open(f, encoding="utf-8")) for f in sorted(glob.glob(os.path.join(PLAN_DIR, "plan_*.json")))]
print(f"PLANS {len(plans)}", flush=True)
if DO_SHEETS:
    SC, CAM = setup_render()
    for plan in plans:
        out, size = render_sheet(plan)
        print(f"PLANCHE {os.path.relpath(out, ROOT)} {size[0]}x{size[1]}", flush=True)
if DO_THUMBS:
    for plan in plans:
        out = render_thumb(plan)
        t, b = bands_free(out)
        print(f"VIGNETTE {os.path.relpath(out, ROOT)} {TW}x{TH} bande_haut_min={t:.2f} bande_bas_min={b:.2f}"
              f" {'OK' if min(t, b) > 0.55 else 'TRAIT DANS UNE BANDE'}", flush=True)
print("FIN render_station_plans", flush=True)
