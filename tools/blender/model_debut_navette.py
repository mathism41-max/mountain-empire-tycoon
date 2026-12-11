# model_debut_navette.py : navette du nouveau debut (planche 224, 3 tailles qui grandissent avec l'arche), quai et bout de
# voie a cremaillere (plan precis du Lead, `docs/design/NOUVEAU_DEBUT_PLAN_PRECIS.md` §2 et §5.2 ; type `ShuttleSize`).
# Proprietaire : art-blender-artist.
# REUTILISATION (DEC-084) : les caisses viennent des modeles existants, repeints dans la livree 224 (creme et rouge, filet
# dore, montagnes dorees ; aucun texte, aucune marque, DEC-050) :
#   - Minibus   <- `MET_Tree_Minibus` (build_minibus de model_tree_lot1.py, variante galerie a bagages et skis) ;
#   - Coach     <- `MET_Tree_Coach` (build_coach de model_tree_lot1.py) + porte-skis lateraux ;
#   - RackTrain <- `MET_Village_Train_Loco` (build_loco de model_village_train.py, meme ecartement 4 studs) + creme en haut,
#                  pignon de cremaillere, montagnes dorees.
# Nouveaux : quai `MET_Place_ShuttleQuay_A` (40 x 6 m), troncon de voie a cremaillere `MET_Place_RackTrack_7` (7 m, a
# repeter 10 fois de x = -10 a 60 m) et heurtoir `MET_Place_RackTrack_End`.
# Usage : blender --background --factory-startup --python tools/blender/model_debut_navette.py -- <racine> [--no-render]
# Repere : studs ; origine au sol au centre ; avant des vehicules = +Y Blender = -Z Roblox (LookVector) ; quai : bord de la
# voie vers +Y Blender (-Z Roblox, z = -120 m), arriere vers l'arche (+Z Roblox) ; +X Blender = +X Roblox.
import bpy, sys, os, math
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import debut_common as D
import model_tree_lot1 as T          # protege par MAIN : seuls les outils sont charges

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv

# outils du petit train (le script n'est pas protege : on n'execute que la partie qui precede les rendus)
_src = open(os.path.join(HERE, "model_village_train.py"), encoding="utf-8").read()
TR = {"__file__": os.path.join(HERE, "model_village_train.py"), "__name__": "village_train_tools"}
exec(compile(_src[:_src.index("def build_car(")], "model_village_train.py", "exec"), TR)


class Remap:
    """Enveloppe d'un VAsset qui remplace des cles de palette (repeinture d'un modele existant sans toucher son script)."""
    KEYED = {"bx", "box", "cyl", "cone", "hull", "beam", "ico", "uvsphere", "faces", "prism_x", "prism_y", "bm", "tag"}

    def __init__(self, a, mapping):
        object.__setattr__(self, "_a", a)
        object.__setattr__(self, "_m", mapping)

    def __getattr__(self, name):
        attr = getattr(self._a, name)
        if name in Remap.KEYED and callable(attr):
            def f(key, *args, **kw):
                return attr(self._m.get(key, key), *args, **kw)
            return f
        return attr

    def __setattr__(self, name, value):
        setattr(self._a, name, value)


def peaks(a, s, xf, y0, y1, zb, n, h, out=-0.06, t=0.08):
    """Montagnes dorees de la livree 224 : n triangles sur le flanc s, posees sur le filet (zb)."""
    w = (y1 - y0) / n
    for i in range(n):
        hh = h * (0.75 + 0.25 * ((i * 7) % 3) / 2)
        T.side_poly(a, "Yellow", s, xf, [(y0 + i * w - 0.15 * w, zb), (y0 + (i + 1) * w + 0.15 * w, zb),
                                         (y0 + (i + 0.5) * w, zb + hh)], t=t, out=out)
        T.side_poly(a, "Cream", s, xf, [(y0 + (i + 0.5) * w - 0.22 * w, zb + hh * 0.62),
                                        (y0 + (i + 0.5) * w + 0.22 * w, zb + hh * 0.62), (y0 + (i + 0.5) * w, zb + hh)],
                    t=t, out=out - 0.04)


def red_lower(a, s, W, y0, y1, z0, zb, z1, holes):
    """Bas de caisse rouge : jupe entre les passages de roue (z0..zb), puis bande pleine (zb..z1)."""
    for (u0, u1) in T.spans_between(y0, y1, holes):
        T.side_box(a, "Red", s, W, u0, u1, z0 + 0.05, zb, t=0.12, out=0.0)
    T.side_box(a, "Red", s, W, y0, y1, zb, z1, t=0.12, out=0.0)


# ================================================================================================ 1. minibus
def build_minibus(a):
    info = T.build_minibus(Remap(a, {"White": "Cream", "PisteGreen": "Yellow", "CarBlue": "Red"}), roof="rack")
    W, r = 3.6, 1.2
    holes = [(y - r - 0.45, y + r + 0.45) for y in (6.3, -5.6)]
    for s in (-1, 1):
        red_lower(a, s, W, -9.0, 7.0, 0.7, 2.75, 3.9, holes)
        if s < 0:
            peaks(a, s, W, -8.4, 3.6, 4.45, 4, 0.85)
        else:
            peaks(a, s, W, -8.4, 0.0, 4.45, 3, 0.85)
    a.bx("Red", (-3.4, 9.2, 1.5), (3.4, 9.3, 2.25))                                          # bas de face rouge
    info["groups_doc"] = ["Caisse de `MET_Tree_Minibus` (galerie, bagages, skis) **repeinte** : crème (`_Cream`), bas "
                          "rouge (`_Red`), filet et montagnes dorés (`_Yellow`)."] + info["groups_doc"]
    return info


# ================================================================================================ 2. car
def build_coach(a):
    info = T.build_coach(Remap(a, {"CarBlue": "Cream", "White": "Cream"}))
    W, r = 4.4, 1.8
    holes = [(y - r - 0.45, y + r + 0.45) for y in (14.6, -9.6, -13.2)]
    for s in (-1, 1):
        y1 = 16.8 if s > 0 else 18.6
        red_lower(a, s, W, -19.3, y1, 0.9, 4.1, 4.5, holes)
        T.side_box(a, "Yellow", s, W, -19.3, y1, 4.5, 4.75, t=0.12, out=-0.02)                   # filet dore
        T.side_box(a, "Red", s, W, -19.3, y1, 11.0, 11.55, t=0.12, out=0.0)                      # bandeau de pavillon
        for y in (-3.3, 2.0, 7.3):                                                                # joints des soutes
            T.side_box(a, "Iron", s, W, y - 0.05, y + 0.05, 1.1, 3.9, t=0.06, out=-0.1)
        peaks(a, s, W, -18.0, 15.5 if s > 0 else 17.5, 4.75, 6, 1.2)
    # porte-skis lateraux (cote -X, sans porte) : 2 rateliers, 4 paires
    s = -1
    cols_ = ("PisteBlue", "Red", "Yellow", "PisteBlue")
    for k, yc in enumerate((-12.0, 4.0)):
        T.side_box(a, "Iron", s, W, yc - 2.3, yc + 2.3, 3.0, 3.25, t=0.32, out=-0.1)
        T.side_box(a, "Iron", s, W, yc - 2.3, yc + 2.3, 8.0, 8.25, t=0.32, out=-0.1)
        for j in range(4):
            y = yc - 1.65 + j * 1.1
            for dy in (-0.17, 0.17):
                a.bx(cols_[(j + k) % 4], (-W - 0.5, y + dy - 0.13, 2.6), (-W - 0.38, y + dy + 0.13, 9.4))
    a.bx("Red", (-4.1, 19.6, 0.75), (4.1, 19.72, 1.9))                                         # bas de face rouge
    info["groups_doc"] = ["Caisse de `MET_Tree_Coach` **repeinte** : crème, bas et bandeau de pavillon rouges, filet et "
                          "montagnes dorés, 2 porte-skis sur le flanc gauche (−X, sans porte) comme la planche 224."] + \
        info["groups_doc"]
    return info


# ================================================================================================ 3. train a cremaillere
def build_rack_train(a):
    info = TR["build_loco"](a)
    W, half, top = TR["W"], TR["LOCO"]["half"], TR["ROOF0"]
    # creme au-dessus du filet (7,55) entre les baies : trous aux vitres, portes vitrees
    holes = [(s * 6.65 - 0.65, s * 6.65 + 0.65) for s in (-1, 1)] + [(s * 4.9 - 0.6, s * 4.9 + 0.6) for s in (-1, 1)]
    holes += [(y - 1.1, y + 1.1) for y in (-2.6, 0.0, 2.6)]
    for s in (-1, 1):
        for (u0, u1) in T.spans_between(-half + 1.05, half - 1.05, holes):
            T.side_box(a, "Cream", s, W, u0, u1, 7.55, top - 0.05, t=0.06, out=-0.005)
        for (u0, u1) in [(h0, h1) for (h0, h1) in holes]:
            T.side_box(a, "Cream", s, W, u0, u1, 7.55, 8.05, t=0.06, out=-0.005)
            T.side_box(a, "Cream", s, W, u0, u1, 10.95, top - 0.05, t=0.06, out=-0.005)
        peaks(a, s, W, -3.9, 3.9, 4.3, 3, 2.2, out=-0.02)
    # pignon de cremaillere sous le chassis (entre les bogies)
    a.cyl("Iron", 0.75, 1.0, (-0.5, 0.0, 1.05), rot=(0, R(90), 0), seg=10, smooth=False)
    a.bx("Iron", (-0.7, -1.2, 1.4), (0.7, 1.2, 2.2))
    info["markers"]["Pinion"] = ((0.0, 0.0, 0.5), None)
    info["groups_doc"] = ["Caisse de `MET_Village_Train_Loco` (pantographe, chasse-neige, 2 cabines) **repeinte** comme la "
                          "planche 224 : bas rouge, haut crème, toit gris, montagnes dorées ; pignon de crémaillère sous la "
                          "caisse. Roues sur z = 0 : poser le train à `RailTop` du troncon de voie."] + info["groups_doc"]
    return info


# ================================================================================================ 4. voie a cremaillere
GAUGE = TR["GAUGE"]
TRACK_L = 25.0              # 7 m
RAIL_TOP = 0.85


def build_track(a):
    cols, markers = V.Cols(), {}
    h = TRACK_L / 2
    a.bx("Rock", (-4.2, -h, 0), (4.2, h, 0.18))                                                          # ballast
    for s in (-1, 1):
        a.hull("Rock", [(s * 4.2, -h, 0.18), (s * 4.2, h, 0.18), (s * 5.0, -h, 0), (s * 5.0, h, 0),
                        (s * 4.2, -h, 0.0), (s * 4.2, h, 0.0)])
        a.bx("Snow", (s * 3.2 - 0.6, -h, 0.18), (s * 3.2 + 0.6, h, 0.42), bevel=0.15, smooth=True)       # neige au bord
    n = 10
    for i in range(n):
        y = -h + (i + 0.5) * TRACK_L / n
        a.bx("WoodDark", (-3.1, y - 0.45, 0.18), (3.1, y + 0.45, 0.45), grain=(1, 0, 0))                # traverses
    for s in (-1, 1):
        x = s * GAUGE / 2
        a.bx("Iron", (x - 0.3, -h, 0.45), (x + 0.3, h, 0.55))                                           # patin
        a.bx("Iron", (x - 0.09, -h, 0.55), (x + 0.09, h, 0.7))                                          # ame
        a.bx("Steel", (x - 0.17, -h, 0.7), (x + 0.17, h, RAIL_TOP))                                     # champignon
    a.bx("Iron", (-0.28, -h, 0.45), (0.28, h, 0.62))                                                    # cremaillere
    for i in range(int(TRACK_L / 1.25)):
        y = -h + (i + 0.5) * 1.25
        a.bx("Steel", (-0.22, y - 0.25, 0.62), (0.22, y + 0.25, 0.78))                                  # dents
    cols.add("Ballast", (-5.0, -h, 0), (5.0, h, 0.45))
    markers["Joint_Front"] = ((0.0, h, RAIL_TOP), (0, 1, 0))
    markers["Joint_Rear"] = ((0.0, -h, RAIL_TOP), (0, -1, 0))
    return dict(cols=cols, markers=markers, attrs={"RailTop": V.num(RAIL_TOP), "Gauge": V.num(GAUGE),
                                                   "Length": V.num(TRACK_L)},
                groups_doc=[f"Tronçon droit de **{V.fr(TRACK_L)} studs (7 m)** ; rails à **{V.fr(GAUGE)} studs** entre "
                            f"axes (écartement du petit train) ; dessus des rails à **{V.fr(RAIL_TOP)} stud** "
                            "(attribut `RailTop`) ; crémaillère centrale à dents.",
                            "10 tronçons bout à bout de x = −10 à 60 m (z = −118), tournés de 90° (axe le long de X "
                            "Roblox) ; même maillage répété (un seul envoi)."])


def build_track_end(a):
    cols, markers = V.Cols(), {}
    # heurtoir : 2 contre-fiches inclinees, poutre de choc, tampons, lanterne rouge
    for s in (-1, 1):
        x = s * GAUGE / 2
        a.beam("Iron", (x, -3.2, 0.5), (x, 0.0, 3.4), 0.4, 0.4)
        a.beam("Iron", (x, 0.2, 0.5), (x, 0.0, 3.4), 0.4, 0.4)
        a.cyl("Iron", 0.2, 0.6, (s * 3.0, 0.2, 3.3), rot=(R(-90), 0, 0), seg=6, smooth=False)
        a.cyl("Steel", 0.48, 0.15, (s * 3.0, 0.8, 3.3), rot=(R(-90), 0, 0), seg=8, smooth=False)
    a.bx("Red", (-4.2, -0.1, 2.8), (4.2, 0.3, 3.9), bevel=0.05)
    a.bx("Snow", (-4.0, -0.15, 3.9), (4.0, 0.35, 4.25), bevel=0.12, smooth=True)
    a.bx("Iron", (-0.08, -0.1, 3.9), (0.08, 0.1, 5.1))
    a.bx("Red", (-0.35, -0.2, 5.1), (0.35, 0.2, 5.8), bevel=0.06)
    markers["Lamp"] = ((0.0, 0.3, 5.45), (0, 1, 0))
    V.drift(a, (0.0, -2.0, 0.0), (2.6, 1.5, 0.6), key="Snow", sub=1)
    cols.add("Stop", (-4.2, -3.4, 0), (4.2, 0.9, 4.0))
    exp = D.center_anchor(a)
    return dict(cols=cols, markers=markers, expect=exp,
                groups_doc=["Heurtoir au bout de la voie (x = 60 m), tampons vers la voie (+Y Blender = −Z Roblox au cran "
                            "0 : à tourner face au train) ; feu rouge au repère `Lamp` (Neon fixe, pas de lumière)."])


# ================================================================================================ 5. quai
QX, QY = 50.0, 7.5          # 40 x 6 m
TRACK_Y = 3.0               # axe de la voie et de l'arret (z = -118,2 m)


def build_quay(a):
    cols, markers = V.Cols(), {}
    ys = -2.0                                                                   # bord du trottoir (z = -116,2 m)
    # trottoir pave (pierre) et bordure, chaussee damee
    a.bx("Stone", (-QX + 2.0, -QY, 0), (QX - 2.0, ys - 0.35, 0.55))
    a.bx("Concrete", (-QX + 2.0, ys - 0.35, 0), (QX - 2.0, ys, 0.6), bevel=0.05)
    a.bx("SnowShade", (-QX, ys, 0), (QX, QY, 0.06))
    for s in (-1, 1):                                                           # rampes aux deux bouts
        a.hull("Stone", [(s * (QX - 2.0), -QY, 0.55), (s * (QX - 2.0), ys, 0.55), (s * QX, -QY, 0.0), (s * QX, ys, 0.0),
                         (s * (QX - 2.0), -QY, 0.0), (s * (QX - 2.0), ys, 0.0)])
    # bornes de fer le long de la bordure (laissent passer aux sorties N1 et N4)
    for x in (-44, -36, -22, -16, 16, 22, 36, 44):
        a.cyl("Iron", 0.32, 2.6, (x, ys - 0.8, 0.55), seg=8)
        a.cyl("Snow", 0.36, 0.22, (x, ys - 0.8, 3.15), seg=8)
    # ligne d'attente au sol (bande jaune, sans texte) et congeres aux bouts
    a.bx("Yellow", (-40.0, ys - 1.9, 0.55), (40.0, ys - 1.6, 0.58))
    for c, sz in (((-QX + 5.0, -QY + 1.6, 0.5), (2.6, 1.4, 0.6)), ((QX - 5.0, -QY + 1.5, 0.5), (2.0, 1.2, 0.5)),
                  ((QX - 3.0, QY - 2.2, 0.0), (2.2, 1.6, 0.6)), ((-QX + 3.0, QY - 2.2, 0.0), (2.4, 1.6, 0.6))):
        V.drift(a, c, sz, key="Snow", sub=1)
    cols.add("Sidewalk", (-QX + 2.0, -QY, 0), (QX - 2.0, ys, 0.6))
    # reperes (plan precis : N1 part de (24 ; -114), N4 arrive en (16 ; -114) ; voie z = -118)
    markers["Stop"] = ((0.0, TRACK_Y, 0.0), (1, 0, 0))                          # axe de la voie (z = -118,2), sens +X
    markers["DropOff"] = ((10.0, ys - 2.5, 0.55), (0, -1, 0))                   # descente (x = 24 m), vers N1
    markers["PickUp"] = ((-10.0, ys - 2.5, 0.55), (0, 1, 0))                    # montee (x = 16 m), depuis N4
    markers["Exit_N1"] = ((10.0, -QY, 0.55), (0, -1, 0))
    markers["Exit_N4"] = ((-10.0, -QY, 0.55), (0, 1, 0))
    markers["Shelter"] = ((-30.0, -5.0, 0.55), (0, 1, 0))                       # abri MET_Place_ShuttleShelter_A (x = 8 m)
    for k, x in enumerate((-40.0, -20.0, 20.0, 40.0)):
        markers[f"Lamp_{k + 1}"] = ((x, -QY + 1.0, 0.55), (0, 1, 0))
    return dict(cols=cols, markers=markers, attrs={"SidewalkTop": V.num(0.6)},
                groups_doc=["Quai de **100 × 15 studs (40 × 6 m)** : trottoir pavé de 2,2 m (`_Stone`, dessus à 0,55 stud) côté "
                            "arche, bordure (`_Concrete`), chaussée damée (`_SnowShade`) côté voie ; bande d'attente jaune "
                            "(sans texte) ; 8 bornes de fer.",
                            "Repères : `Stop` (axe de la voie à z = −118,2 m, regard +X), `DropOff` (descente, x = 24 m, "
                            "vers l'allée N1), `PickUp` (montée, x = 16 m, au bout de N4), `Exit_N1`, `Exit_N4`, `Shelter` "
                            "(abri, x = 8 m), `Lamp_1` à `_4` (lampadaires `MET_KitStreet_Lamp_Alpine` existants)."])


# ------------------------------------------------------------------------------------------------ rendus
def render(sc, built, mdir):
    from mathutils import Matrix
    allobjs = [o for b in built for o in b["objs"]]
    V.apply_preview_materials(root, allobjs)
    by = {b["name"]: b["objs"] for b in built}
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    tmp = os.path.join(mdir, "navette_tmp")
    bpy.context.view_layer.update()                 # matrices du monde a jour (parents a l'echelle des metres)
    saved = {o.name: o.matrix_world.copy() for o in allobjs}

    def show(names):
        for b in built:
            for o in b["objs"]:
                o.hide_render = b["name"] not in names

    def place(name, dx, dy, dz=0.0, rz=0.0):
        m = Matrix.Translation(Vector((dx, dy, dz)) * V.U) @ Matrix.Rotation(rz, 4, "Z")   # studs -> metres
        for o in by[name]:
            o.matrix_world = m @ saved[o.name]

    def reset():
        for o in allobjs:
            o.matrix_world = saved[o.name].copy()

    # 1. les 3 tailles cote a cote comme la planche 224 (minibus a gauche de l'image = +X), avatar de 5 studs
    place("MET_Debut_Shuttle_Minibus", 22.0, 4.0)
    place("MET_Debut_Shuttle_RackTrain", -22.0, -2.0)
    persons = V.person(extra, 16.0, 13.0)
    show({"MET_Debut_Shuttle_Minibus", "MET_Debut_Shuttle_Coach", "MET_Debut_Shuttle_RackTrain"})
    p1 = V.render_views(root, sc, (-28, -20, 0), (27, 20, 15), [("trio", (-0.35, 1.0, 0.4), 40)], tmp,
                        res=(1400, 760), zoom=1.25)[0]
    ref = D.load_np(os.path.join(root, "assets", "references", "canva", "224_navette-3-tailles.jpg"))
    D.grid([[D.crop_frac(ref, 0.0, 0.25, 1.0, 0.82)], [D.load_np(p1)]], os.path.join(mdir, "navette_planche.png"), H=700)
    reset()
    for o in persons:
        o.hide_render = True
    # 2. le quai, 4 troncons de voie (copies liees, rendu seulement), train a quai, heurtoir au bout
    tr = "MET_Place_RackTrack_7"
    copies = []
    for k in range(-1, 3):
        m = Matrix.Translation(Vector((k * TRACK_L, TRACK_Y, 0.0)) * V.U) @ Matrix.Rotation(R(90), 4, "Z")
        for o in by[tr]:
            c = o.copy()
            c.parent = None
            sc.collection.objects.link(c)
            c.matrix_world = m @ saved[o.name]
            c.hide_render = False
            copies.append(c)
    place("MET_Debut_Shuttle_RackTrain", -6.0, TRACK_Y, RAIL_TOP, R(90))
    place("MET_Place_RackTrack_End", 2.5 * TRACK_L + 2.0, TRACK_Y, 0.0, R(-90))
    show({"MET_Place_ShuttleQuay_A", "MET_Debut_Shuttle_RackTrain", "MET_Place_RackTrack_End"})
    V.person(extra, 10.0, -3.5)
    V.person(extra, -10.0, -5.0)
    p2 = V.render_views(root, sc, (-52, -9, 0), (68, 9, 14), [("quai", (0.35, 1.0, 0.5), 40)], tmp,
                        res=(1400, 640), zoom=1.6)[0]
    p3 = V.render_views(root, sc, (-52, -9, 0), (68, 9, 14), [("dessus", (0.0, 0.02, 1.0), 40)], tmp,
                        res=(1400, 420), zoom=1.9)[0]
    D.grid([[D.load_np(p2)], [D.load_np(p3)]], os.path.join(mdir, "quai_sheet.png"), H=600)
    for c in copies:
        bpy.data.objects.remove(c, do_unlink=True)
    reset()
    for o in allobjs:
        o.hide_render = False
    for p in (p1, p2, p3):
        try:
            os.remove(p)
        except OSError:
            pass
    return ["assets/models/debut_place/navette_planche.png", "assets/models/debut_place/quai_sheet.png"]


# ------------------------------------------------------------------------------------------------ fiche
FICHE = dict(
    intro=["Commande : nouveau début (DEC-137), navette de la planche **224** en 3 tailles (plan précis §5.2, type "
           "`ShuttleSize` : `Minibus` dès le niveau 0, `Coach` au niveau 4, `RackTrain` au niveau 9), quai et bout de voie "
           "(plan précis §2 : quai 40 × 6 m, x de 0 à 40, z de −120 à −114 ; voie x de −10 à 60, z ≈ −118).",
           "",
           "**Réutilisation** (DEC-084) : les 3 caisses sont celles de `MET_Tree_Minibus`, `MET_Tree_Coach` et "
           "`MET_Village_Train_Loco`, **repeintes** dans la livrée 224 (crème, bas rouge, filet et montagnes dorés ; aucun "
           "texte, aucune marque, DEC-050). Les originaux restent tels quels (autres usages). Planches : "
           "`navette_planche.png` (planche 224 au-dessus, rendu dessous, avatar de 5 studs), `quai_sheet.png` (quai, voie, "
           "train à quai, heurtoir ; vue de 3/4 et de dessus ; 2 avatars aux sorties N1 et N4)."],
    sections=[
        ("Pose (plan précis, mètres × 2,5 = studs)", [
            "- `MET_Place_ShuttleQuay_A` : centre (20 ; −117), cran 0 (bord de la voie vers −Z) : remplit exactement "
            "40 × 6 m.",
            "- `MET_Place_RackTrack_7` × 10 : centres x = −6,5 ; 0,5 ; 7,5 … 56,5 m, z = −118,2 (repère `Stop` du quai), tournés de 90° (axe le long "
            "de X). La voie passe **sur la chaussée du quai** (z −116,2 à −120) : la montrer seulement à partir du niveau 9 "
            "(avec le train), sinon les bus roulent sur les rails (à trancher par le Lead).",
            "- `MET_Place_RackTrack_End` : x = 60 m, z = −118,2, tampons tournés vers −X (vers le train).",
            "- `MET_Place_ShuttleShelter_A` (lot place) : au repère `Shelter` du quai (x = 8 m), façade vers la voie.",
            "- Train : pivot à `RailTop` (0,85 stud) au-dessus du sol, axe de la voie (la caisse déborde de 0,25 m au-delà de "
            "z = −120, côté vallée) ; bus : axe `Stop` (z = −118,2), porte "
            "côté +X Blender = côté droit, vers le trottoir si le véhicule roule vers −X Roblox (à régler par le Lead)."]),
        ("Monde vivant (DEC-103)", [
            "- Arrivée toutes les 45 s (affichage) : approche en PivotTo côté client, arrêt doux, phares (`Lights_*`), "
            "fumée froide (`Exhaust`) pour les bus ; feu haut allumé et petit nuage de neige au chasse-neige pour le train.",
            "- Skieurs qui descendent aux `Door_*` puis marchent vers `DropOff` ; « réduire les mouvements » : la navette "
            "apparaît à l'arrêt sans trajet."]),
        ("Budget", [
            "- Triangles mesurés ci-dessus (FBX relus) ; aucune nouvelle texture (pierre et bois déjà envoyés, peintures en "
            "couleurs unies).",
            "- Collisions : bus `Hull` (désactivable en trajet), train aucune (animé côté client), quai `Sidewalk`, voie "
            "`Ballast`, heurtoir `Stop`."])],
    limits=["Rien n'est importé ni envoyé ; aucune capture Studio (à faire à l'import, après le « oui » du créateur).",
            "Le petit train garde la forme compacte du train du village (1 voiture motrice, 5,3 m) : la planche 224 montre "
            "une automotrice un peu plus longue ; skis latéraux non posés sur le train.",
            "Les bus ont des chaînes sur la planche 224 : non modélisées (roues simples).",
            "Occlusion ambiante non cuite ; neige en matière Snow (pas de texture)."])

SPECS = [dict(name="MET_Debut_Shuttle_Minibus", builder=build_minibus, folder="Shuttle", budget=3000, file="navette_minibus"),
         dict(name="MET_Debut_Shuttle_Coach", builder=build_coach, folder="Shuttle", budget=4000, file="navette_car"),
         dict(name="MET_Debut_Shuttle_RackTrain", builder=build_rack_train, folder="Shuttle", budget=3500,
              file="navette_train"),
         dict(name="MET_Place_ShuttleQuay_A", builder=build_quay, folder="Place", budget=1200, file="quai"),
         dict(name="MET_Place_RackTrack_7", builder=build_track, folder="Place", budget=1000, file="voie_7m"),
         dict(name="MET_Place_RackTrack_End", builder=build_track_end, folder="Place", budget=600, file="heurtoir")]

models = V.run_pipeline(root, "model_debut_navette.py", "debut_navette", "Navette du nouveau début (3 tailles), quai et voie",
                        SPECS, render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="navette du nouveau début",
                        category="debut_place", fiche_prefix="import", finish_prefix="finish")
for m in models:
    print(f"NAV_CHECK {m['name']} tris={m['rr']['triangles']} meshparts={len(m['rr']['parts'])} size={m['rr']['size_studio']} "
          f"min={m['rr']['min_studs']} max={m['rr']['max_studs']}", flush=True)
