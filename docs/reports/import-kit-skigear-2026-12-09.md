# Import — Kit équipement de ski (planche 151b) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Planche 151b « Kit équipement de ski et râteliers » : **seulement ce qui manquait** au projet.
**Déjà au projet, non refait** : râtelier à skis (`MET_KitShop_SkiRack` 3 paliers, `decor/ski_rack`), établi de fartage (`kit_interior` `WaxBench`), étagère à casques (`HelmetShelf`, `MET_Tree_HelmetShelf`), râtelier à chaussures (`BootRack`), skis anciens au mur (`Skis_Wall`).
**Non fait** : râtelier à snowboards et snowboard posé contre le banc (pas de snowboard au lancement).
**Aucun logo, nom ni motif de marque** (DEC-050) : skis unis à 3 chevrons blancs génériques, casques et masques unis ; « ALPIKA » n'est pas le nom du jeu.
**Réemploi** : un seul ski (`planted_ski`) sert aux deux variantes ; les couleurs de ski sont des MeshParts séparées, recolorables dans Studio pour obtenir d'autres paires sans nouveau maillage (DEC-084).

## Fichiers

- Script : `tools/blender/model_kit_skigear.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_kit_skigear.py -- . [--no-render]`
- Source : `assets/blender/kit_skigear/kit_skigear.blend`
- Export : `assets/models/kit_skigear/skis_planted_a.fbx` (56 Ko) → `MET_KitSki_SkisPlanted_A`
- Export : `assets/models/kit_skigear/skis_planted_b.fbx` (49 Ko) → `MET_KitSki_SkisPlanted_B`
- Export : `assets/models/kit_skigear/boot_bench_a.fbx` (99 Ko) → `MET_KitSki_BootBench_A`
- Export : `assets/models/kit_skigear/helmet_board_a.fbx` (93 Ko) → `MET_KitSki_HelmetBoard_A`
- Image de contrôle : `assets/models/kit_skigear/kit_skigear_sheet.png`
- Finition Studio : `tools/blender/finish_kit_skigear_studio.luau` (généré, non exécuté)

## `MET_KitSki_SkisPlanted_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **430** (budget 800) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **4,13 × 5,04 × 1,36 studs** (1,16 × 1,41 × 0,38 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSki_SkisPlanted_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSki_SkisPlanted_A_Orange` | 31 | SmoothPlastic | #E8772E | — |
| `MET_KitSki_SkisPlanted_A_PisteBlue` | 31 | SmoothPlastic | #2F6FD6 | — |
| `MET_KitSki_SkisPlanted_A_Rubber` | 232 | Rubber | #1C1C1E | — |
| `MET_KitSki_SkisPlanted_A_Snow` | 60 | Snow | #F4F7FB | — |
| `MET_KitSki_SkisPlanted_A_Steel` | 44 | Metal | #8E959C | — |
| `MET_KitSki_SkisPlanted_A_White` | 24 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Deux skis plantés **dépareillés** (bleu `PisteBlue`, orange `Orange`), légèrement écartés en V, fixations sombres (`Rubber`), **3 chevrons blancs génériques** par ski (aucun logo, aucun motif de marque) ; deux bâtons croisés en X (tube `Steel`, poignées et rondelles `Rubber`) ; petits tas de neige au pied (`Snow`).
- Recoloration possible dans Studio : chaque couleur de ski est sa propre MeshPart (`_PisteBlue`, `_Orange`) ; changer leur `Color` donne d'autres paires sans nouveau maillage. Collision : une boîte `Skis` (on ne traverse pas les skis).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Front` | (0,00 ; 0,00 ; -0,80) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Skis) ; aucune MeshPart ne collisionne.

## `MET_KitSki_SkisPlanted_B`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **430** (budget 800) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **1,94 × 5,01 × 2,01 studs** (0,54 × 1,40 × 0,56 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSki_SkisPlanted_B_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSki_SkisPlanted_B_Red` | 62 | SmoothPlastic | #C8282E | — |
| `MET_KitSki_SkisPlanted_B_Rubber` | 232 | Rubber | #1C1C1E | — |
| `MET_KitSki_SkisPlanted_B_Snow` | 60 | Snow | #F4F7FB | — |
| `MET_KitSki_SkisPlanted_B_Steel` | 44 | Metal | #8E959C | — |
| `MET_KitSki_SkisPlanted_B_White` | 24 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Paire de skis **assortis rouges** (`Red`, recolorable) plantés côte à côte, spatules qui se touchent presque ; deux bâtons plantés devant, appuyés contre les skis. Même ski que la variante A (même construction, autre pose).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Front` | (0,00 ; 0,00 ; -1,20) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Skis) ; aucune MeshPart ne collisionne.

## `MET_KitSki_BootBench_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1714** (budget 1800) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **8,00 × 3,09 × 2,21 studs** (2,24 × 0,87 × 0,62 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSki_BootBench_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSki_BootBench_A_Iron` | 408 | Metal | #2A2D33 | — |
| `MET_KitSki_BootBench_A_Orange` | 168 | SmoothPlastic | #E8772E | — |
| `MET_KitSki_BootBench_A_PisteBlue` | 336 | SmoothPlastic | #2F6FD6 | — |
| `MET_KitSki_BootBench_A_Rubber` | 528 | Rubber | #1C1C1E | — |
| `MET_KitSki_BootBench_A_Snow` | 72 | Snow | #F4F7FB | — |
| `MET_KitSki_BootBench_A_Timber` | 106 | Wood | #4A3020 | — |
| `MET_KitSki_BootBench_A_WoodLight` | 88 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Banc de bois (2 planches `WoodLight` sur tréteaux `Timber`, entretoise), un peu de neige aux deux bouts. **8 chaussures de ski** : sur l'assise une paire bleue (`PisteBlue`) et une paire orange (`Orange`), au sol une paire sombre (`Rubber`) et une paire bleue ; coque, tige inclinée vers l'avant, semelle, languette, 2 boucles (`Iron`).
- Le snowboard de la planche est **retiré** (pas de snowboard au lancement). Repères `Seat_1` (bout libre de l'assise) et `Seat_2` (à côté des chaussures, un visiteur peut s'y asseoir pour se chausser). Collision : `Bench`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat_1` | (2,40 ; 1,65 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Seat_2` | (0,90 ; 1,65 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Bench) ; aucune MeshPart ne collisionne.

## `MET_KitSki_HelmetBoard_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1768** (budget 1800) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **6,34 × 7,70 × 3,21 studs** (1,78 × 2,16 × 0,90 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSki_HelmetBoard_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSki_HelmetBoard_A_Lens` | 156 | SmoothPlastic | #2E3F66 | — |
| `MET_KitSki_HelmetBoard_A_Orange` | 320 | SmoothPlastic | #E8772E | — |
| `MET_KitSki_HelmetBoard_A_PisteBlue` | 188 | SmoothPlastic | #2F6FD6 | — |
| `MET_KitSki_HelmetBoard_A_Rubber` | 600 | Rubber | #1C1C1E | — |
| `MET_KitSki_HelmetBoard_A_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_KitSki_HelmetBoard_A_Timber` | 180 | Wood | #4A3020 | — |
| `MET_KitSki_HelmetBoard_A_White` | 188 | SmoothPlastic | #F2F2EE | — |
| `MET_KitSki_HelmetBoard_A_WoodDark` | 84 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Présentoir autoportant : montants et pieds en A (`Timber`), **panneau à lattes** horizontales (`WoodDark`, jour de 0,1 stud), neige sur la traverse. À gauche (vu de face) **6 casques unis** (bleu, orange, blanc ; bord relevé devant, oreillettes, 3 portent un masque sur le front) sur crochets (`Rubber`) ; à droite **3 tablettes** portant **6 masques** (monture `Rubber`, écran bleu nuit `Lens` ou orange miroir `Orange`).
- Aucun logo ni motif de marque sur les casques et les masques. Repère `Front` : place du client devant le présentoir, tourné vers lui. Collision : `Board`. Dos du panneau sans finition (à poser contre un mur ou une façade).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Front` | (0,00 ; 0,00 ; -1,90) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Board) ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |
|---|---|---|---|---|
| `MET_KitSki_SkisPlanted_A` | Skis dépareillés et bâtons croisés plantés dans la neige | 4,13 × 5,04 × 1,36 | 430 / 800 | 7 |
| `MET_KitSki_SkisPlanted_B` | Paire assortie plantée, bâtons appuyés | 1,94 × 5,01 × 2,01 | 430 / 800 | 6 |
| `MET_KitSki_BootBench_A` | Banc de bois et 8 chaussures de ski (sans snowboard) | 8,00 × 3,09 × 2,21 | 1714 / 1800 | 8 |
| `MET_KitSki_HelmetBoard_A` | Présentoir à lattes : 6 casques, 6 masques | 6,34 × 7,70 × 3,21 | 1768 / 1800 | 9 |

Total : 4342 triangles. Y = hauteur ; Z = profondeur (avant vers −Z).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.KitSki`) :
   - `FinishImport { name = "MET_KitSki_SkisPlanted_A", folder = "KitSki", x = 4.13, y = 5.04, z = 1.36, parts = 7 }`
   - `FinishImport { name = "MET_KitSki_SkisPlanted_B", folder = "KitSki", x = 1.94, y = 5.01, z = 2.01, parts = 6 }`
   - `FinishImport { name = "MET_KitSki_BootBench_A", folder = "KitSki", x = 8, y = 3.09, z = 2.21, parts = 8 }`
   - `FinishImport { name = "MET_KitSki_HelmetBoard_A", folder = "KitSki", x = 6.34, y = 7.7, z = 3.21, parts = 9 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_kit_skigear_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Pas de variante palier 1 « blocs » (DEC-077) : ces objets sont du décor de la location et de l'école (palier 2 et 3) ; à demander si un palier 1 en a besoin.
- Chevrons blancs en faces simples (2 triangles, un seul côté visible : le dessus du ski).

## Résultat de l'import (2026-12-09, Studio Director)

Statut : **importé dans Studio** (MET_Sandbox, place v373). Accord du créateur : « Oui », 2026-12-09 12:39 UTC (4 kits, 15 modèles).

| Modèle | Asset ID | Size mesurée (studs) | MeshParts | Finition |
|---|---|---|---|---|
| MET_KitSki_SkisPlanted_A | 129473035509702 | 4.13 × 5.04 × 1.36 | 7 | 0 SA, 1 collision, 1 repère |
| MET_KitSki_SkisPlanted_B | 76126121958189 | 1.94 × 5.01 × 2.01 | 6 | 0 SA, 1 collision, 1 repère |
| MET_KitSki_BootBench_A | 86017151395861 | 8.00 × 3.09 × 2.21 | 8 | 1 SA, 1 collision, 2 repères |
| MET_KitSki_HelmetBoard_A | 107341996559212 | 6.34 × 7.70 × 3.21 | 9 | 1 SA, 1 collision, 1 repère |

- Envoi Open Cloud : un seul envoi par FBX, modération « Approved » pour tous.
- `FinishImport` : écart de taille ≤ 0,5 % sur les 3 axes, aucun quart de tour, aucune clé de palette inconnue ; rangés dans `ReplicatedStorage.MET_Assets.KitSki` (dossier créé).
- Script de finition exécuté sur le dossier : sortie `[MET]` conforme aux nombres de collisions et de repères de cette fiche.
- Captures (copies sur sol temporaire, supprimées ensuite) : `docs/reports/import-kits-4-studio-2026-12-09.jpg` et `import-kits-4-studio-detail-2026-12-09.jpg` ; façades vers −Z, rien à l'envers. Capture en qualité basse non faite.
- `MET_ImportStaging` vide et retiré. Pas encore posés dans le monde ni vérifiés en jeu.

