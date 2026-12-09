# model_kit_gondola.py : CABINE DE TELECABINE MODERNE 8 places (planches 153b n° 2 et 07) : ce qui manquait au kit des
# remontees mecaniques. Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_kit_gondola.py -- <racine> [--no-render]
# Produit : assets/blender/kit_gondola/kit_gondola.blend, assets/models/kit_gondola/<objet>.fbx (+ _parts.json),
#   planche assets/models/kit_gondola/kit_gondola_sheet.png, tools/blender/finish_kit_gondola_studio.luau,
#   docs/reports/import-kit-gondola-<date>.md
#
# Verification prealable (planche 153b, demandee par le Studio Director) :
#  - POULIE DE RENVOI : deja visible. kit_chair (model_kit_chair.py, bullwheel) : poulie horizontale a rayons, a 9,7 studs,
#    repere `Bullwheel`, dans `MET_KitChair_StationBottom_A` et `_StationTop_A` (3 paliers), carter et bras d'entrainement
#    a la gare aval ; lift/ (assets_p1) : poulie de 2,8 m, carter moteur rouge (gare aval), chariot de tension (gare amont).
#  - CABINE D'OPERATEUR : deja faite. Groupe `Cabin` de `MET_KitChair_StationBottom_A` (+ `_Look2`, `_Look1`) : soubassement,
#    bardage, fenetres eclairees, toit ; lift/ : cabane du perchman vitree. Pylone, siege et perche : deja faits (kit_chair,
#    lift/). La vieille cabine verte `OldCabin_1` (vestige de l'histoire, model_kit_story.py) n'est PAS touchee.
#  - MANQUAIT : la cabine de telecabine moderne (planche 07, « a faire » dans l'inventaire). Faite ici, seule.
# Aucun logo, aucun nom, aucun numero (DEC-050) : carrosserie unie.
# Construction en studs, avant = +Y Blender (-Z Roblox) = sens de marche (le long du cable) ; portes cote +X (exterieur de
# la boucle, quai d'embarquement) ; pivot au bas de la cabine, au centre ; repere `Grip` sur le cable (comme les sieges).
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
CAT = "kit_gondola"
PFX = "MET_KitGondola_"
TRANSP = {"GlassDark": 0.35}
GRIP = 14.6          # cable au-dessus du bas de la cabine (studs), attribut GripDrop


def rrect(W, D, r, z, n=4):
    """Rectangle arrondi (demi-largeurs W en X, D en Y, rayon r), sens trigonometrique vu du dessus, 4*n points."""
    pts = []
    for cx, cy, a0 in ((W - r, D - r, 0), (-W + r, D - r, 90), (-W + r, -D + r, 180), (W - r, -D + r, 270)):
        for k in range(n):
            t = R(a0 + 90.0 * k / (n - 1))
            pts.append((cx + r * math.cos(t), cy + r * math.sin(t), z))
    return pts


def band(a, key, r0, r1, outward=True, both=False):
    """Faces entre deux anneaux de meme taille (r0 en bas, r1 en haut). both : deux nappes (sommets distincts)."""
    if both:
        a.keep_normals.add(key)      # faces doublees : pas de recalcul (les autres cles sont recalculees, coques ouvertes)
        band(a, key, r0, r1, outward=True)
        return band(a, key, r0, r1, outward=False)
    n = len(r0)
    faces = []
    for i in range(n):
        j = (i + 1) % n
        q = (i, j, n + j, n + i)
        faces.append(q if outward else tuple(reversed(q)))
    return a.faces(key, r0 + r1, faces)


def cap(a, key, ring, up=True):
    idx = list(range(len(ring)))
    return a.faces(key, ring, [tuple(idx if up else reversed(idx))])


def b_cabin(a):
    W, D = 3.6, 3.2
    # caisse basse rouge : coque (bas arrondi), rebord, paroi interieure, plancher
    o0, o1, o2 = rrect(W - 0.5, D - 0.5, 0.9, 0.0), rrect(W - 0.12, D - 0.12, 1.2, 0.9), rrect(W, D, 1.3, 3.0)
    i2, i1 = rrect(W - 0.22, D - 0.22, 1.1, 3.0), rrect(W - 0.32, D - 0.32, 1.0, 0.45)
    band(a, "Red", o0, o1)
    band(a, "Red", o1, o2)
    band(a, "Red", o2, i2, outward=True)                     # rebord (normale vers le haut)
    band(a, "Red", i2, i1, outward=True)                     # paroi interieure (normale vers l'interieur)
    cap(a, "Red", o0, up=False)
    a.bx("Rubber", (-W + 0.4, -D + 0.4, 0.4), (W - 0.4, D - 0.4, 0.5))                          # plancher
    # bandeau pare-chocs sombre
    band(a, "Rubber", rrect(W + 0.06, D + 0.06, 1.33, 2.05), rrect(W + 0.06, D + 0.06, 1.33, 2.45))
    band(a, "Rubber", rrect(W - 0.02, D - 0.02, 1.3, 2.45), rrect(W + 0.06, D + 0.06, 1.33, 2.45))
    band(a, "Rubber", rrect(W + 0.06, D + 0.06, 1.33, 2.05), rrect(W - 0.03, D - 0.03, 1.3, 2.05))
    # vitrage (les deux faces : on voit l'interieur et la vitre d'en face), legerement inscrit
    g0, g1 = rrect(W - 0.08, D - 0.08, 1.25, 3.0), rrect(W - 0.2, D - 0.2, 1.15, 7.0)
    band(a, "GlassDark", g0, g1, both=True)
    # montants : 4 angles + milieu des bouts ; portes cote +X (2 vantaux coulissants, joint central)
    corner = [(W - 0.38, D - 0.38), (-W + 0.38, D - 0.38), (-W + 0.38, -D + 0.38), (W - 0.38, -D + 0.38)]
    for (x, y) in corner:
        a.beam("Red", (x * 1.0, y * 1.0, 2.95), (x * 0.97, y * 0.97, 7.05), 0.42, 0.42)
    for s in (-1, 1):
        a.beam("Red", (0.0, s * (D - 0.03), 2.95), (0.0, s * (D - 0.16), 7.05), 0.35, 0.16)        # bouts
        a.beam("Red", (-(W - 0.03), 0.0, 2.95), (-(W - 0.16), 0.0, 7.05), 0.16, 0.35)              # dos (cote -X)
    for y in (-0.07, 0.07):                                                                         # joint de porte
        a.beam("Iron", (W + 0.01, y, 0.6), (W - 0.12, y, 7.0), 0.05, 0.06)
    for y in (-(D - 0.9), D - 0.9):                                                                 # bords des vantaux
        a.beam("Iron", (W + 0.01, y, 0.6), (W - 0.12, y, 7.0), 0.05, 0.06)
    for y in (-0.45, 0.45):                                                                         # poignees
        a.bx("Steel", (W, y - 0.05, 3.9), (W + 0.12, y + 0.05, 4.8))
    a.beam("Red", (W - 0.02, -D + 0.6, 5.2), (W - 0.12, D - 0.6, 5.2), 0.12, 0.18)                # traverse de vitre
    # toit : bombe rouge, rebord, platine et barres
    a.hull("Red", rrect(W + 0.05, D + 0.05, 1.3, 7.0) + rrect(W - 0.15, D - 0.15, 1.2, 7.45) +
           rrect(W - 0.9, D - 0.9, 0.8, 7.95), smooth=True)
    a.bx("Steel", (-0.9, -1.1, 7.85), (0.9, 1.1, 8.25), bevel=0.05)
    for s in (-1, 1):
        a.bx("Steel", (-2.2, s * 1.4 - 0.08, 7.75), (2.2, s * 1.4 + 0.08, 8.05))
    # banquettes face a face (bois) visibles par les vitres
    for s in (-1, 1):
        y0 = s * (D - 0.35)
        a.bx("Timber", (-W + 0.5, min(y0, y0 - s * 1.2), 1.55), (W - 0.5, max(y0, y0 - s * 1.2), 1.8))
        a.bx("Timber", (-W + 0.5, min(y0, y0 - s * 0.25), 1.8), (W - 0.5, max(y0, y0 - s * 0.25), 3.6))
    # suspente : de la platine, cintree vers +X (exterieur de la boucle), jusqu'a la pince au-dessus du centre
    path = [(0, 0, 8.2), (0, 0, 8.9), (1.5, 0, 9.9), (2.0, 0, 11.6), (1.6, 0, 13.0), (0.6, 0, 13.85), (0, 0, 14.0)]
    for p0, p1 in zip(path, path[1:]):
        a.beam("Iron", p0, p1, 0.36, 0.42)
    for p in path[1:-1]:
        a.uvsphere("Iron", 0.24, p, seg=6, rings=4)                                                 # coudes
    a.bx("Steel", (-0.32, -1.0, 13.9), (0.32, 1.0, 14.45), bevel=0.06)                              # pince
    for y in (-0.6, 0.6):
        a.cyl("Rubber", 0.24, 0.16, (0.32, y, GRIP - 0.05), rot=(0, R(90), 0), seg=8)              # galets
    a.beam("Steel", (0, -0.9, GRIP), (0, 0.9, GRIP), 0.12, 0.12)                                    # machoire
    # porte-skis aux deux bouts (paniers d'acier, skis rouges)
    for s in (-1, 1):
        yb = s * (D + 0.45)
        a.bx("Steel", (-1.1, min(yb, s * D), 1.0), (1.1, max(yb, s * D), 1.15))
        for x in (-1.1, 1.1):
            a.bx("Steel", (x - 0.06, min(yb, s * D), 1.15), (x + 0.06, max(yb, s * D), 2.2))
        a.bx("Steel", (-1.1, yb - 0.06, 1.9), (1.1, yb + 0.06, 2.05))
        for x in (-0.85, -0.6, 0.6, 0.85):
            a.box("Red", (0.16, 0.07, 5.0), (x, s * (D + 0.22), 3.6), rot=(s * R(-4), 0, 0))
    S.center_box(a)
    return dict(cols=V.Cols(), transp=TRANSP, attrs={"GripDrop": GRIP},
                markers={"Grip": ((0.0, 0.0, GRIP), (0, 1, 0)), "Door": ((W + 1.2, 0.0, 0.0), (-1, 0, 0)),
                         "Seat_A": ((0.0, D - 1.0, 1.8), (0, -1, 0)), "Seat_B": ((0.0, -D + 1.0, 1.8), (0, 1, 0))},
                groups_doc=[
        "Cabine de télécabine moderne **8 places** (2 banquettes de bois face à face) : caisse basse **rouge** à bas arrondi, "
        "bandeau pare-chocs sombre, **vitrage panoramique** teinté (`GlassDark`, transparence 0,35 posée par la finition, "
        "faces des deux côtés : on voit l'intérieur), montants rouges, toit bombé, **2 vantaux coulissants côté +X** "
        "(joint et bords `Iron`, poignées `Steel`), porte-skis d'acier à chaque bout avec skis rouges.",
        f"Suspente cintrée vers +X (extérieur de la boucle, loin du pylône) et **pince** à 2 galets : **repère `Grip`** sur le "
        f"câble, {V.fr(GRIP)} studs au-dessus du bas de la cabine (attribut `GripDrop`) : CFrame de la cabine = CFrame du "
        "point de câble décalé de −GripDrop en Y, comme les sièges `MET_KitChair_Seat_*`. Sens de marche = −Z Roblox.",
        "Repères `Door` (quai, devant les portes, tourné vers la cabine), `Seat_A` et `Seat_B` (assises). Aucune collision "
        "(objet mobile, comme les sièges). Aucun logo, nom ni numéro (DEC-050)."])


SPECS = [dict(name=PFX + "Cabin_A", builder=b_cabin, folder="KitGondola", budget=1500, file="gondola_cabin_a",
              short="Cabine de télécabine 8 places")]
ROLE = {PFX + "Cabin_A": "Cabine de télécabine moderne, suspente et pince"}
INTRO = ["Planche 153b « Kit remontées mécaniques » (et planche 07) : **seulement ce qui manquait**.",
         "**Vérification préalable** (scripts et FBX relus) :",
         "- **Poulie de renvoi : déjà visible.** `MET_KitChair_StationBottom_A` et `_StationTop_A` (`model_kit_chair.py`, "
         "fonction `bullwheel`, 3 paliers) : poulie horizontale à rayons à 9,7 studs (repère `Bullwheel`), carter et bras "
         "d'entraînement à la gare aval ; gares de `assets/models/lift/` : poulie de 2,8 m, carter moteur rouge, chariot de "
         "tension. Le moteur jaune isolé de la planche (n° 6) n'est donc pas refait.",
         "- **Cabine d'opérateur : déjà faite.** Groupe `Cabin` de `MET_KitChair_StationBottom_A` (+ `_Look2`, `_Look1`) ; "
         "cabane du perchman vitrée de `MET_Lift_StationBottom_A`. Pylône, siège 4 places et perche : déjà faits.",
         "- **Manquait : la cabine de télécabine moderne** (planche 07, « à faire » dans l'inventaire). Faite ici.",
         "La vieille cabine verte `MET_Story_OldCabin_1` (vestige de l'histoire) n'est pas touchée."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          f"**Gare de télécabine non faite** (planche 08, prévue après l'alpha) : avec un câble à {V.fr(GRIP)} studs au-dessus "
          "du bas de la cabine, les gares du télésiège (câble à 9,7 studs) ne conviennent pas ; une ligne de télécabine "
          "demande sa propre gare (câble ≈ 15 studs, quai au niveau du plancher). Les pylônes du télésiège (câble à 20 "
          "studs) peuvent porter la cabine : bas de cabine à ≈ 5,4 studs du sol au pylône.",
          "Pas de variantes palier 1 et 2 (planches 67b et 112) : à faire avec la gare, si la télécabine entre dans le jeu.",
          "Vitrage en faces simples doublées (pas d'épaisseur) ; à contrôler en qualité basse avec la transparence 0,35."]


if __name__ == "__main__":
    def render(sc, built, mdir):
        return [f"assets/models/{CAT}/" + L.render_sheet(root, sc, built, mdir, "kgon_tmp", "kit_gondola_sheet.png",
                                                         "Cabine et avatar de 5 studs", cols_n=2,
                                                         extra_alpha={"GlassDark": 0.45}, line_dir=(-0.5, 1.0, 0.3))]
    models = V.run_pipeline(root, "model_kit_gondola.py", "kit_gondola", "Cabine de télécabine (planche 153b)", SPECS,
                            render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                            finish_title="cabine de télécabine", category=CAT, fiche_prefix="import",
                            finish_prefix="finish")
    d = dict(title="Cabine de télécabine (planche 153b)", script="model_kit_gondola.py",
             blend=f"assets/blender/{CAT}/kit_gondola.blend", models=models,
             renders=[f"assets/models/{CAT}/kit_gondola_sheet.png"] if DO_RENDER else [],
             finish="finish_kit_gondola_studio.luau", intro=INTRO,
             sections=[("Synthèse (mesurée sur les FBX relus)", L.summary_rows(models, ROLE))], limits=LIMITS)
    V.write_fiche(os.path.join(root, "docs", "reports", f"import-kit-gondola-{V.TODAY}.md"), d)
    print(f"GONDOLA_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
