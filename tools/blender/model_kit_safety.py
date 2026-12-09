# model_kit_safety.py : KIT SECURITE ET BALISAGE, complements (planche 158b) : seulement ce qui manquait.
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main, rien telecharge.
# Usage : blender --background --factory-startup --python tools/blender/model_kit_safety.py -- <racine> [--no-render]
# Produit : assets/blender/kit_safety/kit_safety.blend, assets/models/kit_safety/<objet>.fbx (+ _parts.json),
#   planche assets/models/kit_safety/kit_safety_sheet.png, tools/blender/finish_kit_safety_studio.luau,
#   docs/reports/import-kit-safety-<date>.md
#
# Deja au projet (NON refait) : filets et matelas (planche 22, lift/pylon_pad, kit_slope), barriere de file d'attente
# (lift/queue_barrier, queue_gate), jalon de piste `MET_Sign_Marker_A` (signage/piste_marker).
# Fait ici : traineau de secours (akja), borne SOS a panneau vierge, jalon danger jaune et noir.
# Jalon jaune et noir : `MET_Sign_Marker_A` ne peut PAS l'obtenir par recoloration (une seule piece `_Accent` coloree par le
# code et une seule bague blanche : on obtient un jalon jaune a bague blanche, pas des bandes alternees) -> variante dediee.
# Emblemes : JAMAIS de croix rouge sur fond blanc (embleme protege) : croix BLANCHE sur la coque ORANGE du traineau.
# Aucun texte modelise : « SOS » et le pictogramme de telephone sont poses par le jeu (SurfaceGui) sur le panneau vierge
# `_Sign_Red` de la borne. Aucun logo (DEC-050).
import bpy, sys, os, math
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import kit_lot_common as L

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "kit_safety"
PFX = "MET_KitSafety_"


# =========================================================================================================
# 1. Traineau de secours (akja) : coque orange a etrave relevee, main courante d'acier, sangles, brancards
def u_profile(w, h, zr, n=7):
    pts = []
    for k in range(n):
        th = math.pi + math.pi * k / (n - 1)
        c, s = math.cos(th), math.sin(th)
        pts.append((w * math.copysign(abs(c) ** 0.55, c), zr - h * abs(s) ** 0.55))
    return pts


def b_sled(a):
    secs = [(-4.6, 1.38, 1.15, 1.25), (-3.6, 1.48, 1.25, 1.25), (0.0, 1.48, 1.25, 1.25), (2.4, 1.42, 1.12, 1.3),
            (3.5, 1.22, 0.82, 1.45), (4.2, 0.92, 0.45, 1.68), (4.6, 0.6, 0.14, 1.9)]
    th = 0.12
    O = [[(x, y, z) for x, z in u_profile(w, h, zr)] for (y, w, h, zr) in secs]
    I = [[(x, y, z) for x, z in u_profile(max(w - th, 0.1), max(h - th, 0.04), zr)] for (y, w, h, zr) in secs]
    n = len(O[0])
    verts, faces = [], []
    def idx(ring_list, i, k):
        return (0 if ring_list is O else len(O) * n) + i * n + k
    verts = [p for r in O for p in r] + [p for r in I for p in r]
    for i in range(len(secs) - 1):
        for k in range(n - 1):
            faces.append((idx(O, i, k), idx(O, i + 1, k), idx(O, i + 1, k + 1), idx(O, i, k + 1)))
            faces.append((idx(I, i, k + 1), idx(I, i + 1, k + 1), idx(I, i + 1, k), idx(I, i, k)))
        for k in (0, n - 1):                                                                    # bords (liston)
            faces.append((idx(O, i, k), idx(I, i, k), idx(I, i + 1, k), idx(O, i + 1, k)))
    for i in (0, len(secs) - 1):                                                                # tableau et etrave
        for k in range(n - 1):
            faces.append((idx(O, i, k), idx(O, i, k + 1), idx(I, i, k + 1), idx(I, i, k)))
    a.faces("Orange", verts, faces)
    # main courante d'acier tout autour, sur des supports
    rail = [(O[i][0][0] - 0.14, O[i][0][1], O[i][0][2] + 0.22) for i in range(len(secs))]
    rail_r = [(-x, y, z) for x, y, z in rail]
    for p0, p1 in list(zip(rail, rail[1:])) + list(zip(rail_r, rail_r[1:])) + [(rail[-1], rail_r[-1]), (rail[0], rail_r[0])]:
        a.beam("Steel", p0, p1, 0.09, 0.09)
    for i in (1, 2, 3):
        for s in (-1, 1):
            x, y, z = rail[i]
            a.beam("Steel", (s * x, y, z), (s * (x + 0.14), y, z - 0.25), 0.07, 0.07)
    # sangles (3 de travers) et boucles
    for y in (-2.6, -0.6, 1.5):
        a.bx("Rubber", (-1.4, y - 0.2, 1.24), (1.4, y + 0.2, 1.3))
        a.bx("Steel", (0.25, y - 0.14, 1.3), (0.55, y + 0.14, 1.36))
    # croix BLANCHE sur la coque orange, aux deux flancs avant (jamais de croix rouge sur fond blanc)
    for s in (-1, 1):
        xw = s * 1.395
        c = Vector((xw, 2.2, 0.82))
        n_ = Vector((s, 0, 0.18)).normalized()
        for (dy, dz, wy, hz) in ((0.0, 0.0, 0.62, 0.2), (0.0, 0.0, 0.2, 0.62)):
            a.box("White", (0.03, wy, hz), tuple(c + n_ * 0.035), rot=(0, s * R(-8), 0))
    # brancards : deux barres de traction a l'avant, poignees en T, et corde lovee
    for s in (-1, 1):
        a.beam("Steel", (s * 0.75, 4.1, 1.75), (s * 1.0, 7.4, 2.9), 0.12, 0.12)
        a.beam("Steel", (s * 1.0 - 0.3, 7.4, 2.9), (s * 1.0 + 0.3, 7.4, 2.9), 0.14, 0.14)
        a.beam("Rubber", (s * 1.0 - 0.25, 7.42, 2.9), (s * 1.0 + 0.25, 7.42, 2.9), 0.2, 0.2)
    a.beam("Steel", (-0.82, 5.6, 2.25), (0.82, 5.6, 2.25), 0.08, 0.08)
    for k in range(10):                                                                         # corde
        t0, t1 = R(36 * k), R(36 * (k + 1))
        a.beam("Rubber", (0.45 * math.cos(t0) - 0.2, -3.9 + 0.45 * math.sin(t0), 1.3),
               (0.45 * math.cos(t1) - 0.2, -3.9 + 0.45 * math.sin(t1), 1.3), 0.06, 0.06)
    S.center_box(a)
    cols = V.Cols()
    cols.add("Hull", (-1.6, -4.7, 0), (1.6, 4.7, 1.6))
    return dict(cols=cols, markers={"Patient": ((0, -0.5, 1.0), (0, 1, 0)), "Pull": ((0, 7.6, 0), (0, -1, 0))},
                groups_doc=[
        "Traîneau de secours (akja) des pisteurs : coque **orange** à étrave relevée (coque fermée : extérieur, intérieur, "
        "liston), main courante `Steel` tout autour sur supports, **3 sangles** sombres à boucles, 2 brancards de traction "
        "à poignées en T, corde lovée. **Croix blanche sur fond orange** (`White`) aux deux flancs avant : jamais de croix "
        "rouge sur fond blanc (emblème protégé).",
        "Repères : `Patient` (blessé allongé, tête vers l'avant), `Pull` (place du pisteur qui tire, au bout des brancards, "
        "tourné vers le traîneau). Collision : `Hull` (coque seule, pas les brancards). Longueur 9,4 studs (2,6 m) + "
        "brancards ; s'attelle aussi derrière `MET_Vehicle_Snowmobile` (non modélisé ici)."])


# =========================================================================================================
# 2. Borne SOS : poteau de bois, abri a toit enneige, armoire rouge a porte VIERGE (texte pose par le jeu)
def b_sos(a):
    a.bx("Timber", (-0.32, -0.32, 0), (0.32, 0.32, 4.4))                                       # poteau
    for s in (-1, 1):                                                                           # jambes de force
        a.beam("Timber", (s * 0.9, 0.0, 0.0), (s * 0.25, 0.0, 1.0), 0.22, 0.22)
    a.bx("Timber", (-1.35, -0.75, 4.2), (1.35, 0.75, 4.45))                                    # tablette
    for s in (-1, 1):                                                                           # joues de l'abri
        a.bx("Timber", (s * 1.35 - 0.1, -0.75, 4.45), (s * 1.35 + 0.1, 0.95, 7.3))
    a.bx("Timber", (-1.35, -0.85, 4.45), (1.35, -0.75, 7.3))                                   # dos
    for s in (-1, 1):                                                                           # toit a 2 pans
        a.box("Timber", (1.75, 2.3, 0.14), (s * 0.78, 0.05, 7.72), rot=(0, s * R(32), 0))
        a.box("Snow", (1.7, 2.2, 0.2), (s * 0.8, 0.05, 7.87), rot=(0, s * R(32), 0), bevel=0.06, smooth=True)
    a.prism_y("Timber", [(-1.35, 7.25), (1.35, 7.25), (0.0, 8.1)], -0.85, -0.75)
    a.bx("Red", (-1.15, -0.7, 4.55), (1.15, 0.7, 7.1), bevel=0.06)                              # armoire
    a.group = "Sign"
    a.bx("Red", (-0.95, 0.7, 4.75), (0.95, 0.78, 6.9))                                         # porte vierge (SurfaceGui)
    a.group = None
    for z in (5.0, 6.6):
        a.bx("Iron", (-1.05, 0.7, z - 0.12), (-0.93, 0.82, z + 0.12))                          # charnieres
    a.bx("Iron", (0.7, 0.78, 5.6), (0.8, 0.88, 6.1))                                           # poignee
    a.bx("Snow", (-1.3, -0.7, 4.45), (-0.85, 0.7, 4.5), bevel=0.02)
    S.center_box(a)
    cols = V.Cols()
    cols.add("Post", (-0.35, -0.35, 0), (0.35, 0.35, 4.4))
    cols.add("Box", (-1.4, -0.9, 4.2), (1.4, 0.95, 8.1))
    return dict(cols=cols, markers={"Use": ((0, 2.2, 0), (0, -1, 0)), "Sign": ((0, 0.79, 5.82), (0, 1, 0))},
                groups_doc=[
        "Borne d'appel SOS : poteau de bois à jambes de force, abri à toit à deux pans **enneigé**, armoire **rouge** "
        "(`Red`). **Porte vierge** `MET_KitSafety_SOSPost_A_Sign_Red` (1,9 × 2,15 studs, face avant) : le jeu y pose "
        "« SOS » et le pictogramme de téléphone en SurfaceGui (Face = Front, texte blanc) ; **aucun texte modélisé**.",
        "Repères : `Sign` (centre de la porte, tourné vers l'avant), `Use` (place du visiteur qui appelle, tourné vers la "
        "borne). Collisions : `Post` et `Box`."])


# =========================================================================================================
# 3. Jalon danger jaune et noir (bandes alternees), legerement penche
def b_danger_pole(a):
    H, r, n = 6.2, 0.11, 12
    step = H / n
    for k in range(n):
        key = "Yellow" if k % 2 == 0 else "PisteBlack"
        a.cyl(key, r, step, (0, 0, k * step), seg=6, caps=(k == n - 1))
    a.cone("PisteBlack", r, 0.12, (0, 0, H), seg=6)
    return dict(cols=V.Cols(), groups_doc=[
        "Jalon de danger à **bandes alternées jaunes et noires** (`Yellow`, `PisteBlack`), 6,3 studs (1,75 m) : à planter "
        "par paires ou en ligne devant un obstacle, un pylône, un croisement. `MET_Sign_Marker_A` ne peut pas l'obtenir par "
        "recoloration (une seule pièce `_Accent` et une seule bague blanche). 2 MeshParts, sans collision, sans `_Anchor` "
        "(pièce répétée ; pivot au pied, centré)."])


SPECS = [
    dict(name=PFX + "RescueSled_A", builder=b_sled, folder="KitSafety", budget=1200, file="rescue_sled_a",
         short="Traîneau de secours"),
    dict(name=PFX + "SOSPost_A", builder=b_sos, folder="KitSafety", budget=800, file="sos_post_a", short="Borne SOS"),
    dict(name=PFX + "DangerPole_A", builder=b_danger_pole, folder="KitSafety", budget=200, file="danger_pole_a",
         short="Jalon jaune et noir"),
]
ROLE = {PFX + "RescueSled_A": "Traîneau de secours (akja), croix blanche sur fond orange",
        PFX + "SOSPost_A": "Borne d'appel SOS, porte vierge pour le texte du jeu",
        PFX + "DangerPole_A": "Jalon de danger à bandes jaunes et noires"}
INTRO = ["Planche 158b « Kit sécurité et balisage de piste » : **seulement ce qui manquait** au projet.",
         "**Déjà au projet, non refait** : filets et matelas de pylône (`lift/pylon_pad`, planche 22, kit des pistes), "
         "barrière de file d'attente (`lift/queue_barrier`, `queue_gate`), jalon de piste `MET_Sign_Marker_A`.",
         "**Corrections imposées** : **croix blanche sur fond orange** (jamais de croix rouge sur fond blanc, emblème protégé) ; "
         "texte « SOS » et pictogramme posés par le jeu sur un panneau vierge ; aucun logo (DEC-050).",
         "**Jalon jaune et noir** : `MET_Sign_Marker_A` ne peut pas l'obtenir par recoloration (une pièce `_Accent` et une "
         "seule bague blanche : on n'obtient qu'un jalon jaune à bague blanche) : variante dédiée, 2 MeshParts."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Texte « SOS » et pictogramme : SurfaceGui à poser par le code (Lead ou UI) sur `_Sign_Red`, Face = Front.",
          "Traîneau non attelé : pas de point d'attelage modélisé sur la motoneige ; repère `Pull` pour un pisteur à pied."]


if __name__ == "__main__":
    def render(sc, built, mdir):
        return [f"assets/models/{CAT}/" + L.render_sheet(root, sc, built, mdir, "ksaf_tmp", "kit_safety_sheet.png",
                                                         "Les 3 objets · avatar de 5 studs", cols_n=2)]
    models = V.run_pipeline(root, "model_kit_safety.py", "kit_safety", "Kit sécurité et balisage (planche 158b)", SPECS,
                            render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                            finish_title="kit sécurité et balisage", category=CAT, fiche_prefix="import",
                            finish_prefix="finish")
    d = dict(title="Kit sécurité et balisage (planche 158b)", script="model_kit_safety.py",
             blend=f"assets/blender/{CAT}/kit_safety.blend", models=models,
             renders=[f"assets/models/{CAT}/kit_safety_sheet.png"] if DO_RENDER else [],
             finish="finish_kit_safety_studio.luau", intro=INTRO,
             sections=[("Synthèse (mesurée sur les FBX relus)", L.summary_rows(models, ROLE))], limits=LIMITS)
    V.write_fiche(os.path.join(root, "docs", "reports", f"import-kit-safety-{V.TODAY}.md"), d)
    print(f"SAFETY_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
