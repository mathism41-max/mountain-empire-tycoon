# model_sled_dogs.py : CHIENS DE TRAINEAU DU REFUGE DE LA FORET (reperes Dog_1 a Dog_8 du chenil, DEC-092, Art Bible §51).
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main, rien telecharge.
# Usage : blender --background --factory-startup --python tools/blender/model_sled_dogs.py -- <racine> [--no-render]
# Produit : assets/blender/animals/sled_dogs.blend, assets/models/animals/<pose>.fbx (+ _parts.json),
#   planches sled_dogs_sheet.png (3 poses + avatar de 5 studs), sled_dogs_robes.png (4 robes, gros plan) et
#   sled_dogs_chenil.png (8 chiens poses aux reperes du chenil), tools/blender/finish_sled_dogs_studio.luau,
#   docs/reports/import-sled-dogs-<date>.md
#
# Un chien nordique stylise (facon husky, aucune race ni marque copiee), 3 poses statiques : couche (sphinx, tete
# levee), assis, debout (harnais rouge facultatif, groupe `Harness`, pour l'attelage). Corps fondu (metaball) puis reduit
# (Decimate symetrique) : voir tools/blender/dog_kit.py. Robe = 2 MeshParts recolorables (DogCoat, DogLight).
import bpy, sys, os, math, json
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import chalet_kit as C
import dog_kit as D
import tex_tools as T
from dog_kit import COAT, LIGHT

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "animals"

KEYS = {
    "DogCoat": ("5A6068", "Fabric", 0.95, 0.0, False, "robe du chien (dos, tete, queue) : gris husky ; autres robes par le code"),
    "DogLight": ("EEE9E0", "Fabric", 0.95, 0.0, False, "masque, ventre, pattes, interieur des oreilles : creme"),
    "DogNose": ("1E1B1A", "SmoothPlastic", 0.30, 0.0, False, "truffe et yeux"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "anneau de trait du harnais (reprise des lots A a K)"),
}
S.register_keys(KEYS)
T.add_uv_hook(D.normals_hook(U))

# Robes proposees (couleur de DogCoat posee par le code ; DogLight reste creme sauf « Blanc »)
ROBES = [("Gris loup", "5A6068", "EEE9E0"), ("Noir et blanc", "2E3136", "EEE9E0"), ("Cuivre", "8A5333", "F1E6D6"),
         ("Sable", "8C7A63", "EFE7DA")]


# =========================================================================================================
# Regles de robe (centre de face p, normale n ; chien tourne vers +Y)
def r_torso(p, n):
    return LIGHT if n.z < -0.35 else COAT


def r_chest(p, n):
    return LIGHT if (n.z < -0.05 or n.y > 0.5) else COAT


def r_neck(p, n):
    return LIGHT if (n.y > 0.2 and n.z < 0.55) or n.z < -0.25 else COAT


def r_thigh(p, n):
    out = n.x * (1 if p.x > 0 else -1)
    return LIGHT if (out < -0.15 or n.z < -0.4) else COAT


def r_light(p, n):
    return LIGHT


def r_coat(p, n):
    return COAT


def r_tail(p, n):
    return COAT if n.z > -0.35 else LIGHT


def make_r_head(hc, pitch):
    """Crane : calotte sombre, masque clair sous la ligne des yeux et liste blanche au milieu du front."""
    Rinv = Matrix.Rotation(-pitch, 3, "X")

    def rule(p, n):
        q = Rinv @ (p - Vector(hc))
        nn = Rinv @ n
        if q.z < 0.02 or nn.z < -0.3:
            return LIGHT
        if abs(q.x) < 0.065 and nn.y > 0.35 and q.z < 0.2:
            return LIGHT
        return COAT
    return rule


def head(d, hc, pitch=0.0):
    """Tete : crane, joues, museau, machoire (repere du crane, inclinaison pitch : + = museau vers le bas)."""
    hc = Vector(hc)
    Rh = Matrix.Rotation(pitch, 3, "X")

    def H(v):
        return tuple(hc + Rh @ Vector(v))
    rh = make_r_head(hc, pitch)
    d.ell(tuple(hc), 0.30, 0.33, 0.27, rh, rot=(pitch, 0, 0))
    d.ell(H((0, 0.12, -0.09)), 0.29, 0.24, 0.21, rh, rot=(pitch, 0, 0))
    d.ell(H((0, 0.36, -0.12)), 0.145, 0.25, 0.125, r_light, rot=(pitch, 0, 0))
    d.ell(H((0, 0.30, -0.21)), 0.11, 0.19, 0.075, r_light, rot=(pitch, 0, 0))
    d.head = dict(c=tuple(hc), pitch=pitch)


# =========================================================================================================
# Poses (studs ; hauteur au garrot ~1,75 stud = 0,49 m : avatar de 5 studs = 1,40 m, chien un peu grandi pour la lecture)
def dog_standing():
    d = D.Dog("Standing")
    d.ell((0, 0.58, 1.24), 0.39, 0.46, 0.48, r_chest)
    d.ell((0, 0.02, 1.32), 0.35, 0.58, 0.36, r_torso)
    d.ell((0, -0.60, 1.33), 0.35, 0.40, 0.37, r_torso)
    d.tube([(0, 0.72, 1.48), (0, 1.02, 1.92)], [0.29, 0.24], r_neck)
    head(d, (0, 1.16, 2.08), pitch=R(4))
    for s in (-1, 1):
        d.tube([(s * 0.20, 0.62, 1.02), (s * 0.21, 0.66, 0.58), (s * 0.21, 0.68, 0.12)], [0.14, 0.10, 0.085], r_light)
        d.ell((s * 0.21, 0.74, 0.07), 0.10, 0.14, 0.07, r_light)
        d.ell((s * 0.22, -0.62, 1.06), 0.17, 0.26, 0.30, r_thigh)
        d.tube([(s * 0.22, -0.52, 0.86), (s * 0.23, -0.50, 0.66), (s * 0.22, -0.86, 0.36), (s * 0.22, -0.80, 0.10)],
               [0.13, 0.11, 0.08, 0.08], r_light)
        d.ell((s * 0.22, -0.74, 0.07), 0.10, 0.14, 0.07, r_light)
    d.tube([(0, -0.95, 1.50), (0, -1.18, 1.78), (0, -1.10, 2.04), (0, -0.88, 2.12), (0, -0.66, 2.02)],
           [0.13, 0.18, 0.19, 0.16, 0.11], r_tail)
    d.neck_plane = ((0, 0.90, 1.74), (0, 0.6, 0.8))
    d.harness = dict(bands=[((0, 0.42, 1.24), (0, 1, -0.15), 0.08), ((0, -0.22, 1.30), (0, 1, 0.1), 0.07)],
                     back=(-0.25, 0.45, 1.3), ring=(0, -0.45, 1.72))
    return d


def dog_sitting():
    d = D.Dog("Sitting")
    d.ell((0, -0.42, 0.47), 0.38, 0.42, 0.40, r_torso)
    d.ell((0, -0.16, 0.98), 0.35, 0.36, 0.52, r_torso, rot=(R(-30), 0, 0))
    d.ell((0, 0.16, 1.40), 0.39, 0.44, 0.50, r_chest, rot=(R(-20), 0, 0))
    d.tube([(0, 0.30, 1.72), (0, 0.48, 2.20)], [0.29, 0.24], r_neck)
    head(d, (0, 0.60, 2.36), pitch=R(2))
    for s in (-1, 1):
        d.ell((s * 0.25, -0.28, 0.42), 0.18, 0.40, 0.30, r_thigh)
        d.tube([(s * 0.27, -0.50, 0.18), (s * 0.30, 0.00, 0.09)], [0.09, 0.085], r_light)
        d.ell((s * 0.30, 0.06, 0.07), 0.10, 0.16, 0.07, r_light)
        d.tube([(s * 0.20, 0.30, 1.20), (s * 0.21, 0.38, 0.62), (s * 0.21, 0.42, 0.12)], [0.14, 0.10, 0.085], r_light)
        d.ell((s * 0.21, 0.48, 0.07), 0.10, 0.14, 0.07, r_light)
    d.tube([(0, -0.80, 0.30), (0.28, -0.98, 0.16), (0.62, -0.82, 0.13), (0.74, -0.42, 0.12)],
           [0.13, 0.17, 0.16, 0.11], r_tail)
    d.neck_plane = ((0, 0.40, 2.00), (0, 0.4, 0.9))
    return d


def dog_lying():
    d = D.Dog("Lying")
    d.ell((0, 0.42, 0.56), 0.41, 0.48, 0.44, r_chest)
    d.ell((0, -0.16, 0.52), 0.39, 0.58, 0.39, r_torso)
    d.ell((0, -0.74, 0.48), 0.38, 0.40, 0.39, r_torso)
    d.tube([(0, 0.62, 0.78), (0, 0.92, 1.22)], [0.29, 0.24], r_neck)
    head(d, (0, 1.04, 1.38), pitch=R(6))
    for s in (-1, 1):
        d.ell((s * 0.31, -0.62, 0.40), 0.19, 0.40, 0.29, r_thigh)
        d.tube([(s * 0.36, -0.74, 0.14), (s * 0.42, -0.22, 0.09)], [0.09, 0.085], r_light)
        d.ell((s * 0.42, -0.16, 0.07), 0.10, 0.16, 0.07, r_light)
        d.tube([(s * 0.21, 0.58, 0.34), (s * 0.22, 1.00, 0.12), (s * 0.22, 1.40, 0.09)], [0.14, 0.095, 0.085], r_light)
        d.ell((s * 0.22, 1.48, 0.07), 0.10, 0.15, 0.07, r_light)
    d.tube([(0, -1.08, 0.32), (0.30, -1.28, 0.14), (0.62, -1.08, 0.12), (0.66, -0.60, 0.12)],
           [0.13, 0.17, 0.16, 0.11], r_tail)
    d.neck_plane = ((0, 0.80, 1.04), (0, 0.6, 0.8))
    return d


POSES = {"Standing": dog_standing, "Sitting": dog_sitting, "Lying": dog_lying}
BODY_TRIS = 560


def builder(pose):
    def fn(a):
        d = POSES[pose]()
        info = D.build(a, d, res=0.05, tris=BODY_TRIS, harness=(pose == "Standing"))
        S.center_box(a)
        mn = Vector((1e9, 1e9, 1e9))
        mx = -mn
        for b in a.bms.values():
            for v in b.verts:
                for i in range(3):
                    mn[i] = min(mn[i], v.co[i])
                    mx[i] = max(mx[i], v.co[i])
        cols = V.Cols()
        cols.add("Body", (mn.x + 0.1, mn.y + 0.1, 0.0), (mx.x - 0.1, mx.y - 0.1, max(0.6, mx.z * 0.8)))
        marks = {"Head": (tuple(Vector(d.head["c"])), (0, 1, 0))}
        hidden = []
        docs = [f"Corps : {info['body_tris']} triangles (metaball réduit). `DogCoat` = robe (couleur posée par le code, voir « Robes »), "
                "`DogLight` = masque, ventre, pattes, intérieur des oreilles ; `DogNose` = truffe et yeux ; `Fabric` = collier rouge.",
                "Repère `Head` (centre du crâne, regard vers −Z) : pour un petit mouvement de tête par le code (facultatif)."]
        if pose == "Standing":
            marks["Tug"] = (tuple(Vector(d.harness["ring"]) + Vector((0, 0, 0.12))), (0, -1, 0))
            hidden = ["Harness"]
            docs.append("Groupe `Harness` (harnais rouge à anneau de laiton, **caché par défaut** par la finition) : le code "
                        "l'affiche pour les chiens attelés au traîneau ; repère `Tug` = anneau de trait (départ de la ligne).")
        return dict(cols=cols, markers=marks, hidden_groups=hidden, groups_doc=docs)
    return fn


SPECS = []
ROLE = {}
for pose, label, budget in (("Lying", "couché (sphinx, tête levée)", 900), ("Sitting", "assis", 900),
                            ("Standing", "debout (harnais facultatif)", 1100)):
    nm = f"MET_Animal_SledDog_{pose}"
    SPECS.append(dict(name=nm, builder=builder(pose), folder="Animals", budget=budget, file=f"sled_dog_{pose.lower()}",
                      short=f"{nm} : {label}"))
    ROLE[nm] = label


# =========================================================================================================
# Disposition proposee au chenil (repere Blender du Refuge, studs) : voir model_refuge_foret.b_kennel (reperes Dog_*).
# Memes valeurs que les reperes de model_refuge_foret.b_kennel : Dog_1 a Dog_4 devant les portes (vers -X ; assis a 30,5 :
# oreilles derriere la corde d'attache ; couches a 29,95 : sous la corde ; Dog_2 decale vers +Y : piquet devant la niche 2),
# Dog_5 a Dog_8 entre la ligne et les niches, tournes vers le traineau (+Y Blender = -Z Roblox).
KENNEL = [("Dog_1", (30.5, -23.3, 0.0), 90.0, "Sitting"), ("Dog_2", (29.95, -15.6, 0.0), 90.0, "Lying"),
          ("Dog_3", (30.5, -10.3, 0.0), 90.0, "Sitting"), ("Dog_4", (29.95, -3.8, 0.0), 90.0, "Lying"),
          ("Dog_5", (30.4, -19.5, 0.0), 0.0, "Standing"), ("Dog_6", (30.4, -13.0, 0.0), 0.0, "Sitting"),
          ("Dog_7", (30.4, -6.75, 0.0), 0.0, "Standing"), ("Dog_8", (30.4, 0.75, 0.0), 0.0, "Lying")]


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "sd_tmp", ref, res=(560, 430), samples=24, direction=(1.0, 1.1, 0.5), zoom=1.15)
    S.save_grid(t, 3, os.path.join(mdir, "sled_dogs_sheet.png"))
    print("SHEET sled_dogs_sheet.png", flush=True)
    for o in ref:
        o.hide_render = True
    by = {b["spec"]["name"].rsplit("_", 1)[-1]: b["objs"] for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    # robes : 4 chiens debout en gros plan (harnais visible sur le premier), vue de 3/4 avant
    tiles = []
    for i, (nm, coat, light) in enumerate(ROBES):
        objs = S.place_copy(by["Standing"], prev, (0, 0, 0), 0.0, skip=() if i == 0 else ("_Harness_",))
        for o in objs:
            k = o.name.split(".")[0].rsplit("_", 1)[-1]
            if k in (COAT, LIGHT):
                o.data = o.data.copy()
                o.data.materials[0] = V.simple_mat(f"M_{k}_{i}", coat if k == COAT else light, 0.9)
        tiles.append(C.shot(sc, (-0.8, -1.4, 0.0), (0.8, 1.9, 2.75), os.path.join(mdir, f"sd_robe_{i}.png"), res=(520, 520),
                            samples=32, direction=(0.9, 1.0, 0.35), lens=50, zoom=1.0,
                            label=f"{nm}" + (" · harnais" if i == 0 else "")))
        for o in objs:
            bpy.data.objects.remove(o)
    for pose, dirn in (("Lying", (1.0, 0.9, 0.45)), ("Sitting", (-1.0, 0.9, 0.3))):
        objs = S.place_copy(by[pose], prev, (0, 0, 0), 0.0)
        tiles.append(C.shot(sc, (-0.9, -1.5, 0.0), (0.9, 1.7, 2.6), os.path.join(mdir, f"sd_pose_{pose}.png"), res=(520, 520),
                            samples=32, direction=dirn, lens=50, zoom=1.0, label=f"{pose} (gros plan)"))
        for o in objs:
            bpy.data.objects.remove(o)
    S.save_grid(tiles, 3, os.path.join(mdir, "sled_dogs_robes.png"))
    print("SHEET sled_dogs_robes.png", flush=True)
    # chenil : morceau 6 du Refuge + 8 chiens aux reperes proposes
    out = [f"assets/models/{CAT}/sled_dogs_sheet.png", f"assets/models/{CAT}/sled_dogs_robes.png"]
    kennel_rel = "assets/models/chalet_refuge/refuge_06_kennel.fbx"
    if os.path.exists(os.path.join(root, kennel_rel)):
        ken = S.import_fbx_piece(root, kennel_rel, prev)
        dogs = []
        for i, (mk, pos, rotz, pose) in enumerate(KENNEL):
            objs = S.place_copy(by[pose], prev, pos, rotz, skip=("_Harness_",))
            r = ROBES[i % len(ROBES)]
            for o in objs:
                k = o.name.split(".")[0].rsplit("_", 1)[-1]
                if k == COAT:
                    o.data = o.data.copy()
                    o.data.materials[0] = V.simple_mat(f"M_kc_{i}", r[1], 0.9)
            dogs += objs
        C.shot(sc, (27.5, -26.5, 0.0), (35.5, 9.5, 4.5), os.path.join(mdir, "sled_dogs_chenil.png"), res=(1600, 820),
               samples=40, direction=(-1.0, 0.42, 0.62), lens=40, zoom=1.45,
               label="Chenil du Refuge : 8 chiens aux repères Dog_1 à Dog_8 (disposition proposée)")
        for o in ken + dogs:
            bpy.data.objects.remove(o)
        out.append(f"assets/models/{CAT}/sled_dogs_chenil.png")
        print("SHEET sled_dogs_chenil.png", flush=True)
    for o in ref:
        bpy.data.objects.remove(o)
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return out


def sections(models):
    rows = ["| Modèle | Pose | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |", "|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        rows.append(f"| `{m['name']}` | {ROLE[m['name']]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / "
                    f"{m['budget']} | {len(m['rr']['parts'])} |")
    robes = ["Couleur de la pièce `DogCoat` (et de `DogLight`) posée par le code, une robe par chien (variété sans nouveau modèle) :",
             "", "| Robe | `DogCoat` | `DogLight` |", "|---|---|---|"]
    for nm, c, l in ROBES:
        robes.append(f"| {nm} | #{c} | #{l} |")
    lay = ["Les repères `Dog_1` à `Dog_8` du morceau 6 du Refuge (`MET_Refuge_06_Kennel`) sont **déplacés** pour ces modèles "
           "(script `model_refuge_foret.py`, fiche `import-refuge-foret-2026-12-09.md` régénérée) : les anciens (chiens face à −X "
           "entre la ligne et les niches) faisaient entrer l'arrière-train dans les niches.", "",
           "| Repère | Position Roblox (studs, repère du pivot du chalet) | Regard | Pose proposée |", "|---|---|---|---|"]
    for mk, pos, rotz, pose in KENNEL:
        look = (-1, 0, 0) if rotz == 90.0 else (0, 1, 0)
        lay.append(f"| `{mk}` | {V.frv(V.rb(pos))} | LookVector {V.frv(V.rb(look), 0)} | `MET_Animal_SledDog_{pose}` |")
    lay += ["", "Pose par le code (Lead) : `dog:PivotTo(kennel.Markers.Dog_n.WorldCFrame)` (le pivot du chien est au sol, au "
            "centre de son emprise ; il regarde vers −Z, comme les repères). Planche `sled_dogs_chenil.png`."]
    anim = ["Les 3 poses sont **statiques** (aucun os). Pour le chenil, c'est suffisant (chiens au repos ; le code peut ajouter "
            "un léger mouvement de tête au repère `Head` ou un souffle par `Model:ScaleTo`).",
            "**Animation squelettique souhaitable pour l'attelage** (balade du traîneau, 8 € : chiens qui courent devant le "
            "traîneau) : un chien qui glisse sans bouger les pattes se verra. Proposition : un 4e modèle « course » avec "
            "armature (≈ 12 os : colonne, cou, tête, 4 × 2 pattes, queue) et un cycle de galop de 0,5 s, exporté en FBX "
            "skinné ; il faut publier l'animation sur le compte du créateur (action manuelle) et l'accord du créateur. "
            "À décider par le Studio Director ; en attendant, attelage possible avec la pose debout + harnais et un "
            "rebond vertical par le code."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Robes", robes), ("Disposition au chenil", lay),
            ("Animation", anim)]


INTRO = ["Chiens de traîneau du **Refuge de la forêt** (morceau 6, chenil : repères `Dog_1` à `Dog_8`). Modélisés par l'Art "
         "(aucune ressource extérieure) : un chien nordique stylisé (façon husky, aucune race ni marque copiée), 3 poses "
         "statiques. Niches, gamelles, ligne d'attache, botte de paille, tonneau et traîneau sont **déjà dans le chenil** "
         "(`MET_Refuge_06_Kennel`) : rien à ajouter.",
         "Méthode : corps fondu (metaball) réduit par un Decimate symétrique, robe en 2 MeshParts recolorables, collier et "
         "harnais en coques qui épousent le corps (`tools/blender/dog_kit.py`).",
         "Échelle : 1,75 stud au garrot (0,49 m), soit un tiers de l'avatar de 5 studs (chien un peu grandi pour la lecture)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Robe sans texture (2 couleurs franches) : bord du masque en escalier fin à 1 stud, assumé (style « réaliste stylisé »).",
          "Pas d'animation (voir « Animation »).",
          "Ombrage continu entre `DogCoat` et `DogLight` grâce aux normales personnalisées (présentes dans les FBX relus par "
          "Blender) ; leur prise en compte par l'importeur de Roblox n'est **pas vérifiée** : sinon, fine arête d'ombrage à la "
          "frontière des couleurs (à regarder sur les captures d'import).",
          "8 chiens × ≈ 800 triangles ≈ 6 400 triangles pour le chenil complet : le code peut n'en poser que 4 hors de la vue proche."]

models = V.run_pipeline(root, "model_sled_dogs.py", "sled_dogs", "Chiens de traîneau du Refuge de la forêt", SPECS,
                        render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                        finish_title="chiens de traîneau du Refuge", category=CAT, fiche_prefix="import", finish_prefix="finish")
print(f"DOGS_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
d = dict(title="Chiens de traîneau du Refuge de la forêt", script="model_sled_dogs.py", blend=f"assets/blender/{CAT}/sled_dogs.blend",
         models=models, renders=([f"assets/models/{CAT}/sled_dogs_sheet.png", f"assets/models/{CAT}/sled_dogs_robes.png",
                                  f"assets/models/{CAT}/sled_dogs_chenil.png"] if DO_RENDER else []),
         finish="finish_sled_dogs_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-sled-dogs-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
