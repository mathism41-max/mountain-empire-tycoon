# make_import_list.py : genere assets/models/IMPORT_PHASE3.md (liste d'import pas a pas pour le proprietaire, D7)
# a partir de assets/models/catalog.json. Proprietaire : art-blender-artist. Python 3 seul (pas besoin de Blender).
# Usage : py tools/blender/make_import_list.py [racine_projet]
import json, os, sys

root = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", ".."))
cat = json.load(open(os.path.join(root, "assets", "models", "catalog.json"), encoding="utf-8"))

FOLDER = {"buildings": "Buildings", "lift": "Lift", "signage": "Signage", "vegetation": "Vegetation", "decor": "Decor",
          "nature": "Nature", "equipment": "Equipment", "horizon": "Horizon", "cliffs": "Cliffs", "landmarks": "Landmarks"}

LOTS = [
    ("Téléski", "le premier objet du jeu : la remontée", ["lift_station_bottom", "lift_station_top", "lift_pylon",
     "lift_tbar_extended", "lift_tbar_retracted"]),
    ("Bâtiments du prototype", "location, café, caisse", ["rental_l1", "rental_l2", "cafe_l1", "cafe_l2", "ticket_booth"]),
    ("Pistes", "jalons, fanions, panneaux, départ et arrivée (on finit les pistes d'un coup : le portique de départ et "
     "le portique d'arrivée sont ajoutés à ce lot)", ["piste_marker", "piste_pennant", "sign_piste_green", "sign_piste_blue",
     "sign_piste_red", "sign_piste_black", "start_gate", "finish_arch"]),
    ("Sapins et mobilier du prototype", "fin des objets P1", ["fir_s", "fir_m", "fir_l", "bench", "lamp"]),
    ("Horizon : les cinq sommets", "la sensation d'horizon", ["peak_a", "peak_b", "peak_c", "peak_d", "peak_e"]),
    ("Horizon : rideaux, chaînes lointaines, falaises", "le fond du décor", ["mountain_curtain_a", "mountain_curtain_b",
     "far_range_a", "far_range_b", "cliff_a", "cliff_b"]),
    ("Sécurité des pistes", "filets, barrières, balisage", ["finish_fence", "safety_net", "pylon_pad", "snow_fence_mesh",
     "snow_fence_wood", "stake_set", "slalom_gate", "signpost"]),
    ("Accueil et file d'attente", "l'entrée de la station et le départ du téléski", ["welcome_arch", "queue_barrier",
     "queue_gate", "queue_mat", "patrol_hut", "flag_pole"]),
    ("Repères d'altitude", "chapelle, tour, sommet", ["chapel", "watchtower", "cairn", "weather_station", "avalanche_sign",
     "fir_treeline"]),
    ("Nature", "rochers, souches, sapin enneigé", ["rock_a", "rock_b", "rock_c", "rock_d", "rock_e", "stump_a", "stump_b",
     "fir_snow_a"]),
    ("Terrasses et village", "mobilier d'ambiance", ["fir_snow_b", "parasol", "deckchair", "trash_bin", "ski_rack",
     "bollard_light", "woodpile", "snowman"]),
    ("Derniers objets", "luges et canon à neige", ["sled_wood", "sled_plastic", "snow_cannon"]),
]

NOTES = {
    "lift_tbar_extended": "sans collision (normal : la perche ne doit pas pousser les avatars).",
    "lift_tbar_retracted": "sans collision (normal).",
    "piste_marker": "la partie bleue est la couleur « Accent » : le jeu la recolore selon la piste. Bleue après import = normal.",
    "piste_pennant": "fanion bleu après import = normal (couleur posée par le jeu).",
    "start_gate": "bandeau et fanions bleus après import = normal (couleur posée par le jeu).",
    "finish_fence": "bâche bleue après import = normal (couleur posée par le jeu).",
    "pylon_pad": "le bas du modèle est à 1,07 stud au-dessus du sol (il se pose sur le socle du pylône) : normal.",
    "queue_mat": "très plat (0,14 stud) : normal, c'est un tapis.",
}
HORIZON_TIP = ("géant (près de 2 000 studs) et sans collision : après l'import, sélectionne-le dans l'Explorateur et appuie "
               "sur F pour le voir en entier. Normal.")

used = [aid for _, _, ids in LOTS for aid in ids]
missing = [k for k in cat if k not in used]
unknown = [k for k in used if k not in cat]
assert not missing and not unknown and len(used) == len(set(used)), (missing, unknown)

def fr(v):
    return f"{v:.2f}".replace(".", ",")

L = []
A = L.append
A("# Liste d'import de la phase 3 (3D Importer, à faire par le propriétaire)")
A("")
A("Propriétaire : art-blender-artist · Généré par `tools/blender/make_import_list.py` depuis `assets/models/catalog.json` "
  "(ne pas éditer à la main : relancer le script) · Décision D7 : aucun upload automatique, c'est toi qui importes.")
A("")
A(f"**{len(used)} objets** en **{len(LOTS)} lots** de 3 à 8. Compte environ 2 minutes par objet, 10 à 15 minutes par lot. "
  "Tu peux t'arrêter après n'importe quel lot : chaque lot est utile seul. Statut de chaque objet aujourd'hui : "
  "**exporté et relu dans Blender, pas encore importé**.")
A("")
A("## 0. Une seule fois, avant le premier lot")
A("")
A("1. Ouvre la place **MET_Sandbox** (la place de test). Jamais une place publiée en production.")
A("2. Dans l'Explorateur : clic droit sur **ReplicatedStorage** → Insérer un objet → **Folder**. Nomme-le `MET_Assets`.")
A("3. Dans `MET_Assets`, crée de la même façon dix dossiers : " + ", ".join(f"`{v}`" for v in FOLDER.values()) + ".")
A("   - **Ne mets jamais** `MET_Assets` dans `ReplicatedStorage.Shared` : ce dossier est géré par Rojo et serait effacé à la "
  "synchronisation. Directement sous `ReplicatedStorage`, il ne risque rien.")
A("4. Ouvre la **barre de commande** : onglet Affichage → Barre de commande (Command Bar).")
A("5. Ouvre le fichier `tools/blender/apply_palette_studio.luau` dans VS Code : tu copieras tout son contenu à chaque lot "
  "(il pose les matières, les couleurs, l'ancrage et les collisions).")
A("")
A("## 1. Réglages du 3D Importer (les mêmes pour tous les objets)")
A("")
A("Les noms exacts peuvent varier selon la version et la langue de Studio. Seul le premier réglage a été vérifié sur le banc ; "
  "les autres sont ceux attendus.")
A("")
A("| Réglage | Valeur | Pourquoi |")
A("|---|---|---|")
A("| Unité du fichier (Scale Unit) | **Mètre** (affiché « **Compteur** » dans Studio en français) | vérifié sur le banc : taille exacte à 0,1 % près |")
A("| Fusionner les maillages (Merge Meshes) | **décoché** | une pièce par matière, sinon les couleurs ne peuvent pas être posées |")
A("| Ancré (Anchored) | **coché** si la case existe | sinon l'objet tombe ; le script de palette ancre tout de toute façon |")
A("| Importer seulement comme modèle (Import Only As Model) | **coché** | on veut un Model simple |")
A("| Insérer dans Workspace | **coché** | on le range ensuite dans `MET_Assets` |")
A("| Utiliser la position de la scène (Insert Using Scene Position) | **décoché** | l'objet arrive devant la caméra |")
A("| Avant / Haut du monde (World Forward / World Up) | **par défaut** (Front / Top) | le FBX porte déjà ses axes |")
A("| Rig, animation, lumières | aucun | objets fixes |")
A("")
A("## 2. Les 6 gestes pour chaque objet")
A("")
A("1. Onglet **Accueil** → **Importer 3D** → choisis le fichier `.fbx` indiqué (dossier du projet, sous-dossier `assets\\models\\...`).")
A("2. Vérifie les réglages du tableau ci-dessus → **Importer**.")
A("3. Le Model importé porte le nom du fichier (par exemple `cafe_l1`) : **renomme-le** avec le *nom final* indiqué (par exemple `MET_Building_Cafe_L1`). Ne renomme pas les pièces à l'intérieur.")
A("4. **Glisse-le** dans le dossier indiqué (`ReplicatedStorage > MET_Assets > ...`).")
A("5. Coche la case de l'objet dans cette liste.")
A("6. À la fin du lot : sélectionne **tous les Models du lot** (Ctrl + clic dans l'Explorateur), colle le contenu de "
  "`apply_palette_studio.luau` dans la barre de commande, Entrée. Message attendu : "
  "`[MET] Palette appliquée à N MeshPart(s) ; sans clé reconnue : 0`. Puis **Ctrl + S** pour enregistrer la place.")
A("")
A("Contrôle de fin de lot (facultatif mais utile) : colle cette ligne dans la barre de commande et envoie-moi ce qu'elle "
  "affiche dans la Sortie (Output) ; je compare chaque taille à la liste (tolérance ± 2 %) :")
A("")
A("```lua")
A('for _, m in game:GetService("ReplicatedStorage").MET_Assets:GetDescendants() do if m:IsA("Model") then local s = '
  'm:GetExtentsSize() print(string.format("MET_SIZE %s %.2f x %.2f x %.2f", m.Name, s.X, s.Y, s.Z)) end end')
A("```")
A("")
A("Taille attendue = X × Y (hauteur) × Z, en studs. Le jeu lira les modèles à l'adresse "
  "`ReplicatedStorage.MET_Assets.<Dossier>.<Nom final>` (chemin proposé au Lead Luau).")
A("")
total = 0
for n, (title, why, ids) in enumerate(LOTS, 1):
    A(f"## Lot {n} — {title} ({len(ids)} objets)")
    A("")
    A(f"*{why[0].upper() + why[1:]}.*")
    A("")
    for aid in ids:
        v = cat[aid]
        dx, dy, dz = v["dims_studs"]
        fam = v["family"]
        note = NOTES.get(aid) or (HORIZON_TIP if fam == "horizon" else None)
        extra = f" Remarque : {note}" if note else ""
        lot_tag = "" if v["lot"] == "P1" else f" ({v['lot']})"
        A(f"- [ ] **{v['title']}**{lot_tag} — fichier `{v['fbx']}` → nom final `{v['name']}` → dossier "
          f"`MET_Assets.{FOLDER[fam]}` — taille attendue **{fr(dx)} × {fr(dz)} × {fr(dy)}** studs, {v['parts']} pièces.{extra}")
        total += 1
    A("")
    A(f"- [ ] Lot {n} : palette appliquée (« sans clé reconnue : 0 »), place enregistrée.")
    A("")
A("## Si quelque chose cloche")
A("")
A("| Ce que tu vois | Cause probable | Que faire |")
A("|---|---|---|")
A("| L'objet est environ **3,6 fois trop petit** | unité laissée sur « Stud » | Ctrl + Z, réimporter avec l'unité **Mètre / Compteur** |")
A("| L'objet est **100 fois** trop grand ou trop petit | unité « Centimètre » ou autre | réimporter en **Mètre / Compteur** |")
A("| L'objet est **couché** sur le côté ou **à l'envers** | réglage Avant / Haut du monde modifié | remettre les valeurs par défaut et réimporter ; si ça persiste, ne pas le tourner à la main : me le signaler |")
A("| La façade (porte, vitrine) est **à l'arrière** | orientation | ne rien corriger à la main : me le signaler (la façade doit être du côté avant du modèle, −Z de Roblox) |")
A("| Tout est **gris plastique** | script de palette pas encore lancé | sélectionner le Model, relancer `apply_palette_studio.luau` |")
A("| Message « sans clé reconnue : N » avec N > 0 | une pièce a été renommée (par exemple `..._Snow.001`) | m'envoyer les lignes `Clé de palette inconnue` de la Sortie |")
A("| **Une seule pièce** au lieu de plusieurs | « Fusionner les maillages » était coché | supprimer, réimporter case décochée |")
A("| L'objet **tombe** au lancement du jeu | pas ancré | relancer le script de palette (il ancre tout) |")
A("| Une montagne d'horizon a des **trous** vue de derrière | normal : le dos est ouvert pour économiser | la tourner face au joueur |")
A("| Jalon, fanion, portique de départ, barrière d'arrivée **bleus** | normal : couleur « Accent » | le jeu posera la couleur de la piste |")
A("| La **couleur** d'une pièce semble fausse | palette appliquée à un autre modèle | relancer le script sur ce Model seul ; sinon m'envoyer une capture |")
A("| Le dossier `MET_Assets` a **disparu** après Rojo | il était dans `ReplicatedStorage.Shared` | le recréer directement sous `ReplicatedStorage` |")
A("| Avertissement de triangles à l'import | ne devrait pas arriver (le plus lourd fait " + str(max(v["triangles"] for v in cat.values())) + " triangles, limite Roblox 20 000 par pièce) | me le signaler |")
A("")
A("## Note sur l'échelle (décision du Lead Luau en cours)")
A("")
A("Les modèles sont calés sur l'**avatar Roblox** : 1 stud = 0,28 m, un avatar de 5 studs, une porte de 7 studs. Le jeu compte "
  "ses distances avec `Config/World.StudsPerMeter` (aujourd'hui 1).")
A("")
A("- **Cas 1 : le Lead garde 1 mètre de jeu = 1 stud.** Rien ne change pour toi. Les distances du jeu (pistes, pylônes) restent "
  "« compressées » par rapport aux bâtiments, ce qui passe bien à l'œil autour de l'avatar.")
A("- **Cas 2 : le Lead passe à une autre valeur** (par exemple 3,57 studs par mètre, l'échelle réelle de l'avatar). "
  "**L'import reste identique** (Mètre / « Compteur »), et on **ne redimensionne jamais** les bâtiments, remontées, "
  "panneaux ou sapins : ils restent à la taille de l'avatar. Seuls le terrain et les distances du jeu grandissent.")
A("- Seule exception, dans les deux cas : les **montagnes d'horizon** (`MET_Assets.Horizon`) peuvent être agrandies ou "
  "réduites librement par le jeu, dans la limite Roblox de 2 048 studs par pièce et par axe.")
A("- Si un jour on voulait agrandir tous les objets par rapport à l'avatar, ce serait une décision de direction artistique "
  "à te soumettre, et un réimport complet. Ce n'est pas proposé.")
A("")
A(f"Total : {total} objets. Fiche détaillée de chaque objet : `assets/models/CATALOGUE.md` (colonne « Fiche »).")

out = os.path.join(root, "assets", "models", "IMPORT_PHASE3.md")
with open(out, "w", encoding="utf-8") as f:
    f.write("\n".join(L) + "\n")
print(f"IMPORT_LIST {out} objets={total} lots={len(LOTS)}")
