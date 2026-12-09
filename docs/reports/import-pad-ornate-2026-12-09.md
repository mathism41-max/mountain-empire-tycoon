# Import — Plaque d'achat sculptée (lot E, planche 116) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : agent Art permanent (DEC-088), lot E de `docs/reports/art-inventaire-planches-2026-12-09.md` ; planche **116** (plaque d'achat, palier 3 seulement) ; DEC-079 : cette version sculptée sert **dès le début du jeu** pour toutes les plaques ; les pas au sol et la flèche ne changent pas ; la ligne lumineuse de la planche est ignorée.

Contrat du code repris de `MET_Pad_Small` / `MET_Pad_Work` (fiches `assets/models/pads/pad_small_FICHE.md`, `pad_work_FICHE.md`) : mêmes clés `_WoodLight`, `_Ring`, `_Light`, même pivot (centre du dessous), même enfoncement (0,25 stud), mêmes côtés de dalle (6 et 8 studs). Planche de contrôle : `assets/models/pads/pad_ornate_sheet.png`.

## Fichiers

- Script : `tools/blender/model_pad_ornate.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_pad_ornate.py -- . [--no-render]`
- Source : `assets/blender/pads/pad_ornate.blend`
- Export : `assets/models/pads/pad_ornate_small.fbx` (71 Ko) → `MET_Pad_Ornate_Small`
- Export : `assets/models/pads/pad_ornate_work.fbx` (71 Ko) → `MET_Pad_Ornate_Work`
- Image de contrôle : `assets/models/pads/pad_ornate_sheet.png`
- Finition Studio : `tools/blender/finish_pad_ornate_studio.luau` (généré, non exécuté)

## `MET_Pad_Ornate_Small`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1440** (budget 1600) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **7,04 × 3,00 × 7,04 studs** (1,97 × 0,84 × 1,97 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Pad_Ornate_Small_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Pad_Ornate_Small_Brass` | 908 | Metal | #B08D57 | — |
| `MET_Pad_Ornate_Small_Iron` | 312 | Metal | #2A2D33 | — |
| `MET_Pad_Ornate_Small_Light` | 48 | Neon | #FFB65C | — |
| `MET_Pad_Ornate_Small_Ring` | 48 | Neon | #6EE09A | — |
| `MET_Pad_Ornate_Small_Stone` | 48 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Pad_Ornate_Small_WoodDark` | 56 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Pad_Ornate_Small_WoodLight` | 12 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Plaque d'achat sculptée (planche 116, palier 3, DEC-079), dalle 6 × 6 studs : bordure de pierre taillée texturée, liseré d'état `_Ring` (Neon, 4 bandes dans la gorge), cadre de laiton, dalle de bois `_WoodLight` (couleur d'état posée par le client ; dessus à 0,60 stud du bas, 4.2 × 4.2 studs libres pour le prix en SurfaceGui, repère `Price`), volutes et étoiles de laiton aux 4 coins, fronton sculpté à étoile à l'arrière, 4 piliers à lanternes (`_Light` = les 4 verres ; repères `Light_1` à `Light_4`).
- Aucun texte ni prix modélisé ; la pièce d'or de la planche n'est pas modélisée (elle passerait sous le prix) : l'icône du billet (DEC-081) vient du SurfaceGui.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Light_1` | (-3,00 ; 1,81 ; 3,00) | — |
| `Light_2` | (-3,00 ; 1,81 ; -3,00) | — |
| `Light_3` | (3,00 ; 1,81 ; 3,00) | — |
| `Light_4` | (3,00 ; 1,81 ; -3,00) | — |
| `Price` | (0,00 ; 0,60 ; 0,00) | LookVector (0 ; 1 ; 0) |

Collisions : dossier `Colliders`, 5 Parts invisibles (Plate, Pillar_BL, Pillar_FL, Pillar_BR, Pillar_FR) ; aucune MeshPart ne collisionne.

## `MET_Pad_Ornate_Work`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1440** (budget 1600) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **9,04 × 3,00 × 9,04 studs** (2,53 × 0,84 × 2,53 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Pad_Ornate_Work_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Pad_Ornate_Work_Brass` | 908 | Metal | #B08D57 | — |
| `MET_Pad_Ornate_Work_Iron` | 312 | Metal | #2A2D33 | — |
| `MET_Pad_Ornate_Work_Light` | 48 | Neon | #FFB65C | — |
| `MET_Pad_Ornate_Work_Ring` | 48 | Neon | #6EE09A | — |
| `MET_Pad_Ornate_Work_Stone` | 48 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Pad_Ornate_Work_WoodDark` | 56 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Pad_Ornate_Work_WoodLight` | 12 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Plaque d'achat sculptée (planche 116, palier 3, DEC-079), dalle 8 × 8 studs : bordure de pierre taillée texturée, liseré d'état `_Ring` (Neon, 4 bandes dans la gorge), cadre de laiton, dalle de bois `_WoodLight` (couleur d'état posée par le client ; dessus à 0,60 stud du bas, 6.2 × 6.2 studs libres pour le prix en SurfaceGui, repère `Price`), volutes et étoiles de laiton aux 4 coins, fronton sculpté à étoile à l'arrière, 4 piliers à lanternes (`_Light` = les 4 verres ; repères `Light_1` à `Light_4`).
- Aucun texte ni prix modélisé ; la pièce d'or de la planche n'est pas modélisée (elle passerait sous le prix) : l'icône du billet (DEC-081) vient du SurfaceGui.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Light_1` | (-4,00 ; 1,81 ; 4,00) | — |
| `Light_2` | (-4,00 ; 1,81 ; -4,00) | — |
| `Light_3` | (4,00 ; 1,81 ; 4,00) | — |
| `Light_4` | (4,00 ; 1,81 ; -4,00) | — |
| `Price` | (0,00 ; 0,60 ; 0,00) | LookVector (0 ; 1 ; 0) |

Collisions : dossier `Colliders`, 5 Parts invisibles (Plate, Pillar_BL, Pillar_FL, Pillar_BR, Pillar_FR) ; aucune MeshPart ne collisionne.

## Pose et branchement

- **Remplacement proposé** (Lead, `src/shared/Utilities/PadModels.luau`, `PAD_ASSETS`) : `Small = "Pads/MET_Pad_Ornate_Small"`, `Work = "Pads/MET_Pad_Ornate_Work"` ; le reste (pivot au centre de `_WoodLight`, `Sink` 0,25, couleurs d'état, PointLight unique sur `_Light`) ne change pas. Les anciens modèles restent dans le dépôt (retour possible).
- Différences avec P5 : 4 lanternes (au lieu de 1 ou 2) dans **une seule** MeshPart `_Light` (son centre = centre de la plaque, à 1,8 stud du bas) ; la PointLight unique peut y rester. Dessus du bois à 0,60 stud du bas (0,35 au-dessus de la neige) : marche franchie sans saut.
- Collisions : `Plate` (dalle) et 4 piliers ; aucune MeshPart ne collisionne. Le fronton (1,15 stud) n'a pas de collision propre (il est dans l'épaisseur de la bordure arrière).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Pads`) :
   - `FinishImport { name = "MET_Pad_Ornate_Small", folder = "Pads", x = 7.04, y = 3, z = 7.04, parts = 8 }`
   - `FinishImport { name = "MET_Pad_Ornate_Work", folder = "Pads", x = 9.04, y = 3, z = 9.04, parts = 8 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_pad_ornate_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Brass` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Le branchement dans le jeu est du code (Lead) : tant que `PadModels.PAD_ASSETS` n'est pas changé, les plaques P5 restent affichées.
- 4 lanternes par plaque : au plus 3 plaques visibles par joueur (`PadRules.MaxShown`) = 12 verres Neon, aucune lumière de plus (une PointLight par plaque comme avant).

## Envoi Open Cloud (Studio Director, 2026-12-09, après accord du créateur DEC-091)
Statut : **2 envoyés, 2 approuvés par la modération** (Open Cloud `POST /assets/v1/assets`, type Model, créateur 12118595570). Aucune image à envoyer. Aucun refus.

| Modèle | Asset ID |
|---|---|
| `MET_Pad_Ornate_Small` | 113257280546048 |
| `MET_Pad_Ornate_Work` | 86462390496122 |

`tools/blender/finish_pad_ornate_studio.luau` non modifié (aucun ID à coller).

## Dans Studio (Studio Director, 2026-12-09)
Statut : **importé dans Studio** (MET_Sandbox, place sauvegardé en version 340). **Pas vérifié en jeu** : tant que `PadModels.PAD_ASSETS` n'est pas changé (Lead), les plaques P5 restent affichées.
- Rangement dans `ReplicatedStorage.MET_Assets.Pads` (dossier existant, anciens `MET_Pad_Small` / `MET_Pad_Work` intacts). `FinishImport` : **2 tailles exactes** (7,04 x 3,00 x 7,04 et 9,04 x 3,00 x 9,04), **8 MeshParts sur 8** pour les deux, facteur 3,5714, lien de package coupé.
- Finition (`finish_pad_ornate_studio.luau`) : sortie `[MET] plaques d'achat sculptées (lot E) : 2 modèle(s) finis`, une ligne par modèle ; **3 SurfaceAppearance, 5 Parts de collision (dalle + 4 piliers), 5 repères** (`Light_1..4`, `Price`) par plaque. Aucune SurfaceAppearance refusée.
- Contrôle visuel : `docs/reports/import-pad-ornate-studio-2026-12-09.jpg` (copie des 2 plaques, caméra côté −Z, supprimée après). Fronton à l'arrière, 4 lanternes allumées, liseré lumineux visible. Une seule capture (qualité d'édition par défaut).
- Mode d'exécution de la finition : la boucle de finition (identique, ligne à ligne, dans les 7 scripts du lot) a été chargée une fois dans Studio, puis appelée avec les tables `SPECS` et `EXTRA` recopiées du script (mêmes valeurs, écriture compacte). Le résultat est le même que le collage du fichier entier.
- `MET_ImportStaging` vidé, pas de Play, pas de publication.
