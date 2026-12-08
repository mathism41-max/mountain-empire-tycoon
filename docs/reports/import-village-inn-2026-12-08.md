# Import — Auberge du village (`MET_Village_Inn_1`, `_2`, `_3`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Inn_1` rez 4 500, `_2` étage et balcons 4 000, `_3` toit, enseigne, lumières 3 500 triangles, emprise 56 × 40, même origine, étages qui s'ajoutent, repère `Sign` à l'étape 3) et §3.1 plaques 16 (« Fondations et rez sortent de la neige, échafaudage, lanternes ; l'auberge ouvre pendant les travaux »), 20 (« L'étage descend en place, balcons ») et 25 (« Toit enneigé, enseigne « Auberge », échafaudage retiré »). Positions `V_Inn_A` (−70 ; −285) cran 18 / `V_Inn_B` (70 ; −280) cran 6. Inspiration : planche 45 ; aucun texte, aucune marque.

Les trois étapes partagent la boîte `_Anchor` (56 × 32 × 40 studs) : même `FinishImport`, même pivot ; elles s'empilent sans rien remplacer (étage posé à 10,35, toit à 20,2). La planche montre les trois états sous le même angle (étapes 1 et 2 avec les échafaudages et les tas du grand chalet aux repères, étape 3 sans), puis l'arrière.

## Fichiers

- Script : `tools/blender/model_village_inn.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_inn.py -- . [--no-render]`
- Source : `assets/blender/village/inn.blend`
- Export : `assets/models/village/inn_1.fbx` (121 Ko) → `MET_Village_Inn_1`
- Export : `assets/models/village/inn_2.fbx` (92 Ko) → `MET_Village_Inn_2`
- Export : `assets/models/village/inn_3.fbx` (126 Ko) → `MET_Village_Inn_3`
- Image de contrôle : `assets/models/village/inn_sheet.png`
- Finition Studio : `tools/blender/finish_village_inn_studio.luau` (généré, non exécuté)

## `MET_Village_Inn_1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2674** (budget 4500) |
| MeshParts | 15 |
| Size dans Studio (X × Y × Z) | **56,00 × 32,00 × 40,00 studs** (15,68 × 8,96 × 11,20 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Inn_1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Inn_1_Bark` | 140 | Wood | #4A3222 | — |
| `MET_Village_Inn_1_Concrete` | 344 | Concrete | #9A9A96 | — |
| `MET_Village_Inn_1_Glass` | 192 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Inn_1_Iron` | 276 | Metal | #2A2D33 | — |
| `MET_Village_Inn_1_Light` | 24 | Neon | #FFB65C | — |
| `MET_Village_Inn_1_PisteBlue` | 68 | SmoothPlastic | #2F6FD6 | — |
| `MET_Village_Inn_1_Red` | 33 | SmoothPlastic | #C8282E | — |
| `MET_Village_Inn_1_Snow` | 300 | Snow | #F4F7FB | — |
| `MET_Village_Inn_1_SnowShade` | 60 | Snow | #C9D6EA | — |
| `MET_Village_Inn_1_Stone` | 180 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Inn_1_Timber` | 168 | Wood | #4A3020 | — |
| `MET_Village_Inn_1_WoodDark` | 240 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Inn_1_WoodLight` | 608 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Village_Inn_1_Yellow` | 33 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Rez de pierre 44 × 18 studs (10 de haut), chaînes d'angle, ceinture de bois, porte à deux vantaux, 6 fenêtres à volets en façade, vitres `_Glass` allumées : « l'auberge ouvre pendant les travaux ». Le dessus (plancher enneigé, abouts de solives) est le chantier visible jusqu'à l'étape 2.
- `Lights_1`, `Lights_2` : lanternes de la porte ; `Door` devant la porte ; porte-skis à droite de l'entrée.
- **Échafaudage et tas (aucun nouveau modèle)** : `Scaffold_1` à `Scaffold_4` = poses de `MET_SummitChalet_Scaffold_A` (pivot du module sur le repère, LookVector du repère = vers le mur, c'est-à-dire le côté mur du module) ; `Pile_1` = `MET_SummitChalet_Piles_A` (pierres), `Pile_2` = `MET_SummitChalet_Piles_B` (rondins). Posés par le code avec l'étape 1, retirés à l'étape 3.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_1` | (-3,00 ; 4,60 ; -7,05) | — |
| `Lights_2` | (3,00 ; 4,60 ; -7,05) | — |
| `Scaffold_1` | (-8,00 ; 0,00 ; 14,12) | LookVector (0 ; 0 ; -1) |
| `Scaffold_2` | (8,00 ; 0,00 ; 14,12) | LookVector (0 ; 0 ; -1) |
| `Scaffold_3` | (-24,12 ; 0,00 ; 5,00) | LookVector (1 ; 0 ; 0) |
| `Scaffold_4` | (24,12 ; 0,00 ; 5,00) | LookVector (-1 ; 0 ; 0) |
| `Pile_1` | (-17,50 ; 0,00 ; -14,50) | LookVector (0 ; 0 ; -1) |
| `Pile_2` | (17,50 ; 0,00 ; -14,50) | LookVector (0 ; 0 ; -1) |
| `Door` | (0,00 ; 0,00 ; -8,40) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 4 Parts invisibles (Body, Step, SkiRack, Firewood) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 1.

## `MET_Village_Inn_2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2572** (budget 4000) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **56,00 × 32,00 × 40,00 studs** (15,68 × 8,96 × 11,20 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Inn_2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Inn_2_Concrete` | 96 | Concrete | #9A9A96 | — |
| `MET_Village_Inn_2_Glass` | 180 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Inn_2_Snow` | 312 | Snow | #F4F7FB | — |
| `MET_Village_Inn_2_SnowShade` | 128 | Snow | #C9D6EA | — |
| `MET_Village_Inn_2_Timber` | 276 | Wood | #4A3020 | — |
| `MET_Village_Inn_2_WoodDark` | 348 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Inn_2_WoodLight` | 1224 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Étage en madriers 44 × 18 × 9,85 studs posé sur la ceinture de l'étape 1, sablière à 20,2 ; dessus enneigé (caché par le toit de l'étape 3). 7 portes-fenêtres sur un balcon filant de 43 studs (41 balustres découpés, consoles, main courante enneigée, glaçons).
- `Balcony` : point sur le balcon devant la porte-fenêtre centrale (un client qui sort) ; `Lights_3`, `Lights_4` devant deux portes-fenêtres (PointLight chaudes).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Balcony` | (0,00 ; 10,80 ; -7,50) | LookVector (0 ; 0 ; -1) |
| `Lights_3` | (-12,10 ; 14,00 ; -6,60) | — |
| `Lights_4` | (12,10 ; 14,00 ; -6,60) | — |

Collisions : dossier `Colliders`, 3 Parts invisibles (Body, BalconyDeck, BalconyRail) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 2.

## `MET_Village_Inn_3`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2636** (budget 3500) |
| MeshParts | 14 |
| Size dans Studio (X × Y × Z) | **56,00 × 32,00 × 40,00 studs** (15,68 × 8,96 × 11,20 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Inn_3_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Inn_3_Concrete` | 184 | Concrete | #9A9A96 | — |
| `MET_Village_Inn_3_Garland_Light` | 336 | Neon | #FFB65C | — |
| `MET_Village_Inn_3_Glass` | 48 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Inn_3_Iron` | 204 | Metal | #2A2D33 | — |
| `MET_Village_Inn_3_Light` | 24 | Neon | #FFB65C | — |
| `MET_Village_Inn_3_Roof` | 352 | Slate | #3B3F46 | — |
| `MET_Village_Inn_3_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Village_Inn_3_Snow` | 600 | Snow | #F4F7FB | — |
| `MET_Village_Inn_3_SnowShade` | 240 | Snow | #C9D6EA | — |
| `MET_Village_Inn_3_Stone` | 48 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Inn_3_Timber` | 396 | Wood | #4A3020 | — |
| `MET_Village_Inn_3_WoodDark` | 56 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Inn_3_WoodLight` | 96 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Grand toit à 38° (faîtage parallèle à la rue, débord de 1,6 stud), neige épaisse, glaçons, 2 lucarnes éclairées (`Lights_5`, `Lights_6`), 2 cheminées sur le versant arrière (`Smoke_1`, `Smoke_2`).
- Auvent d'entrée à deux pans devant le balcon (poteaux sur socles de pierre, consoles) ; enseigne vierge `MET_Village_Inn_3_Sign_WoodLight` (4,4 × 1,15 studs, face vers −Z) sous le pignon de l'auvent : repère `Sign`, SurfaceGui « Auberge » posé par le jeu. Lanternes des poteaux `Lights_7`, `Lights_8`.
- Guirlande `MET_Village_Inn_3_Garland_Light` (28 ampoules sous l'égout avant, une pièce : allumage d'un coup) ; `Lights_9` au milieu pour une PointLight.
- À cette étape le code retire les 4 échafaudages et les 2 tas posés aux repères de l'étape 1.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_5` | (-11,00 ; 24,60 ; -4,50) | — |
| `Lights_6` | (11,00 ; 24,60 ; -4,50) | — |
| `Smoke_1` | (-14,00 ; 29,80 ; 7,00) | — |
| `Smoke_2` | (14,00 ; 29,80 ; 7,00) | — |
| `Sign` | (0,00 ; 8,65 ; -13,46) | LookVector (0 ; 0 ; -1) |
| `Lights_7` | (-4,00 ; 5,18 ; -13,85) | — |
| `Lights_8` | (4,00 ; 5,18 ; -13,85) | — |
| `Lights_9` | (0,00 ; 17,75 ; -7,00) | — |

Collisions : dossier `Colliders`, 4 Parts invisibles (PorchPostL, PorchPostR, Roof, Porch) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 3.

## Échafaudage du village (`MET_Village_Scaffold`) : réutilisation, pas de nouveau modèle

- La commande §9 dit « réutiliser ceux du grand chalet si possible » : c'est possible. Le module `MET_SummitChalet_Scaffold_A` (480 triangles, 8 × 20 × 3,64 studs, **déjà importé**, asset 80619292838672) a exactement la taille demandée (8 × 4 × 20, 500 triangles) ; les tas `MET_SummitChalet_Piles_A` (117276744028781) et `_Piles_B` (117778312502310) servent de « tas ». **Aucun envoi Open Cloud de plus.**
- Poses (repères de `MET_Village_Inn_1`) : `Scaffold_1`, `Scaffold_2` contre le mur arrière, `Scaffold_3`, `Scaffold_4` contre les pignons ; `Pile_1` (pierres) et `Pile_2` (rondins) aux deux coins avant. Pour chaque copie : `module:PivotTo(markers.<nom>.WorldCFrame)` (LookVector du repère = vers le mur = côté mur du module, −Z de son repère). Hauteur 20 : l'échafaudage monte jusqu'à la sablière de l'étape 2 (20,2).
- 4 modules × 480 + 2 tas (≈ 500) ≈ 2 400 triangles pendant le chantier, retirés à l'étape 3 ; le restaurant n'utilise qu'un tas (`Pile_1` de `MET_Village_Resto_1`).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_Inn_1", folder = "Village", x = 56, y = 32, z = 40, parts = 15 }`
   - `FinishImport { name = "MET_Village_Inn_2", folder = "Village", x = 56, y = 32, z = 40, parts = 8 }`
   - `FinishImport { name = "MET_Village_Inn_3", folder = "Village", x = 56, y = 32, z = 40, parts = 14 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_inn_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.
- Pas d'intérieur : les chambres éclairées sont rendues par les vitres chaudes et les PointLight des repères.
- Le dessus provisoire des étapes 1 et 2 (plancher, solivage enneigés) n'est vu que d'en haut (caméra de construction) ; il est caché dès l'étape suivante.
