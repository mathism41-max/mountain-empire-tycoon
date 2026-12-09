# model_boosts.py : OBJETS DE BOOST GAGNES EN JEU (planche 141) : sablier dore (x2 vitesse), liasse de billets (x2 argent).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main, rien telecharge, rien d'importe.
# Usage : blender --background --factory-startup --python tools/blender/model_boosts.py -- <racine> [--no-render]
# Produit : assets/blender/boosts/boosts.blend, assets/models/boosts/<objet>.fbx (+ _parts.json),
#   assets/textures/boosts/MET_Boost_Banknote.png, planche assets/models/boosts/boosts_sheet.png,
#   tools/blender/finish_boosts_studio.luau, docs/reports/import-boosts-<date>.md
# Corrections imposees (Studio Director) : billets VERTS en EURO sans aucun motif reel (ni dollar, ni portrait, ni sceau,
# ni numero) : style de l'icone MET_Icon_Banknote du projet (cadre clair, ovale creme a la montagne, deux pastilles) et
# signe EUR dessine. Le medaillon « x2 », le halo et les etincelles de la planche sont de l'interface et des effets du jeu.
import bpy, sys, os, math, importlib
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import tex_tools as T
import chalet_kit as C

E = importlib.import_module("model_catalog_epic")      # revolve

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "boosts"
TDIR = os.path.join(root, "assets", "textures", "boosts")

KEYS = {
    "Gold": ("E2B03C", "Metal", 0.30, 1.0, False, "or poli (sablier)"),
    "GoldLight": ("FFD27A", "Neon", 0.30, 0.0, False, "sable lumineux du sablier"),
    "PaperGreen": ("4F8A52", "SmoothPlastic", 0.85, 0.0, False, "tranche des billets verts"),
    "BillFace": ("FFFFFF", "SmoothPlastic", 0.85, 0.0, False, "dessus du billet : ColorMap = MET_Boost_Banknote.png"),
    "Kraft": ("B58B5A", "Fabric", 0.90, 0.0, False, "bande de papier kraft de la liasse"),
}
S.register_keys(KEYS)
TRANSP = {"Glass": 0.6}


# =========================================================================================================
def tex_banknote(w=512, h=256):
    """Billet vert en euro, invente : fond vert, cadre clair, ovale creme a la montagne, 2 pastilles, signe EUR dans 2 coins,
    fines guillochures abstraites (ondes) ; aucun texte, aucun chiffre, aucun portrait, aucun sceau."""
    X, Y = T.grid(w, h)
    c = T.canvas(w, h, "5E9A5A")
    rng = np.random.default_rng(3)
    n = T.value_noise(w, h, 24, 12, rng, octaves=3)
    T.blend(c, (n - 0.5) * 0.25 + 0.5, "4F8A4C", 0.35)
    # ondes de guillochure (motif abstrait)
    for k in range(6):
        wv = np.sin(X / (18 + 3 * k) + k * 1.3) * (10 + 2 * k) + h * (0.2 + 0.12 * k)
        T.blend(c, np.clip(1 - np.abs(Y - wv) / 1.2, 0, 1), "7DB477", 0.5)
    # cadre : bord sombre, filet clair
    bx = np.minimum(np.minimum(X, w - X), np.minimum(Y, h - Y))
    T.blend(c, (bx < 10).astype(np.float32), "2F5E35", 1.0)
    T.blend(c, ((bx > 16) & (bx < 20)).astype(np.float32), "A9D3A0", 0.9)
    T.blend(c, ((bx > 24) & (bx < 26)).astype(np.float32), "A9D3A0", 0.6)
    # ovale central creme et montagne verte (comme l'icone du projet)
    cx, cy = w / 2, h / 2
    ov = ((X - cx) / 92) ** 2 + ((Y - cy) / 70) ** 2
    T.blend(c, (ov < 1).astype(np.float32), "E8DFC2", 1.0)
    T.blend(c, ((ov >= 1) & (ov < 1.12)).astype(np.float32), "2F5E35", 1.0)
    peak1 = (Y < cy - 34 + (60 - np.abs(X - (cx - 18)) * 1.25)) & (Y > cy - 36) & (ov < 1)
    peak2 = (Y < cy - 34 + (44 - np.abs(X - (cx + 26)) * 1.1)) & (Y > cy - 36) & (ov < 1)
    T.blend(c, (peak1 | peak2).astype(np.float32), "3E6E3E", 1.0)
    snow = (Y > cy - 34 + (60 - np.abs(X - (cx - 18)) * 1.25) - 14) & peak1
    T.blend(c, snow.astype(np.float32), "F4F7FB", 1.0)
    T.blend(c, ((Y > cy - 40) & (Y < cy - 34) & (np.abs(X - cx) < 70)).astype(np.float32), "3E6E3E", 1.0)
    # deux pastilles et deux barres verticales (de part et d'autre)
    for sx in (-1, 1):
        for sy in (-1, 1):
            d = np.hypot(X - (cx + sx * 165), Y - (cy + sy * 46))
            T.blend(c, (d < 22).astype(np.float32), "9CC994", 1.0)
            T.blend(c, ((d >= 22) & (d < 25)).astype(np.float32), "2F5E35", 1.0)
        bar = (np.abs(X - (cx + sx * 125)) < 7) & (np.abs(Y - cy) < 70)
        T.blend(c, bar.astype(np.float32), "9CC994", 1.0)
    # signe euro dessine (arc + 2 barres) dans deux coins opposes
    for ex, ey, sc in ((56, h - 54, 1.0), (w - 50, 54, 1.0)):
        r = 19 * sc
        ang = np.arctan2(Y - ey, X - ex)
        d = np.hypot(X - ex, Y - ey)
        arc = (np.abs(d - r) < 3.8) & (np.abs(ang) > math.radians(40))
        T.blend(c, arc.astype(np.float32), "E8DFC2", 1.0)
        for oy in (-6, 6):
            T.blend(c, ((np.abs(Y - (ey + oy)) < 2.6) & (X > ex - r - 6) & (X < ex + 5)).astype(np.float32), "E8DFC2", 1.0)
    return c


TEXS = {"Banknote": (os.path.join(TDIR, "MET_Boost_Banknote.png"), "dessus du billet (512 × 256) : `ColorMap` de "
                     "`MET_Boost_CashStack_BillFace`")} if __name__ == "__main__" else {}
if TEXS:
    w_, h_ = T.save_png(tex_banknote(), TEXS["Banknote"][0])
    print(f"TEX {os.path.relpath(TEXS['Banknote'][0], root)} {w_}x{h_}", flush=True)


# =========================================================================================================
# 1. Sablier dore (boost x2 vitesse) : 2,6 studs de haut
def b_hourglass(a):
    seg = 12
    disc = [(0.0, 0.0), (0.86, 0.0), (0.9, 0.07), (0.86, 0.15), (0.8, 0.19), (0.74, 0.22), (0.72, 0.3), (0.0, 0.3)]
    E.revolve(a, "Gold", disc, 0, 360, seg)
    E.revolve(a, "Gold", [(r, 2.62 - z) for r, z in disc], 0, 360, seg)
    for z in (0.1, 2.52):                                                                         # filets ouvrages
        E.revolve(a, "GoldLight", [(0.905, z - 0.02), (0.92, z), (0.905, z + 0.02)], 0, 360, seg)
    a.cyl("Gold", 0.5, 0.03, (0, 0, 2.62), seg=seg)                                              # medaillon du dessus
    glass = [(0.13, 0.3), (0.3, 0.42), (0.45, 0.6), (0.5, 0.85), (0.42, 1.1), (0.22, 1.24), (0.07, 1.31), (0.22, 1.38),
             (0.42, 1.52), (0.5, 1.77), (0.45, 2.02), (0.3, 2.2), (0.13, 2.32)]
    E.revolve(a, "Glass", glass, 0, 360, 12, closed_ring=False)
    a.group = "Sand"
    E.revolve(a, "GoldLight", [(0.0, 0.31), (0.12, 0.31), (0.28, 0.43), (0.42, 0.6), (0.45, 0.72), (0.3, 0.8), (0.12, 0.86),
                               (0.0, 0.88)], 0, 360, 10)                                        # tas du bas
    E.revolve(a, "GoldLight", [(0.0, 1.47), (0.06, 1.33), (0.2, 1.4), (0.38, 1.53), (0.43, 1.62), (0.3, 1.64), (0.0, 1.6)],
              0, 360, 10)                                                                        # reste du haut (entonnoir)
    a.cyl("GoldLight", 0.022, 0.48, (0, 0, 0.86), seg=6)                                         # filet de sable
    a.group = None
    for k in range(3):                                                                           # 3 colonnes tournees
        t = R(90 + 120 * k)
        x, y = 0.7 * math.cos(t), 0.7 * math.sin(t)
        a.cyl("Gold", 0.065, 2.02, (x, y, 0.3), seg=6)
        for z, r in ((0.55, 0.12), (1.31, 0.13), (2.07, 0.12)):
            a.uvsphere("Gold", r, (x, y, z), scale=(1, 1, 0.7), seg=6, rings=3)
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"Glint": ((0, 0, 1.31), None), "SandPivot": ((0, 0, 1.31), (1, 0, 0))},
                transp=TRANSP, groups_doc=[
        "Sablier d'or : 2 plateaux tournés à filets lumineux, 3 colonnes à bagues, ampoule de verre (`Glass`, transparence "
        "0,6), **sable lumineux** (`GoldLight`, Neon) : tas du bas, reste du haut, filet. Groupe `Sand` : le code peut "
        "retourner le sablier (rotation de 180° autour de l'axe X de `SandPivot`) au début du boost.",
        "Repère `Glint` : halo et étincelles d'or (ParticleEmitter du jeu, comme la planche) ; le médaillon « x2 » est de "
        "l'interface (BillboardGui), pas un maillage. Aucune collision (objet ramassé ou aperçu)."])


# 2. Liasse de billets verts (boost x2 argent) : 2,2 x 1,0 studs
def b_cash(a):
    L, Wd, th = 2.2, 1.0, 0.03
    rng = np.random.default_rng(5)
    z = 0.0
    for k in range(13):
        yaw = R(rng.uniform(-2.5, 2.5))
        dx, dy = rng.uniform(-0.04, 0.04), rng.uniform(-0.03, 0.03)
        a.box("PaperGreen", (L, Wd, th), (dx, dy, z + th / 2), rot=(0, 0, yaw))
        z += th
    top = z
    a.box("BillFace", (L, Wd, 0.012), (0.0, 0.0, top + 0.006), rot=(0, 0, R(1.5)))
    # bande de kraft (4 faces autour du milieu)
    bw, e = 0.42, 0.018
    a.bx("Kraft", (-bw / 2, -Wd / 2 - e, top + 0.012), (bw / 2, Wd / 2 + e, top + 0.012 + e))
    a.bx("Kraft", (-bw / 2, -Wd / 2 - e, -0.0), (bw / 2, Wd / 2 + e, e))
    for s in (-1, 1):
        a.bx("Kraft", (-bw / 2, s * (Wd / 2) - (e if s < 0 else 0), 0.0), (bw / 2, s * (Wd / 2) + (0 if s < 0 else e), top + 0.03))
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"Glint": ((0, 0, top + 0.3), None)}, groups_doc=[
        "Liasse de 14 billets **verts en euro, inventés** (style de l'icône `MET_Icon_Banknote` : cadre clair, ovale crème à "
        "la montagne, pastilles, signe € dessiné) : **aucun motif réel** (ni dollar, ni portrait, ni sceau, ni numéro, ni "
        "texte). Tranches légèrement décalées (`PaperGreen`), billet du dessus `BillFace` (ColorMap = "
        "`MET_Boost_Banknote.png`, UV dédiées), bande de **papier kraft** (`Kraft`).",
        "Repère `Glint` : halo vert et étincelles (effet du jeu) ; médaillon « x2 » en interface. Aucune collision."])


def uv_hook(objs):
    for ob in objs:
        if ob.name.split(".")[0].endswith("_BillFace"):
            T.uv_planar(ob, ax=(0, 1))


T.add_uv_hook(uv_hook)

SPECS = [dict(name="MET_Boost_Hourglass", builder=b_hourglass, folder="Boosts", budget=1500, file="hourglass", short="Sablier doré"),
         dict(name="MET_Boost_CashStack", builder=b_cash, folder="Boosts", budget=400, file="cash_stack", short="Liasse de billets")]
ROLE = {"MET_Boost_Hourglass": "Sablier doré : boost ×2 vitesse", "MET_Boost_CashStack": "Liasse de billets verts : boost ×2 argent"}


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"], extra_alpha={"Glass": 0.35})
        for o in b["objs"]:
            k = T.key_of(o)
            if k == "GoldLight":
                o.data.materials[0] = V.simple_mat("M_GoldLight_glow", "FFD27A", 0.3, emit=2.5)
            elif k == "Gold":
                o.data.materials[0] = V.simple_mat("M_Gold_prev", "E2B03C", 0.3)
            elif k == "BillFace":
                o.data.materials[0] = T.image_mat("M_bill", TEXS["Banknote"][0], rough=0.8)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "bo_tmp", ref, res=(620, 480), samples=48, zoom=1.0)
    for o in ref:
        o.hide_render = True
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    hg = [b for b in built if b["spec"]["name"] == "MET_Boost_Hourglass"][0]["objs"]
    cs = [b for b in built if b["spec"]["name"] == "MET_Boost_CashStack"][0]["objs"]
    for o in hg + cs:
        o.hide_render = o.name.split(".")[0].endswith("_Anchor")
    for o in cs:
        o.location.x += 2.2 * U
    for o in hg:
        o.location.x -= 1.0 * U
    t.append(C.shot(sc, (-2.2, -1.2, 0), (3.6, 1.2, 2.8), os.path.join(mdir, "bo_tmp_close.png"), label="Gros plan (sans halo : "
                    "effet du jeu)", res=(620, 480), samples=48, direction=(0.6, 1.0, 0.55), lens=55))
    for o in cs:
        o.location.x -= 2.2 * U
    for o in hg:
        o.location.x += 1.0 * U
    t.append(os.path.join(mdir, "bo_tmp_tex.png"))
    px = S.load_rgba(TEXS["Banknote"][0])
    pad = np.ones((480, 620, 4), np.float32)
    pad[..., :3] = T.hexf("EEF3FA")
    y0, x0 = (480 - px.shape[0]) // 2, (620 - px.shape[1]) // 2
    pad[y0:y0 + px.shape[0], x0:x0 + px.shape[1]] = px
    T.save_png(pad, t[-1])
    S.save_grid(t, 2, os.path.join(mdir, "boosts_sheet.png"))
    print("SHEET boosts_sheet.png", flush=True)
    return [f"assets/models/{CAT}/boosts_sheet.png"]


INTRO = ["Planche 141 « Boosts en jeu » : deux petits objets gagnés en jeu, posables ou affichés en aperçu (ViewportFrame).",
         "Corrections imposées : billets **verts en euro sans aucun motif réel** (style de l'icône `MET_Icon_Banknote` du "
         "projet) ; aucun logo ni nom (le titre « ALPIKA » de la planche n'est pas le nom du jeu, DEC-050) ; le médaillon "
         "« x2 », le halo et les étincelles sont de l'interface et des effets du jeu (repère `Glint`)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "1 image à envoyer (`MET_Boost_Banknote.png`, type Image), puis ColorMap de `MET_Boost_CashStack_BillFace` "
          "(SurfaceAppearance) : la finition générée ne connaît pas encore l'ID.",
          "Transparence du verre (0,6) posée par la finition ; Neon `GoldLight` à vérifier en qualité basse (reste lisible "
          "sans le flou lumineux)."]

if __name__ == "__main__":
    models = V.run_pipeline(root, "model_boosts.py", "boosts", "Boosts en jeu (planche 141)", SPECS, render_fn=render,
                            do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]), finish_title="boosts en jeu",
                            category=CAT, fiche_prefix="import", finish_prefix="finish")
    rows = ["| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |", "|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        rows.append(f"| `{m['name']}` | {ROLE[m['name']]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / "
                    f"{m['budget']} | {len(m['rr']['parts'])} |")
    imgs = ["| Image | Usage |", "|---|---|"] + [f"| `{os.path.relpath(p, root).replace(os.sep, '/')}` | {d} |" for p, d in TEXS.values()]
    d = dict(title="Boosts en jeu (planche 141)", script="model_boosts.py", blend=f"assets/blender/{CAT}/boosts.blend",
             models=models, renders=[f"assets/models/{CAT}/boosts_sheet.png"] if DO_RENDER else [],
             finish="finish_boosts_studio.luau", intro=INTRO, sections=[("Synthèse (mesurée sur les FBX relus)", rows),
                                                                        ("Image", imgs)], limits=LIMITS)
    V.write_fiche(os.path.join(root, "docs", "reports", f"import-boosts-{V.TODAY}.md"), d)
    print(f"BOOSTS_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
