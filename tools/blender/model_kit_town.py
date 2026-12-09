# model_kit_town.py : BATIMENTS DU VILLAGE CONSTRUITS AVEC LE KIT N° 1 (lot G de l'agent Art permanent, DEC-084, DEC-087,
# DEC-088). Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_kit_town.py -- <racine> [--no-render]
# Produit : assets/blender/kit_town/kit_town.blend, assets/models/kit_town/<piece>.fbx (+ _parts.json), recipes.json,
#   planches kit_town_sheet.png (pieces nouvelles et batiments, avatar de 5 studs) et kit_town_place.png (place de la mairie
#   composee avec le kit de la rue, lot F), tools/blender/finish_kit_town_studio.luau, docs/reports/import-kit-town-<date>.md
#
# Commande : lot G de docs/reports/art-inventaire-planches-2026-12-09.md :
#  - planche 80 : mairie (rez de pierre, etage de bois, pignon sur rue a horloge, clocheton a cloche, balcon, perron a
#    rampes de bois, double porte, panneau d'affichage, drapeaux) ;
#  - planche 77 : chalets a boutiques de la place (vitrines, auvents, enseignes vierges, balcons, guirlandes) ;
#  - planches 81 et 81_v2 : variantes de maisons d'habitants (maisonnette de pierre a porche, maison crepie).
# METHODE (DEC-084) : chaque batiment est ASSEMBLE avec les pieces du kit village n° 1 (tools/blender/model_kit_village.py :
# fonctions de pieces, Rec, place) + 7 pieces nouvelles de ce script (clocheton, horloge, panneau d'affichage, drapeau,
# perron, double porte, mur de pierre a vitrine), puis fusionne par matiere (une MeshPart par cle).
# Le kit n° 1 lance son pipeline a l'import : on n'en charge que la partie « pieces et recettes » (jusqu'aux rendus).
# Regle §43 (Art Bible) : tout ce qui depasse le haut des murs est dans le groupe `Roof` ; repere `StoreyBase`.
# Aucun texte, chiffre, logo ni marque (DEC-050) : cadran d'horloge sans chiffres (traits seulement), enseignes, panneau
# d'affichage et drapeaux VIERGES (SurfaceGui pose par le jeu).
import bpy, bmesh, sys, os, math, json
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "kit_town"
PFX = "MET_KitTown_"
PI = math.pi


def load_kit_village():
    """Pieces, Rec et place du kit n° 1, sans lancer son pipeline (source jusqu'a la section des rendus)."""
    path = os.path.join(HERE, "model_kit_village.py")
    src = open(path, encoding="utf-8").read()
    cut = src.index("# Rendus : planche des pieces")
    ns = {"__name__": "kit_village_lib", "__file__": path}
    exec(compile(src[:cut], path, "exec"), ns)
    return ns


KV = load_kit_village()
H, PLINTH, ROOF_BASE, BAL_FLOOR, DOOR = KV["H"], KV["PLINTH"], KV["ROOF_BASE"], KV["BAL_FLOOR"], KV["DOOR"]
Rec, win_over = KV["Rec"], KV["win_over"]

KEYS = {
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton : cloche du clocheton, aiguilles d'horloge (reprise des lots A-D)"),
    "Cork": ("A8784A", "Fabric", 0.95, 0.0, False, "liege du panneau d'affichage (planche 80)"),
    "BannerNavy": ("1E3A78", "Fabric", 0.90, 0.0, False, "toile bleu nuit des drapeaux de la mairie (planche 80, reprise du lot D)"),
}
S.register_keys(S.BLOCK_KEYS)
S.register_keys(KEYS)


def place_g(dst, name, loc=(0, 0, 0), rotz=0.0, rc=None):
    """Comme place() du kit n° 1, mais garde les groupes : groupe courant du modele (ex. `Roof`) + groupe de la piece
    (ex. `Sign`, `Hands`) -> MeshPart <Modele>_<Groupe>_<Cle> (ex. `RoofHands`). Regle §43 : « Roof » en tete."""
    t, info = KV["build_tmp"](name)
    M = Matrix.Translation(Vector(loc)) @ Matrix.Rotation(R(rotz), 4, "Z")
    R3 = M.to_3x3()
    rc = rc or {}
    g0 = dst.group
    for k, b in t.bms.items():
        sg, base = k.rsplit("_", 1) if "_" in k else (None, k)
        key = rc.get(base, base)
        grp = (g0 or "") + (sg or "")
        dst.group = grp or None
        db = dst.bm(key)
        dst.keep_normals.add(f"{grp}_{key}" if grp else key)
        sl = [b.faces.layers.float[n] for n in ("gx", "gy", "gz")]
        dl = [db.faces.layers.float[n] for n in ("gx", "gy", "gz")]
        vm = {v: db.verts.new(M @ v.co) for v in b.verts}
        for f in b.faces:
            nf = db.faces.new([vm[v] for v in f.verts])
            nf.smooth = f.smooth
            g = R3 @ Vector((f[sl[0]], f[sl[1]], f[sl[2]]))
            nf[dl[0]], nf[dl[1]], nf[dl[2]] = g.x, g.y, g.z
        b.free()
    dst.group = g0
    rec = getattr(dst, "_recipe", None)
    if rec is not None:
        rec.append(dict(piece=name, x=loc[0], y=loc[1], z=loc[2], rotz=rotz, recolor=rc, group=g0 or ""))
    return info, M


KV["place"] = place_g   # Rec.p appelle `place` dans l'espace du kit n° 1


# =========================================================================================================
# PIECES NOUVELLES (memes conventions que le kit n° 1 : pivot = point d'accroche, exterieur +Y)
def p_belfry(a):
    """Clocheton de faitage (planche 80) : pivot au centre du dessous du socle (le socle s'enfonce dans le toit)."""
    hb = 4.0
    a.bx("WoodDark", (-1.6, -1.6, 0), (1.6, 1.6, hb), grain=(0, 0, 1))
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.bx("Timber", (sx * 1.6 - 0.2, sy * 1.6 - 0.2, 0), (sx * 1.6 + 0.2, sy * 1.6 + 0.2, hb + 3.0))
    a.bx("Timber", (-1.75, -1.75, hb - 0.3), (1.75, 1.75, hb))
    for k in range(4):
        M = Matrix.Rotation(R(90 * k), 3, "Z")
        p = lambda x, y, z: tuple(M @ Vector((x, y, z)))
        vs = a.bx("WoodLight", (-1.4, 1.5, hb), (1.4, 1.62, hb + 0.8), grain=(1, 0, 0))
        S.xform(vs, Matrix.Rotation(R(90 * k), 4, "Z"))
        vs = a.bx("Timber", (-1.4, 1.42, hb + 2.55), (1.4, 1.7, hb + 3.0), grain=(1, 0, 0))
        S.xform(vs, Matrix.Rotation(R(90 * k), 4, "Z"))
        for s in (-1, 1):
            a.beam("Timber", p(s * 1.4, 1.56, hb + 1.8), p(s * 0.7, 1.56, hb + 2.6), 0.22, 0.22)
    # cloche (groupe Bell : le code la fait osciller autour du joug)
    g = a.group
    a.group = "Bell"
    zc = hb + 0.9
    a.cyl("Brass", 0.82, 0.16, (0, 0, zc), seg=12)
    a.cyl("Brass", 0.76, 1.05, (0, 0, zc + 0.16), r2=0.42, seg=12)
    a.uvsphere("Brass", 0.42, (0, 0, zc + 1.2), seg=10, rings=5)
    a.cyl("Iron", 0.12, 0.5, (0, 0, zc + 1.5), seg=6)
    a.group = g
    a.bx("Timber", (-1.5, -0.18, hb + 2.0), (1.5, 0.18, hb + 2.35))
    top = a.gable_roof(3.6, 3.6, hb + 3.0, 40.0, overhang=0.55, thick=0.2, snow=0.32, ridge_axis="Y", roof_key="WoodDark",
                       snow_key="Snow", gable_key="WoodDark")
    a.cone("Iron", 0.12, 1.0, (0, 0, top - 0.1), seg=6)
    a.uvsphere("Brass", 0.14, (0, 0, top + 0.35), seg=6, rings=4)
    for s in (-1, 1):
        V.icicles_y(a, -1.9, 1.9, s * 2.3, hb + 2.65, 3, hmax=0.6, seed=s)
    return dict(markers={"Bell": ((0, 0, hb + 2.15), (0, 1, 0)), "Top": ((0, 0, top + 0.5), None)},
                groups_doc=["Clocheton (planche 80) : socle de planches à poteaux d'angle, chambre ouverte à garde-corps et "
                            "aisseliers, cloche de laiton dans le groupe `Bell` (le code la balance autour du joug, repère "
                            "`Bell`), petit toit à deux pans enneigé, épi. Pivot au centre du dessous du socle."])


def p_clock(a, s=0.85):
    """Horloge murale VIERGE (cadran sans chiffres) ; pivot = bas du cadre, dans le plan du mur."""
    r = 1.3 * s
    zc = r
    rx = (R(-90), 0, 0)
    a.cyl("Timber", r, 0.28, (0, 0, zc), rot=rx, seg=16)
    a.cyl("Paper", 1.06 * s, 0.34, (0, 0, zc), rot=rx, seg=16)
    for k in range(12):
        t = 2 * PI * k / 12
        L = 0.24 * s if k % 3 == 0 else 0.14 * s
        rr = 0.88 * s
        a.box("Iron", (0.07 * s, 0.04, L), (rr * math.sin(t), 0.36, zc + rr * math.cos(t)), rot=(0, t, 0))
    g = a.group
    a.group = "Hands"
    a.box("Iron", (0.11 * s, 0.04, 0.55 * s), (0.27 * s * math.sin(R(-60)), 0.4, zc + 0.27 * s * math.cos(R(-60))), rot=(0, R(-60), 0))
    a.box("Iron", (0.08 * s, 0.04, 0.82 * s), (0, 0.44, zc + 0.38 * s))
    a.cyl("Brass", 0.1 * s, 0.1, (0, 0.38, zc), rot=rx, seg=8)
    a.group = g
    a.box("Snow", (2.0 * r * 0.75, 0.32, 0.14), (0, 0.16, zc + r + 0.02), bevel=0.05, smooth=True)
    return dict(markers={"Clock": ((0, 0.45, zc), (0, 1, 0))},
                groups_doc=["Horloge (planche 80) : cadre de bois sombre, cadran crème `_Paper` SANS chiffres (12 traits de "
                            "fer), aiguilles de fer dans le groupe `Hands` (le code les fait tourner autour du repère `Clock`)."])


def p_notice(a):
    for s in (-1, 1):
        a.bx("Timber", (s * 2.0 - 0.22, -0.22, 0), (s * 2.0 + 0.22, 0.22, 5.6), grain=(0, 0, 1))
    a.bx("WoodLight", (-2.0, -0.18, 2.0), (2.0, 0.12, 4.9), grain=(1, 0, 0))
    g = a.group
    a.group = "Sign"
    a.bx("Cork", (-1.7, 0.12, 2.25), (1.7, 0.16, 4.65))
    a.group = g
    for (x0, x1, z0, z1) in ((-1.5, -0.6, 3.4, 4.5), (-0.4, 0.5, 2.5, 3.7), (0.7, 1.5, 3.2, 4.4)):
        a.bx("Paper", (x0, 0.16, z0), (x1, 0.18, z1))
    a.bx("WoodLight", (-2.2, -0.3, 1.8), (2.2, 0.45, 2.0))
    pitch = R(25)
    for sy in (-1, 1):
        c = Vector((0, sy * 0.6, 5.85))
        a.box("WoodDark", (5.0, 1.5, 0.14), tuple(c), rot=(sy * pitch, 0, 0))
        a.box("Snow", (4.9, 1.45, 0.24), tuple(c + Vector((0, 0, 0.18))), rot=(sy * pitch, 0, 0), bevel=0.06, smooth=True)
    V.icicles(a, -2.2, 2.2, 1.3, 5.5, 5, hmax=0.6, seed=0.5)
    cols = V.Cols()
    cols.add("Board", (-2.25, -0.3, 0), (2.25, 0.45, 5.6))
    return dict(cols=cols, markers={"Sign": ((0, 0.18, 3.45), (0, 1, 0))},
                groups_doc=["Panneau d'affichage (planche 80) : 2 poteaux, cadre de bois clair, liège VIERGE `_Sign_Cork` "
                            "(repère `Sign` : annonces, quêtes du jour ou événements posés par le jeu en SurfaceGui), 3 feuilles "
                            "crème vierges, petit toit enneigé à glaçons."])


def p_flag(a):
    """Drapeau sur hampe murale (planche 80) ; pivot = plaque murale, dans le plan du mur, la hampe part vers +Y et le haut."""
    a.bx("Iron", (-0.3, 0, -0.0), (0.3, 0.12, 0.9))
    p0, p1 = Vector((0, 0.1, 0.45)), Vector((0, 3.2, 3.55))
    a.beam("Iron", tuple(p0), tuple(p1), 0.12, 0.12)
    a.uvsphere("Brass", 0.18, tuple(p1 + (p1 - p0).normalized() * 0.15), seg=6, rings=4)
    q0, q1 = p0.lerp(p1, 0.3), p0.lerp(p1, 0.95)
    g = a.group
    a.group = "Sign"
    a.prism_x("BannerNavy", [(q0.y, q0.z - 0.05), (q1.y, q1.z - 0.05), (q1.y, q1.z - 3.6), (q0.y, q0.z - 3.6)], -0.04, 0.04)
    a.group = g
    m = ((q0 + q1) / 2) - Vector((0, 0, 1.8))
    return dict(markers={"Sign": ((0.05, m.y, m.z), (1, 0, 0)), "Sign_Back": ((-0.05, m.y, m.z), (-1, 0, 0))},
                groups_doc=["Drapeau sur hampe (planche 80) : plaque murale, hampe de fer inclinée à 45° vers l'extérieur, "
                            "pommeau de laiton, toile VIERGE bleu nuit `_Sign_BannerNavy` (emblème de la station posé par le "
                            "jeu, repères `Sign` et `Sign_Back`)."])


def p_perron(a, w=8.0):
    hw = w / 2
    for d, za, zb in ((3.0, 0.0, 0.5), (2.0, 0.5, 1.0), (1.0, 1.0, 1.5)):
        a.bx("Stone", (-hw, 0.0, za), (hw, d, zb - 0.15))
        a.bx("Concrete", (-hw, 0.0, zb - 0.15), (hw, d + 0.1, zb), bevel=0.04)
    for s in (-1, 1):
        x0, x1 = sorted((s * hw, s * (hw + 0.7)))
        a.prism_x("Stone", [(0, 0), (3.3, 0), (3.3, 0.7), (0, 1.9)], x0, x1)
        xc = (x0 + x1) / 2
        posts = ((3.05, 0.7), (0.3, 1.85))
        for y, zb in posts:
            a.bx("Timber", (xc - 0.22, y - 0.22, zb), (xc + 0.22, y + 0.22, zb + 3.7))
            a.bx("Snow", (xc - 0.25, y - 0.25, zb + 3.7), (xc + 0.25, y + 0.25, zb + 3.85), bevel=0.04, smooth=True)
        a.beam("WoodLight", (xc, 3.05, 4.1), (xc, 0.3, 5.25), 0.3, 0.3)
        a.beam("Snow", (xc, 3.05, 4.3), (xc, 0.3, 5.45), 0.28, 0.12, smooth=True)
        a.beam("WoodLight", (xc, 3.05, 1.3), (xc, 0.3, 2.45), 0.22, 0.22)
        for k in range(1, 4):
            y = 3.05 - 2.75 * k / 4
            zlo = 1.3 + 1.15 * k / 4
            a.bx("WoodLight", (xc - 0.1, y - 0.1, zlo), (xc + 0.1, y + 0.1, zlo + 2.8))
        V.drift(a, (s * (hw + 0.5), 3.5, 0), (0.8, 0.6, 0.5), key="SnowShade", sub=1)
    cols = V.Cols()
    for d, zb in ((3.0, 0.5), (2.0, 1.0), (1.0, 1.5)):
        cols.add(f"Step_{int(zb * 2)}", (-hw, 0, 0), (hw, d, zb))
    for s in (-1, 1):
        x0, x1 = sorted((s * hw, s * (hw + 0.7)))
        cols.add(f"Rail_{'R' if s > 0 else 'L'}", (x0, 0, 0), (x1, 3.3, 5.0))
    return dict(cols=cols, markers={"Top": ((0, 0.5, 1.5), (0, 1, 0)), "Bottom": ((0, 3.6, 0), (0, -1, 0))},
                groups_doc=["Perron de 8 (planche 80) : 3 marches de pierre à nez clairs (sol → seuil 1,5, comme `Steps_Stone`), "
                            "2 murs d'échiffre, rampes de bois à balustres et main courante enneigée. Pivot dans le plan du mur."])


def p_door_double(a):
    x0, x1, z0, z1 = DOOR
    KV["window_trim"](a, DOOR, tr=0.35)
    for s in (-1, 1):
        xa, xb = (0.03, x1 - 0.02) if s > 0 else (x0 + 0.02, -0.03)
        a.bx("Timber", (xa, -0.5, 0), (xb, -0.3, z1), grain=(0, 0, 1))
        for (za, zb) in ((0.8, 3.2), (3.8, 6.7)):
            a.bx("WoodLight", (xa + 0.3, -0.3, za), (xb - 0.3, -0.22, zb), bevel=0.04, grain=(0, 0, 1))
        a.bx("Iron", (s * 0.25 - 0.06, -0.22, 3.4), (s * 0.25 + 0.06, -0.05, 4.0))
        for zz in (1.0, z1 - 1.4):
            a.bx("Iron", ((xb - 0.9) if s > 0 else xa, -0.32, zz), (xb if s > 0 else xa + 0.9, -0.24, zz + 0.16))
    KV["drip_head"](a, DOOR, tr=0.35)
    return dict(markers={"Door": ((0, 0.6, 0), (0, 1, 0))},
                groups_doc=["Double porte à panneaux moulurés (planche 80) : 2 vantaux `Timber`, panneaux en relief, poignées et "
                            "pentures de fer ; se pose au même CFrame qu'un mur à porte du kit n° 1."])


NEW = [("Belfry", p_belfry, 2000, "clocheton à cloche (groupe `Bell`), à poser sur un faîtage"),
       ("Clock_Face", p_clock, 600, "horloge murale à cadran vierge (groupe `Hands`)"),
       ("Notice_Board", p_notice, 800, "panneau d'affichage à liège vierge"),
       ("Flag_Wall", p_flag, 300, "drapeau vierge sur hampe murale"),
       ("Perron_8", p_perron, 1200, "perron de 8 à rampes de bois"),
       ("Door_Double", p_door_double, 500, "double porte à panneaux"),
       ("Wall_Stone_Shop", None, 400, "mur de pierre à vitrine 6 × 6,5 (complète le kit n° 1)")]
for short, fn, _, role in NEW:
    if fn is None:
        KV["PIECES"][short] = (KV["p_wall"], dict(mat="Stone", kind="Shop"))
        KV["WID"][short] = 8
    else:
        KV["PIECES"][short] = (fn, {})
    KV["ROLE"][short] = role


# =========================================================================================================
# BATIMENTS (recettes : pieces du kit n° 1 + pieces nouvelles, fusionnees par matiere)
def roof_on(a):
    a.group = "Roof"


def roof_off(a):
    a.group = None


def finish_bld(a, cols, markers, docs):
    KV["RECIPES"][a.name] = a._recipe
    KV["center_box"](a)
    return dict(cols=cols, markers=markers, groups_doc=docs)


def front_balconies(r, xs, L, z2, W):
    for x in xs:
        r.p("Balcony_8", x, L / 2, z2 - BAL_FLOOR, 0)
        r.p("Railing_8", x, L / 2 + 4 - 0.25, z2, 0)
    x0, x1 = min(xs) - 4, max(xs) + 4
    r.p("Railing_4", x0 + 0.25, L / 2 + 2, z2, 90)
    r.p("Railing_4", x1 - 0.25, L / 2 + 2, z2, 90)


def gable_roof_y(r, a, W, L, top, mat="Wood", chimney=(5.0, -3.0)):
    """Pignon sur rue (faitage selon Y), portee W (16 ou 24), longueur L (multiple de 8)."""
    roof_on(a)
    r.p(f"Gable_S{int(W)}_{mat}", 0, L / 2, top, 0)
    r.p(f"Gable_S{int(W)}_{mat}", 0, -L / 2, top, 180)
    for y in [-L / 2 + 4 + 8 * i for i in range(int(L // 8))]:
        r.p(f"Roof_S{int(W)}_Mid8", 0, y, top - ROOF_BASE, 0)
    r.p(f"Roof_S{int(W)}_End", 0, L / 2, top - ROOF_BASE, 0)
    r.p(f"Roof_S{int(W)}_End", 0, -L / 2, top - ROOF_BASE, 180)
    if chimney:
        r.p("Chimney_Stone", chimney[0], chimney[1], top, 0)
    roof_off(a)


def gable_roof_x(r, a, W, L, top, segs, mat="Wood", chimney=(-5.0, -2.0)):
    """Faitage parallele a la facade (selon X), portee L = 16 ; segs = tronçons (8 ou 4) de gauche a droite."""
    roof_on(a)
    r.p(f"Gable_S16_{mat}", W / 2, 0, top, -90)
    r.p(f"Gable_S16_{mat}", -W / 2, 0, top, 90)
    x = -W / 2
    for sl in segs:
        r.p(f"Roof_S16_Mid{int(sl)}", x + sl / 2, 0, top - ROOF_BASE, 90)
        x += sl
    r.p("Roof_S16_End", W / 2, 0, top - ROOF_BASE, -90)
    r.p("Roof_S16_End", -W / 2, 0, top - ROOF_BASE, 90)
    if chimney:
        r.p("Chimney_Stone", chimney[0], chimney[1], top, 0)
    roof_off(a)


def steps_cols(cols, x, L, w=4.0):
    for d, zb in ((3.0, 0.5), (2.0, 1.0), (1.0, 1.5)):
        cols.add(f"Step_{int(zb * 2)}_{int(x + 50)}", (x - w / 2, L / 2, 0), (x + w / 2, L / 2 + d, zb))


# --- Mairie (planche 80) ------------------------------------------------------------------------------------------
def town_hall(a):
    W, L = 24.0, 16.0
    r = Rec(a, W, L)
    r.ring(0.0, "Plinth_8", "Plinth_4")
    r.corners("Plinth_Corner", 0.0)
    z = PLINTH
    r.edge("F", z, ["Wall_Stone_Window", "Wall_Stone_Door", "Wall_Stone_Window"],
           over={0: win_over(), 1: [("Door_Double", None)], 2: win_over()})
    r.edge("B", z, ["Wall_Stone_Plain8", "Wall_Stone_Window", "Wall_Stone_Plain8"], over={1: win_over(shutters=False)})
    r.edge("R", z, ["Wall_Stone_Window", "Wall_Stone_Plain8"], over={0: win_over()})
    r.edge("L", z, ["Wall_Stone_Plain8", "Wall_Stone_Window"], over={1: win_over()})
    r.corners("Corner_Stone", z)
    z2 = z + H
    r.ring(z2 - 0.3, "Band_8", "Band_4")
    r.edge("F", z2, ["Wall_Wood_Window", "Wall_Wood_Door", "Wall_Wood_Window"],
           over={0: win_over(), 1: [("Door_Glazed", None)], 2: win_over()})
    r.edge("B", z2, ["Wall_Wood_Plain8", "Wall_Wood_Window", "Wall_Wood_Plain8"], over={1: win_over(shutters=False)})
    r.edge("R", z2, ["Wall_Wood_Window", "Wall_Wood_Plain8"], over={0: win_over(shutters=False)})
    r.edge("L", z2, ["Wall_Wood_Plain8", "Wall_Wood_Window"], over={1: win_over(shutters=False)})
    r.corners("Corner_Timber", z2)
    top = z2 + H
    gable_roof_y(r, a, W, L, top, chimney=(6.0, -4.0))
    roof_on(a)
    r.p("Clock_Face", 0, L / 2, top + 4.85, 0)
    r.p("Belfry", 0, 2.5, top + 7.2, 0)
    roof_off(a)
    front_balconies(r, (0.0,), L, z2, W)
    r.p("Perron_8", 0, L / 2, 0, 0)
    for x in (-3.3, 3.3):
        r.p("Lamp_Wall", x, L / 2, z + 4.9, 0)
    r.p("Flag_Wall", W / 2, L / 2 - 1.6, z2 + 0.6, -90)
    r.p("Flag_Wall", -W / 2, L / 2 - 1.6, z2 + 0.6, 90)
    r.p("Notice_Board", -8.5, L / 2 + 4.0, 0, 0)
    cols = V.Cols()
    cols.add("Body", (-W / 2, -L / 2, 0), (W / 2, L / 2, top))
    cols.add("Balcony", (-4, L / 2, z2 - 0.8), (4, L / 2 + 4, z2))
    cols.add("BalconyRail", (-4, L / 2 + 3.5, z2), (4, L / 2 + 4, z2 + 3.5))
    for d, zb in ((3.0, 0.5), (2.0, 1.0), (1.0, 1.5)):
        cols.add(f"Step_{int(zb * 2)}", (-4, L / 2, 0), (4, L / 2 + d, zb))
    for s in (-1, 1):
        x0, x1 = sorted((s * 4, s * 4.7))
        cols.add(f"PerronRail_{'R' if s > 0 else 'L'}", (x0, L / 2, 0), (x1, L / 2 + 3.3, 5.0))
    cols.add("Notice", (-10.75, L / 2 + 3.7, 0), (-6.25, L / 2 + 4.45, 5.6))
    marks = {"Door_1": ((0, L / 2 + 3.6, 0), (0, 1, 0)), "StoreyBase": ((0, 0, top), (0, 1, 0)),
             "Smoke_1": ((6.0, -4.0, top + 8.4), (0, 0, 1)), "Clock": ((0, L / 2 + 0.45, top + 4.85 + 1.1), (0, 1, 0)),
             "Bell": ((0, 2.5, top + 7.2 + 6.15), (0, 1, 0)), "Notice": ((-8.5, L / 2 + 4.18, 3.45), (0, 1, 0)),
             "Balcony": ((0, L / 2 + 2, z2), (0, 1, 0)),
             "Lights_1": ((-3.3, L / 2 + 1.0, z + 4.9 + 0.35), None), "Lights_2": ((3.3, L / 2 + 1.0, z + 4.9 + 0.35), None)}
    return finish_bld(a, cols, marks, [
        "Mairie (planche 80) : rez de pierre (`Wall_Stone_*`, angles en pierres de taille), étage de bois sur bandeau, pignon "
        "sur rue (portée 24) portant l'horloge VIERGE (`RoofHands_Iron` = aiguilles, repère `Clock`), clocheton de faîtage à "
        "cloche (`RoofBell_Brass`, repère `Bell`), balcon central à balustres découpés et porte-fenêtre, double porte "
        "(`Door_Double`) sur perron de 8 à rampes (`Perron_8`), 2 lanternes, 2 drapeaux VIERGES bleu nuit sur les angles "
        "(`_Sign_BannerNavy`), panneau d'affichage à liège VIERGE (`_Sign_Cork`, repère `Notice`). Volets côté rue et sur les côtés du rez seulement.",
        "Règle §43 : pignons, pans, neige, cheminée, horloge et clocheton dans le groupe `Roof` ; repère `StoreyBase` au haut "
        "des murs de l'étage. Assemblée uniquement avec les pièces du kit n° 1 et les pièces nouvelles du lot G "
        "(`recipes.json`)."])


# --- Chalet a boutiques A (planche 77, a gauche) : rez de pierre a 2 vitrines, etage a balcon filant ----------------
def shop_chalet_A(a):
    W, L = 24.0, 16.0
    r = Rec(a, W, L)
    r.ring(0.0, "Plinth_8", "Plinth_4")
    r.corners("Plinth_Corner", 0.0)
    z = PLINTH
    r.edge("F", z, ["Wall_Stone_Shop", "Wall_Stone_Door", "Wall_Stone_Shop"],
           over={0: [("Window_Shop", None)], 1: [("Door_Glazed", None)], 2: [("Window_Shop", None)]})
    r.edge("B", z, ["Wall_Stone_Plain8", "Wall_Stone_Plain8", "Wall_Stone_Plain8"])
    r.edge("R", z, ["Wall_Stone_Window", "Wall_Stone_Plain8"], over={0: win_over(shutters=False)})
    r.edge("L", z, ["Wall_Stone_Plain8", "Wall_Stone_Window"], over={1: win_over(shutters=False)})
    r.corners("Corner_Stone", z)
    for x in (-8.0, 8.0):
        r.p("Awning_8", x, L / 2, z + 6.8, 0)
    r.p("Sign_Board", 0, L / 2, z + 7.95, 0)
    for x in (-3.3, 3.3):
        r.p("Lamp_Wall", x, L / 2, z + 4.9, 0)
    z2 = z + H
    r.ring(z2 - 0.3, "Band_8", "Band_4")
    r.edge("F", z2, ["Wall_Wood_Window", "Wall_Wood_Door", "Wall_Wood_Window"],
           over={0: win_over(box=True), 1: [("Door_Glazed", None)], 2: win_over(box=True)})
    r.edge("B", z2, ["Wall_Wood_Plain8", "Wall_Wood_Plain8", "Wall_Wood_Plain8"])
    r.edge("R", z2, ["Wall_Wood_Window", "Wall_Wood_Plain8"], over={0: win_over(shutters=False)})
    r.edge("L", z2, ["Wall_Wood_Plain8", "Wall_Wood_Window"], over={1: win_over(shutters=False)})
    r.corners("Corner_Timber", z2)
    front_balconies(r, (-8.0, 0.0, 8.0), L, z2, W)
    for x in (-8.0, 0.0, 8.0):
        r.p("Garland_8", x, L / 2 + 3.75, z2 + 2.9, 0)
    top = z2 + H
    gable_roof_y(r, a, W, L, top, chimney=(-5.0, -3.0))
    r.p("Steps_Stone", 0, L / 2, 0, 0)
    cols = V.Cols()
    cols.add("Body", (-W / 2, -L / 2, 0), (W / 2, L / 2, top))
    cols.add("Balcony", (-W / 2, L / 2, z2 - 0.8), (W / 2, L / 2 + 4, z2))
    cols.add("BalconyRail", (-W / 2, L / 2 + 3.5, z2), (W / 2, L / 2 + 4, z2 + 3.5))
    steps_cols(cols, 0.0, L)
    marks = {"Door_1": ((0, L / 2 + 3.4, 0), (0, 1, 0)), "StoreyBase": ((0, 0, top), (0, 1, 0)),
             "Sign": ((0, L / 2 + 0.33, z + 9.05), (0, 1, 0)), "Display_1": ((-8, L / 2 - 0.8, z + 1.85), (0, 1, 0)),
             "Display_2": ((8, L / 2 - 0.8, z + 1.85), (0, 1, 0)), "Balcony": ((0, L / 2 + 2, z2), (0, 1, 0)),
             "Smoke_1": ((-5.0, -3.0, top + 8.4), (0, 0, 1)),
             "Lights_1": ((-3.3, L / 2 + 1.0, z + 5.25), None), "Lights_2": ((3.3, L / 2 + 1.0, z + 5.25), None)}
    return finish_bld(a, cols, marks, [
        "Chalet à boutiques A (planche 77, à gauche de la place) : rez de pierre à 2 vitrines (`Wall_Stone_Shop` + "
        "`Window_Shop`, repères `Display_1` et `Display_2` pour les étagères du lot A) et porte vitrée, 2 auvents rayés "
        "(`_Stripe`, couleur posée par le code), enseigne VIERGE au-dessus de la porte (repère `Sign`), étage de bois à "
        "balcon filant de 24 et guirlandes (`_Garland_Light`), pignon sur rue (portée 24).",
        "Règle §43 : toit dans le groupe `Roof`, repère `StoreyBase` au haut des murs de l'étage."])


# --- Chalet a boutiques B (planche 77, au centre) : 20 de large, faitage parallele, etage crepi ---------------------
def shop_chalet_B(a):
    W, L = 20.0, 16.0
    r = Rec(a, W, L)
    green = {"Timber": "PaintFir"}
    r.ring(0.0, "Plinth_8", "Plinth_4")
    r.corners("Plinth_Corner", 0.0)
    z = PLINTH
    r.edge("F", z, ["Wall_Stone_Shop", "Wall_Stone_Door", "Wall_Stone_Plain4"],
           over={0: [("Window_Shop", None)], 1: [("Door_Glazed", None)]})
    r.edge("B", z, ["Wall_Stone_Plain8", "Wall_Stone_Window", "Wall_Stone_Plain4"], over={1: win_over(shutters=False)})
    r.edge("R", z, ["Wall_Stone_Window", "Wall_Stone_Plain8"], over={0: win_over(green)})
    r.edge("L", z, ["Wall_Stone_Plain8", "Wall_Stone_Window"], over={1: win_over(green)})
    r.corners("Corner_Stone", z)
    r.p("Awning_8", -6.0, L / 2, z + 6.8, 0)
    r.p("Sign_Hanging", 7.2, L / 2, z + 5.6, 0)
    r.p("Lamp_Wall", 5.3, L / 2, z + 4.9, 0)
    z2 = z + H
    r.ring(z2 - 0.3, "Band_8", "Band_4")
    r.edge("F", z2, ["Wall_Plaster_Window", "Wall_Plaster_Door", "Wall_Plaster_Plain4"],
           over={0: win_over(green, box=True), 1: [("Door_Glazed", None)]})
    r.edge("B", z2, ["Wall_Plaster_Plain8", "Wall_Plaster_Window", "Wall_Plaster_Plain4"], over={1: win_over(shutters=False)})
    r.edge("R", z2, ["Wall_Plaster_Window", "Wall_Plaster_Plain8"], over={0: win_over(green)})
    r.edge("L", z2, ["Wall_Plaster_Plain8", "Wall_Plaster_Window"], over={1: win_over(green)})
    r.corners("Corner_Timber", z2)
    front_balconies(r, (2.0,), L, z2, W)
    r.p("Garland_8", 2.0, L / 2 + 3.75, z2 + 2.9, 0)
    top = z2 + H
    gable_roof_x(r, a, W, L, top, (8.0, 4.0, 8.0), mat="Plaster", chimney=(-5.0, -2.0))
    r.p("Steps_Stone", 2.0, L / 2, 0, 0)
    cols = V.Cols()
    cols.add("Body", (-W / 2, -L / 2, 0), (W / 2, L / 2, top))
    cols.add("Balcony", (-2, L / 2, z2 - 0.8), (6, L / 2 + 4, z2))
    cols.add("BalconyRail", (-2, L / 2 + 3.5, z2), (6, L / 2 + 4, z2 + 3.5))
    steps_cols(cols, 2.0, L)
    marks = {"Door_1": ((2, L / 2 + 3.4, 0), (0, 1, 0)), "StoreyBase": ((0, 0, top), (0, 1, 0)),
             "Sign": ((7.31, L / 2 + 1.8, z + 6.6), (1, 0, 0)), "Sign_B": ((7.09, L / 2 + 1.8, z + 6.6), (-1, 0, 0)),
             "Display_1": ((-6, L / 2 - 0.8, z + 1.85), (0, 1, 0)), "Balcony": ((2, L / 2 + 2, z2), (0, 1, 0)),
             "Smoke_1": ((-5.0, -2.0, top + 8.4), (0, 0, 1)), "Lights_1": ((5.3, L / 2 + 1.0, z + 5.25), None)}
    return finish_bld(a, cols, marks, [
        "Chalet à boutiques B (planche 77, au centre) : 20 × 16, rez de pierre à vitrine, porte vitrée et auvent rayé, "
        "enseigne potence VIERGE à 2 faces (repères `Sign`, `Sign_B`), étage crépi à colombages et volets vert sapin "
        "(`PaintFir`), balcon de 8 à guirlande, faîtage parallèle à la façade (portée 16, pignons crépis).",
        "Règle §43 : toit dans le groupe `Roof`, repère `StoreyBase` au haut des murs de l'étage."])


# --- Maisonnette de pierre a porche (planche 81_v2, maison en pierre) ------------------------------------------------
def house_D(a):
    W, L = 16.0, 16.0
    r = Rec(a, W, L)
    red = {"Timber": "Oxblood"}
    r.ring(0.0, "Plinth_8", "Plinth_4")
    r.corners("Plinth_Corner", 0.0)
    z = PLINTH
    r.edge("F", z, ["Wall_Stone_Window", "Wall_Stone_Door"], over={0: win_over(red, box=True), 1: [("Door_Plank", None)]})
    r.edge("B", z, ["Wall_Stone_Window", "Wall_Stone_Plain8"], over={0: win_over(red)})
    r.edge("R", z, ["Wall_Stone_Window", "Wall_Stone_Window"], over={0: win_over(red), 1: win_over(red)})
    r.edge("L", z, ["Wall_Stone_Plain8", "Wall_Stone_Window"], over={1: win_over(red)})
    r.corners("Corner_Stone", z)
    top = z + H
    gable_roof_y(r, a, W, L, top, chimney=(-3.5, -3.0))
    zl = 8.0 - KV["LEANTO_POST_Z"]
    r.p("Roof_LeanTo_8", 4.0, L / 2, zl, 0)
    for x in (4.0 - 3.6, 4.0 + 3.6):
        r.p("Post_Timber", x, L / 2 + 6.0, 0, 0)
    r.p("Steps_Stone", 4.0, L / 2, 0, 0)
    r.p("Lamp_Wall", 0.7, L / 2, z + 4.9, 0)
    r.p("Woodpile_4", -W / 2 - 1.1, -2.0, 0, 90)
    cols = V.Cols()
    cols.add("Body", (-W / 2, -L / 2, 0), (W / 2, L / 2, top))
    for x in (4.0 - 3.6, 4.0 + 3.6):
        cols.add(f"Post_{'W' if x < 4 else 'E'}", (x - 0.6, L / 2 + 5.4, 0), (x + 0.6, L / 2 + 6.6, 8.0))
    steps_cols(cols, 4.0, L)
    cols.add("Woodpile", (-W / 2 - 2.1, -4.2, 0), (-W / 2 - 0.1, 0.2, 1.8))
    marks = {"Door_1": ((4, L / 2 + 3.4, 0), (0, 1, 0)), "StoreyBase": ((0, 0, top), (0, 1, 0)),
             "Smoke_1": ((-3.5, -3.0, top + 8.4), (0, 0, 1)), "Lights_1": ((0.7, L / 2 + 1.0, z + 5.25), None)}
    return finish_bld(a, cols, marks, [
        "Maisonnette de pierre (planche 81_v2, maison en pierre) : 16 × 16, murs de pierre, pignon de bois sur rue "
        "(portée 16), volets sang-de-bœuf (`Oxblood`), jardinière, porche en appentis sur 2 poteaux au-dessus de la porte "
        "décentrée, bûches sur le côté gauche, cheminée de pierre.",
        "Règle §43 : toit (pas l'appentis du porche, plus bas que le haut des murs) dans le groupe `Roof` ; repère "
        "`StoreyBase`. Aucun module d'étage du kit n° 1 ne fait 16 de large (`Storey_W20`, `_W24`)."])


# --- Maison crepie a faitage parallele (planche 81_v2, colombages) ----------------------------------------------------
def house_E(a):
    W, L = 24.0, 16.0
    r = Rec(a, W, L)
    green = {"Timber": "PaintFir"}
    r.ring(0.0, "Plinth_8", "Plinth_4")
    r.corners("Plinth_Corner", 0.0)
    z = PLINTH
    r.edge("F", z, ["Wall_Plaster_Window", "Wall_Plaster_Door", "Wall_Plaster_Window"],
           over={0: win_over(green, box=True), 1: [("Door_Plank", None)], 2: win_over(green, box=True)})
    r.edge("B", z, ["Wall_Plaster_Plain8", "Wall_Plaster_Window", "Wall_Plaster_Plain8"], over={1: win_over(shutters=False)})
    r.edge("R", z, ["Wall_Plaster_Window", "Wall_Plaster_Plain8"], over={0: win_over(green)})
    r.edge("L", z, ["Wall_Plaster_Plain8", "Wall_Plaster_Window"], over={1: win_over(green)})
    r.corners("Corner_Stone", z)
    top = z + H
    gable_roof_x(r, a, W, L, top, (8.0, 8.0, 8.0), mat="Plaster", chimney=(6.0, -2.0))
    r.p("Steps_Stone", 0, L / 2, 0, 0)
    r.p("Lamp_Wall", 3.3, L / 2, z + 4.9, 0)
    yf = L / 2 + 7.0
    cols = V.Cols()
    cols.add("Body", (-W / 2, -L / 2, 0), (W / 2, L / 2, top))
    steps_cols(cols, 0.0, L)
    marks = {"Door_1": ((0, L / 2 + 3.4, 0), (0, 1, 0)), "StoreyBase": ((0, 0, top), (0, 1, 0)),
             "Garden": ((0, yf, 0), (0, 1, 0)), "Smoke_1": ((6.0, -2.0, top + 8.4), (0, 0, 1)),
             "Lights_1": ((3.3, L / 2 + 1.0, z + 5.25), None)}
    return finish_bld(a, cols, marks, [
        "Maison crépie (planche 81_v2, maison à colombages) : 24 × 16 de plain-pied, crépi à colombages, angles de pierre, "
        "faîtage parallèle à la rue (portée 16, pignons crépis), volets vert sapin et jardinières. Jardinet de la planche : "
        "`Fence_Picket_8` à −6 et +6 et `Fence_Gate_4` au milieu, posés à part au repère `Garden` (7 studs devant la façade) "
        "pour garder la maison sous le budget.",
        "Règle §43 : toit dans le groupe `Roof` ; repère `StoreyBase` (un `MET_KitV_Storey_W24` s'y pose)."])


# =========================================================================================================
SPECS = []
ROLE = {}
BUILDINGS = [("TownHall", town_hall, 10000, "mairie (planche 80)"),
             ("ShopChalet_A", shop_chalet_A, 10000, "chalet à boutiques A, 24 × 16 (planche 77)"),
             ("ShopChalet_B", shop_chalet_B, 10000, "chalet à boutiques B, 20 × 16 (planche 77)"),
             ("House_D", house_D, 6000, "maisonnette de pierre à porche (planche 81_v2)"),
             ("House_E", house_E, 7000, "maison crépie à jardinet (planche 81_v2)")]
for short, fn, budget, role in NEW:
    def mk(short=short):
        def builder(a):
            f, kw = KV["PIECES"][short]
            info = f(a, **kw) or {}
            if info.get("cols") is None:
                info["cols"] = V.Cols()
            KV["center_box"](a)
            return info
        return builder
    SPECS.append(dict(name=PFX + short, builder=mk(), folder="KitTown", budget=budget, file=short.lower(), short=short))
    ROLE[short] = role
for short, fn, budget, role in BUILDINGS:
    SPECS.append(dict(name=PFX + short, builder=fn, folder="KitTown", budget=budget, file=short.lower(), short=short))
    ROLE[short] = role
BLD_NAMES = {PFX + b[0] for b in BUILDINGS}


# =========================================================================================================
def compose(sc, built, out):
    by = {b["spec"]["short"]: b["objs"] for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    coll = bpy.data.collections.new("Compose")
    sc.collection.children.link(coll)
    kit = {}
    for rel in ("kit_street/path_paved_8", "kit_street/path_straight_8", "kit_street/lamp_classic", "kit_street/lamp_double",
                "kit_street/planter_long", "kit_street/bench_cast", "kit_street/bin_wood", "kit_street/mailbox_a"):
        p = f"assets/models/{rel}.fbx"
        if os.path.exists(os.path.join(root, p)):
            kit[rel.split("/")[1]] = S.import_fbx_piece(root, p, coll)
            for o in kit[rel.split("/")[1]]:
                o.hide_render = True
    copies = []

    def put(src, x, y, z=0.0, rz=0.0):
        objs = by.get(src) or kit.get(src) or []
        copies.extend(S.place_copy(objs, coll, (x, y, z), rz))

    put("TownHall", 0, -22)
    for i, x in enumerate((-12, -4, 4, 12)):
        for j, y in enumerate((-4, 4, 12, 20)):
            put("path_paved_8" if (i + j) % 2 else "path_straight_8", x, y)
    put("ShopChalet_A", -32, 4, rz=-90)
    put("ShopChalet_B", 30, 2, rz=90)
    put("House_D", -30, 34, rz=-90)
    put("House_E", 32, 34, rz=90)
    for x, y in ((-15, -6), (15, -6)):
        put("lamp_double", x, y)
    for x, y in ((-15, 22), (15, 22)):
        put("lamp_classic", x, y)
    put("planter_long", -9, -9.5)
    put("planter_long", 9, -9.5)
    put("bench_cast", -17.5, 8, rz=-90)
    put("bench_cast", 17.5, 8, rz=90)
    put("bin_wood", -17.5, 13)
    put("mailbox_a", -18, 30, rz=-90)
    for x, y in ((-3, 2), (4, 8), (-8, 16), (10, -2)):
        copies.extend(V.person(coll, x, y))
    S.render_view(sc, (-44, -34, 0), (44, 50, 36), out, res=(2000, 1200), samples=48, direction=(0.12, 1.3, 0.55), lens=35,
                  zoom=1.3)
    for c in copies:
        bpy.data.objects.remove(c)
    for objs in kit.values():
        for o in objs:
            bpy.data.objects.remove(o)


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
        for o in b["objs"]:
            if o.name.endswith("_Light"):
                o.data.materials[0] = V.simple_mat("M_Light_glow", "FFB65C", 0.3, emit=2.0)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "kg_tmp", ref, res=(560, 430), samples=24)
    W_, H_ = S.save_grid(t, 4, os.path.join(mdir, "kit_town_sheet.png"))
    print(f"SHEET kit_town_sheet.png {W_}x{H_} ({len(t)} objets)", flush=True)
    for o in ref:
        o.hide_render = True
    compose(sc, built, os.path.join(mdir, "kit_town_place.png"))
    print("SHEET kit_town_place.png 2000x1200", flush=True)
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/kit_town_sheet.png", f"assets/models/{CAT}/kit_town_place.png"]


models = V.run_pipeline(root, "model_kit_town.py", CAT, "Bâtiments du village par le kit (lot G)", SPECS, render_fn=render,
                        do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]), finish_title="bâtiments du village (lot G)",
                        category=CAT, fiche_prefix="import", finish_prefix="finish")
rec_out = {}
for name in sorted(BLD_NAMES):
    rec_out[name] = [dict(piece=("MET_KitTown_" if e["piece"] in dict((n[0], 1) for n in NEW) else "MET_KitV_") + e["piece"],
                          pos=[round(c, 3) for c in V.rb((e["x"], e["y"], e["z"]))], rotY=e["rotz"], recolor=e["recolor"],
                          group=e.get("group", "")) for e in KV["RECIPES"].get(name, [])]
with open(os.path.join(root, "assets", "models", CAT, "recipes.json"), "w", encoding="utf-8") as f:
    json.dump(rec_out, f, indent=1, ensure_ascii=False)
print("RECIPES " + ", ".join(f"{k}={len(v)}" for k, v in rec_out.items()), flush=True)
json.dump({m["name"]: dict(tris=m["rr"]["triangles"], parts=len(m["rr"]["parts"]), size=m["rr"]["size_studio"],
                           kb=m["fbx_kb"], role=ROLE[m["name"].replace(PFX, "")]) for m in models},
          open(os.path.join(root, "assets", "models", CAT, "kit_summary.json"), "w", encoding="utf-8"), indent=1, ensure_ascii=False)
print(f"KIT_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)


def sections(models):
    rows = ["| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |", "|---|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        short = m["name"].replace(PFX, "")
        rows.append(f"| `{m['name']}` | {ROLE[short]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / {m['budget']} | "
                    f"{len(m['rr']['parts'])} | `{m['fbx']}` |")
    tp = [m["rr"]["triangles"] for m in models]
    rows += ["", f"**{len(models)} objets** (7 pièces nouvelles, 5 bâtiments) : {sum(tp)} triangles en tout. La taille Studio "
             "inclut les 2 micro-tétraèdres `_Anchor` (boîte symétrique autour du pivot)."]
    pose = ["- Bâtiments : pivot au centre de l'emprise des murs, au sol ; façade vers −Z Roblox ; socle de 1,5 (seuil des "
            "portes), étages de 10 (grille du kit n° 1, Art Bible §35.1). Perrons, marches, balcons, porches, drapeaux et "
            "jardinets débordent devant la façade (voir la taille Studio).",
            "- **Règle §43** : tout ce qui dépasse le haut des murs (pignons, pans, neige, cheminées, horloge, clocheton) est "
            "dans le groupe `Roof` (`<Modèle>_Roof_<Clé>`, `RoofHands`, `RoofBell`) ; repère `StoreyBase` au milieu du haut "
            "des murs (dernier étage), LookVector = façade.",
            "- **Pièces nouvelles** (mêmes conventions que le kit n° 1, utilisables seules) : `Door_Double` et `Wall_Stone_Shop` "
            "au CFrame d'un mur ; `Clock_Face` et `Flag_Wall` dans le plan du mur (pivot en bas) ; `Belfry` posé à cheval "
            "sur un faîtage (socle de 4 enfoncé dans le toit) ; `Perron_8` comme `Steps_Stone` (pivot dans le plan du mur) ; "
            "`Notice_Board` au sol.",
            "- **Animations par le code** : aiguilles `Hands` autour du repère `Clock`, cloche `Bell` autour du repère `Bell` ; "
            "lanternes et guirlandes en Neon, aucune PointLight.",
            "- **Vierge** (DEC-050) : enseignes `_Sign_WoodLight`, liège `_Sign_Cork`, drapeaux `_Sign_BannerNavy`, cadran sans "
            "chiffres ; textes et emblèmes posés par le jeu."]
    combos = ["- **Place de la mairie** (voir `kit_town_place.png`) : mairie au fond, chalets à boutiques A et B face à face, "
              "maisons D et E en retrait, dalles du lot F, lampadaires, bacs, bancs.",
              "- **Variantes sans nouveau maillage** : volets `Timber` → `PaintFir` / `Oxblood`, auvents `Stripe` (rouge, vert "
              "sapin, bleu nuit, posé par le code), enseignes et drapeaux par SurfaceGui ; le même chalet posé 2 fois partage "
              "ses maillages.",
              "- **Nouvelles recettes possibles** : chalet A en crépi (remplacer `Wall_Wood_*` par `Wall_Plaster_*`), maison D "
              "avec `Flag_Wall` (poste de la station), `Belfry` sur la gare ou l'école, `Notice_Board` à l'accueil (quêtes du "
              "jour, DEC-090).",
              "- **Assemblage par clones** (essais dans Studio) : `recipes.json` (pièces `MET_KitV_*` et `MET_KitTown_*`, positions "
              "dans le repère Roblox du pivot, rotation autour de Y, recoloration, groupe)."]
    ps5 = ["- Bâtiments fusionnés par matière : 12 à 20 MeshParts, une seule instance par clé.",
           "- Règle PS5 du village (`VILLAGE.md` §9, 2 500 à 5 500 triangles) : les maisons D et E la tiennent à peu près ; "
           "mairie et chalets à 2 étages la dépassent mais restent sous le plafond de l'Art Bible §23 (10 000).",
           "- Textures : uniquement les SurfaceAppearance déjà envoyées (bois sombre, bois clair, pierre) ; aucune nouvelle image."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Pose et points d'accroche", pose),
            ("Combinaisons proposées", combos), ("Économie PS5", ps5)]


INTRO = ["Commande : agent Art permanent (DEC-088), lot G de `docs/reports/art-inventaire-planches-2026-12-09.md` ; méthode des "
         "kits (DEC-084) : bâtiments assemblés avec les pièces du kit village n° 1 et 7 pièces nouvelles.",
         "", "Planches suivies (`assets/references/objets/`) : **80** (mairie : horloge, clocheton, balcon, perron, panneau, "
         "drapeaux), **77** (chalets à boutiques de la place), **81** et **81_v2** (variantes de maisons). Nom de station, logos, "
         "chiffres de l'horloge et textes des affiches remplacés par des surfaces vierges (DEC-050).",
         "", "Planches de contrôle : `assets/models/kit_town/kit_town_sheet.png` (pièces et bâtiments étiquetés, avatar de 5 "
         "studs) et `kit_town_place.png` (place de la mairie composée avec le kit de la rue, lot F ; rendu seulement)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Aucun palier 1 « blocs » (DEC-077) pour ces bâtiments : ils ne sont pas encore reliés à un niveau du jeu ; à faire "
          "si le créateur les rend constructibles (les pièces `Look1` du kit n° 1 suffisent).",
          "Mairie : la planche montre un balcon plus large et des fenêtres groupées par 3 ; ici balcon de 8 et fenêtres du kit "
          "(grille de 8). Clocheton et horloge simplifiés (cadran sans chiffres, cloche lisse).",
          "Chalets de la planche 77 : façades à grands pignons à fermes apparentes ; ici pignons du kit n° 1 (fenêtre de pignon, "
          "potelets), sans ferme décorative.",
          "La maisonnette D (16 de large) ne reçoit aucun module d'étage du kit n° 1 (20 et 24 seulement).",
          "Les pièces nouvelles ne sont pas ajoutées à `model_kit_village.py` (fichier du kit n° 1 inchangé) : elles vivent dans "
          "`model_kit_town.py`, qui charge les pièces du kit n° 1 sans relancer son pipeline."]
d = dict(title="Bâtiments du village par le kit (lot G)", script="model_kit_town.py", blend=f"assets/blender/{CAT}/{CAT}.blend",
         models=models, renders=([f"assets/models/{CAT}/kit_town_sheet.png", f"assets/models/{CAT}/kit_town_place.png"]
                                 if DO_RENDER else []),
         finish=f"finish_{CAT}_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-kit-town-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
