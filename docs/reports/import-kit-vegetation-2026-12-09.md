# Import — Kit végétation d'hiver (planche 161 v2) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Planche 161 v2 « Kit végétation d'hiver » : **seulement ce qui manquait** au projet.
**Déjà au projet, non refait** : sapins enneigés `MET_Tree_Fir_S` (3 m), `_M` (5 m), `_L` (8 m), `MET_Tree_FirSnow_A/B`, `MET_Tree_FirTreeline_A` (`assets/models/vegetation/`), buissons, tronc couché et souche (`kit_forest`).
**Série des 5 tailles de sapins enneigés** : `FirSnow_XS` (1,5 m) · `Fir_S` (3 m) · `Fir_M` (5 m) · `Fir_L` (8 m) · `FirSnow_XL` (12 m) ; XS et XL sortent du **même générateur** (`assets_p1.fir`) pour garder le même style.
Pièces faites pour être répétées en grand nombre : **2 MeshParts** par objet (3 pour le sapin géant, dont le tronc brun se voit), pas de micro-tétraèdres `_Anchor`, triangles au plus bas (mesurés ci-dessous).

## Fichiers

- Script : `tools/blender/model_kit_vegetation.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_kit_vegetation.py -- . [--no-render]`
- Source : `assets/blender/kit_vegetation/kit_vegetation.blend`
- Export : `assets/models/kit_vegetation/fir_snow_xs.fbx` (25 Ko) → `MET_KitVeg_FirSnow_XS`
- Export : `assets/models/kit_vegetation/fir_snow_xl.fbx` (46 Ko) → `MET_KitVeg_FirSnow_XL`
- Export : `assets/models/kit_vegetation/larch_s.fbx` (40 Ko) → `MET_KitVeg_Larch_S`
- Export : `assets/models/kit_vegetation/larch_m.fbx` (43 Ko) → `MET_KitVeg_Larch_M`
- Export : `assets/models/kit_vegetation/larch_l.fbx` (54 Ko) → `MET_KitVeg_Larch_L`
- Export : `assets/models/kit_vegetation/dry_grass_a.fbx` (25 Ko) → `MET_KitVeg_DryGrass_A`
- Export : `assets/models/kit_vegetation/dry_grass_b.fbx` (28 Ko) → `MET_KitVeg_DryGrass_B`
- Image de contrôle : `assets/models/kit_vegetation/kit_vegetation_sheet.png`
- Finition Studio : `tools/blender/finish_kit_vegetation_studio.luau` (généré, non exécuté)

## `MET_KitVeg_FirSnow_XS`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **192** (budget 600) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **3,00 × 5,61 × 3,42 studs** (0,84 × 1,57 × 0,96 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitVeg_FirSnow_XS_Fir` | 82 | Grass | #1F3B2D | — |
| `MET_KitVeg_FirSnow_XS_Snow` | 110 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Sapin enneigé **très petit** (1,5 m, jeune pousse) : 3 étages dentelés `Fir` et leur neige `Snow`, généré par le **même générateur** que `MET_Tree_Fir_S/M/L` (`assets_p1.fir`) : la série compte 5 tailles. Tronc caché sous l'étage du bas, fondu dans `Fir` (2 MeshParts). Sans collision (on le traverse comme un buisson).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitVeg_FirSnow_XL`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **636** (budget 1500) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **17,76 × 43,11 × 19,54 studs** (4,97 × 12,07 × 5,47 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitVeg_FirSnow_XL_Bark` | 64 | Wood | #4A3222 | — |
| `MET_KitVeg_FirSnow_XL_Fir` | 198 | Grass | #1F3B2D | — |
| `MET_KitVeg_FirSnow_XL_Snow` | 374 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Sapin enneigé **très grand** (12 m ≈ 43 studs, arbre géant) : 9 étages dentelés, neige sur chaque étage, tronc `Bark` visible au pied avec 3 chicots secs. Même générateur que `MET_Tree_Fir_S/M/L`. 3 MeshParts (le tronc brun se voit sous la couronne, comme les sapins S, M, L) ; collision : le tronc seulement (`Trunk`, 3 × 14 studs).

Collisions : dossier `Colliders`, 1 Parts invisibles (Trunk) ; aucune MeshPart ne collisionne.

## `MET_KitVeg_Larch_S`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **486** (budget 1000) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **8,54 × 17,82 × 8,16 studs** (2,39 × 4,99 × 2,28 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitVeg_Larch_S_Bark` | 44 | Wood | #4A3222 | — |
| `MET_KitVeg_Larch_S_Larch` | 442 | Grass | #C8963E | — |

Pièces nommées pour le code :
- Mélèze d'hiver **petit** (5,0 m ≈ 18 studs) : tronc fin `Bark` jusqu'à la pointe, verticilles de **touffes dorées tombantes** (`Larch` #C8963E, matière Grass) qui laissent voir le tronc, 2 branches mortes au pied. **2 MeshParts**. Sans neige sur les aiguilles (le mélèze les perd en hiver : couleur dorée de la planche). Collision : le tronc seulement (`Trunk`).

Collisions : dossier `Colliders`, 1 Parts invisibles (Trunk) ; aucune MeshPart ne collisionne.

## `MET_KitVeg_Larch_M`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **588** (budget 1200) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **14,28 × 27,72 × 14,59 studs** (4,00 × 7,76 × 4,09 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitVeg_Larch_M_Bark` | 44 | Wood | #4A3222 | — |
| `MET_KitVeg_Larch_M_Larch` | 544 | Grass | #C8963E | — |

Pièces nommées pour le code :
- Mélèze d'hiver **moyen** (7,8 m ≈ 28 studs) : tronc fin `Bark` jusqu'à la pointe, verticilles de **touffes dorées tombantes** (`Larch` #C8963E, matière Grass) qui laissent voir le tronc, 2 branches mortes au pied. **2 MeshParts**. Sans neige sur les aiguilles (le mélèze les perd en hiver : couleur dorée de la planche). Collision : le tronc seulement (`Trunk`).

Collisions : dossier `Colliders`, 1 Parts invisibles (Trunk) ; aucune MeshPart ne collisionne.

## `MET_KitVeg_Larch_L`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **828** (budget 1500) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **16,29 × 38,61 × 16,29 studs** (4,56 × 10,81 × 4,56 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitVeg_Larch_L_Bark` | 44 | Wood | #4A3222 | — |
| `MET_KitVeg_Larch_L_Larch` | 784 | Grass | #C8963E | — |

Pièces nommées pour le code :
- Mélèze d'hiver **grand** (10,9 m ≈ 39 studs) : tronc fin `Bark` jusqu'à la pointe, verticilles de **touffes dorées tombantes** (`Larch` #C8963E, matière Grass) qui laissent voir le tronc, 2 branches mortes au pied. **2 MeshParts**. Sans neige sur les aiguilles (le mélèze les perd en hiver : couleur dorée de la planche). Collision : le tronc seulement (`Trunk`).

Collisions : dossier `Colliders`, 1 Parts invisibles (Trunk) ; aucune MeshPart ne collisionne.

## `MET_KitVeg_DryGrass_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **134** (budget 300) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **3,15 × 1,93 × 2,79 studs** (0,88 × 0,54 × 0,78 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitVeg_DryGrass_A_DryGrass` | 114 | Grass | #C9A96B | — |
| `MET_KitVeg_DryGrass_A_Snow` | 20 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Touffe d'**herbes sèches** basse et large (2 studs) : 38 brins blonds effilés (`DryGrass`, faces visibles des deux côtés, couchés par le vent dans tous les sens) sur un petit tas de neige (`Snow`). 2 MeshParts, sans collision. Se sème par dizaines en lisière, au bord des pistes et des chemins.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitVeg_DryGrass_B`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **187** (budget 300) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **3,25 × 3,50 × 2,83 studs** (0,91 × 0,98 × 0,79 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitVeg_DryGrass_B_DryGrass` | 167 | Grass | #C9A96B | — |
| `MET_KitVeg_DryGrass_B_Snow` | 20 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Touffe d'**herbes sèches hautes à épis** (3,5 studs) : 30 brins et 7 tiges à épi (plumet), même clé `DryGrass`, petit tas de neige. 2 MeshParts, sans collision. Variante haute de la touffe A (mélanger les deux, tourner, mettre à l'échelle 0,7 à 1,3).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |
|---|---|---|---|---|
| `MET_KitVeg_FirSnow_XS` | Sapin enneigé très petit (5 tailles avec Fir_S/M/L) | 3,00 × 5,61 × 3,42 | 192 / 600 | 2 |
| `MET_KitVeg_FirSnow_XL` | Sapin enneigé très grand, arbre géant | 17,76 × 43,11 × 19,54 | 636 / 1500 | 3 |
| `MET_KitVeg_Larch_S` | Mélèze d'hiver doré, petit | 8,54 × 17,82 × 8,16 | 486 / 1000 | 2 |
| `MET_KitVeg_Larch_M` | Mélèze d'hiver doré, moyen | 14,28 × 27,72 × 14,59 | 588 / 1200 | 2 |
| `MET_KitVeg_Larch_L` | Mélèze d'hiver doré, grand | 16,29 × 38,61 × 16,29 | 828 / 1500 | 2 |
| `MET_KitVeg_DryGrass_A` | Touffe d'herbes sèches basse | 3,15 × 1,93 × 2,79 | 134 / 300 | 2 |
| `MET_KitVeg_DryGrass_B` | Touffe d'herbes sèches haute à épis | 3,25 × 3,50 × 2,83 | 187 / 300 | 2 |

Total : 3051 triangles. Y = hauteur ; Z = profondeur (avant vers −Z).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.KitVegetation`) :
   - `FinishImport { name = "MET_KitVeg_FirSnow_XS", folder = "KitVegetation", x = 3, y = 5.61, z = 3.42, parts = 2 }`
   - `FinishImport { name = "MET_KitVeg_FirSnow_XL", folder = "KitVegetation", x = 17.76, y = 43.11, z = 19.54, parts = 3 }`
   - `FinishImport { name = "MET_KitVeg_Larch_S", folder = "KitVegetation", x = 8.54, y = 17.82, z = 8.16, parts = 2 }`
   - `FinishImport { name = "MET_KitVeg_Larch_M", folder = "KitVegetation", x = 14.28, y = 27.72, z = 14.59, parts = 2 }`
   - `FinishImport { name = "MET_KitVeg_Larch_L", folder = "KitVegetation", x = 16.29, y = 38.61, z = 16.29, parts = 2 }`
   - `FinishImport { name = "MET_KitVeg_DryGrass_A", folder = "KitVegetation", x = 3.15, y = 1.93, z = 2.79, parts = 2 }`
   - `FinishImport { name = "MET_KitVeg_DryGrass_B", folder = "KitVegetation", x = 3.25, y = 3.5, z = 2.83, parts = 2 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_kit_vegetation_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Larch`, `DryGrass` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Sans `_Anchor` : FinishImport pose le pivot au centre de la boîte au sol ; le tronc peut en être décalé de quelques dixièmes de stud (sans conséquence pour de la végétation semée).
- Brins d'herbe en faces fines : rendu à vérifier en qualité basse (ils peuvent scintiller de loin ; prévoir une distance d'affichage courte côté code, ou les réserver au premier plan).
- Non demandés, non faits : sapins sans neige et nouveaux buissons de la planche (les buissons du kit forêt font 533 à 948 triangles : une version ≤ 300 est possible si besoin).

## Résultat de l'import (2026-12-09, Studio Director)

Statut : **importé dans Studio** (MET_Sandbox, place v373). Accord du créateur : « Oui », 2026-12-09 12:39 UTC (4 kits, 15 modèles).

| Modèle | Asset ID | Size mesurée (studs) | MeshParts | Finition |
|---|---|---|---|---|
| MET_KitVeg_FirSnow_XS | 106728957928503 | 3.00 × 5.61 × 3.43 | 2 | 0 collision |
| MET_KitVeg_FirSnow_XL | 91495864681265 | 17.76 × 43.11 × 19.54 | 3 | 1 collision |
| MET_KitVeg_Larch_S | 105188635500984 | 8.54 × 17.82 × 8.16 | 2 | 1 collision |
| MET_KitVeg_Larch_M | 115008454368141 | 14.28 × 27.72 × 14.59 | 2 | 1 collision |
| MET_KitVeg_Larch_L | 118326638090746 | 16.29 × 38.61 × 16.29 | 2 | 1 collision |
| MET_KitVeg_DryGrass_A | 92337473991324 | 3.16 × 1.93 × 2.80 | 2 | 0 collision |
| MET_KitVeg_DryGrass_B | 99191107879336 | 3.25 × 3.50 × 2.83 | 2 | 0 collision |

- Envoi Open Cloud : un seul envoi par FBX, modération « Approved » pour tous.
- `FinishImport` : écart de taille ≤ 0,5 % sur les 3 axes, aucun quart de tour, aucune clé de palette inconnue ; rangés dans `ReplicatedStorage.MET_Assets.KitVegetation` (dossier créé).
- Script de finition exécuté sur le dossier : sortie `[MET]` conforme aux nombres de collisions et de repères de cette fiche.
- Captures (copies sur sol temporaire, supprimées ensuite) : `docs/reports/import-kits-4-studio-2026-12-09.jpg` et `import-kits-4-studio-detail-2026-12-09.jpg` ; façades vers −Z, rien à l'envers. Capture en qualité basse non faite.
- `MET_ImportStaging` vide et retiré. Pas encore posés dans le monde ni vérifiés en jeu.

